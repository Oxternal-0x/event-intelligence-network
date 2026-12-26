import Foundation

public protocol HTTPTransport: Sendable {
    func send(_ request: HTTPRequest) async throws -> HTTPResponse
}

public actor MockHTTPTransport: HTTPTransport {
    public enum Stub: Sendable {
        case response(HTTPResponse)
        case failure(FetchError)
    }

    private var stubs: [Stub]
    private var requests: [HTTPRequest] = []

    public init(stubs: [Stub] = []) {
        self.stubs = stubs
    }

    public func enqueue(_ stub: Stub) {
        stubs.append(stub)
    }

    public func recordedRequests() -> [HTTPRequest] {
        requests
    }

    public func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        requests.append(request)

        guard !stubs.isEmpty else {
            throw FetchError.transportFailed(
                sourceID: "mock",
                message: "No mock HTTP response is queued."
            )
        }

        let stub = stubs.removeFirst()
        switch stub {
        case .response(let response):
            return response
        case .failure(let error):
            throw error
        }
    }
}

public struct URLSessionHTTPTransport: HTTPTransport {
    public init() {}

    public func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        var urlRequest = URLRequest(url: request.urlWithQueryParameters)
        urlRequest.httpMethod = request.method.rawValue
        urlRequest.timeoutInterval = request.timeoutSeconds
        urlRequest.httpBody = request.body

        for (name, value) in request.headers {
            urlRequest.setValue(value, forHTTPHeaderField: name)
        }

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: urlRequest)
        } catch {
            throw FetchError.transportFailed(
                sourceID: "url-session",
                message: "URLSession transport operation failed."
            )
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw FetchError.transportFailed(
                sourceID: "url-session",
                message: "URLSession returned a non-HTTP response."
            )
        }

        let headers = httpResponse.allHeaderFields.reduce(into: [String: String]()) { partial, element in
            guard let key = element.key as? String else {
                return
            }
            partial[key] = String(describing: element.value)
        }

        return HTTPResponse(
            requestID: request.id,
            statusCode: httpResponse.statusCode,
            headers: headers,
            body: data,
            receivedAt: Date()
        )
    }
}
