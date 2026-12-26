import Foundation

public struct HTTPRequest: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var url: URL
    public var method: HTTPMethod
    public var headers: [String: String]
    public var queryParameters: [String: String]
    public var body: Data?
    public var timeoutSeconds: TimeInterval
    public var timestamp: Date

    public init(
        id: UUID = UUID(),
        url: URL,
        method: HTTPMethod = .get,
        headers: [String: String] = [:],
        queryParameters: [String: String] = [:],
        body: Data? = nil,
        timeoutSeconds: TimeInterval = 30,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.url = url
        self.method = method
        self.headers = headers
        self.queryParameters = queryParameters
        self.body = body
        self.timeoutSeconds = max(timeoutSeconds, 0)
        self.timestamp = timestamp
    }

    public var urlWithQueryParameters: URL {
        guard !queryParameters.isEmpty else {
            return url
        }

        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return url
        }

        let existingItems = components.queryItems ?? []
        let newItems = queryParameters
            .sorted { $0.key < $1.key }
            .map { URLQueryItem(name: $0.key, value: $0.value) }
        components.queryItems = existingItems + newItems
        return components.url ?? url
    }

    public func addingHeader(name: String, value: String) -> HTTPRequest {
        var copy = self
        copy.headers[name] = value
        return copy
    }

    public func addingQueryParameter(name: String, value: String) -> HTTPRequest {
        var copy = self
        copy.queryParameters[name] = value
        return copy
    }

    public var redactedHeaders: [String: String] {
        HTTPRedaction.redact(headers)
    }

    public var redactedQueryParameters: [String: String] {
        HTTPRedaction.redact(queryParameters)
    }
}

extension HTTPRequest: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String {
        "HTTPRequest(id: \(id), url: \(url), method: \(method.rawValue), headers: \(redactedHeaders), queryParameters: \(redactedQueryParameters), bodyBytes: \(body?.count ?? 0), timeoutSeconds: \(timeoutSeconds), timestamp: \(timestamp))"
    }

    public var debugDescription: String {
        description
    }
}

enum HTTPRedaction {
    static func redact(_ values: [String: String]) -> [String: String] {
        Dictionary(
            uniqueKeysWithValues: values.map { key, value in
                (key, isSensitive(key) ? "REDACTED" : value)
            }
        )
    }

    private static func isSensitive(_ key: String) -> Bool {
        let normalized = key.lowercased()
        return normalized.contains("authorization")
            || normalized.contains("api-key")
            || normalized.contains("apikey")
            || normalized.contains("token")
            || normalized.contains("secret")
            || normalized.contains("cookie")
    }
}
