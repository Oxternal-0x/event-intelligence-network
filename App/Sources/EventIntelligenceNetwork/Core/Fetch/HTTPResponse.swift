import Foundation

public struct HTTPResponse: Codable, Hashable, Sendable {
    public var requestID: UUID
    public var statusCode: Int
    public var headers: [String: String]
    public var body: Data
    public var receivedAt: Date

    public init(
        requestID: UUID,
        statusCode: Int,
        headers: [String: String] = [:],
        body: Data = Data(),
        receivedAt: Date = Date()
    ) {
        self.requestID = requestID
        self.statusCode = statusCode
        self.headers = headers
        self.body = body
        self.receivedAt = receivedAt
    }

    public var bodyString: String? {
        String(data: body, encoding: .utf8)
    }

    public var redactedHeaders: [String: String] {
        HTTPRedaction.redact(headers)
    }
}

extension HTTPResponse: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String {
        "HTTPResponse(requestID: \(requestID), statusCode: \(statusCode), headers: \(redactedHeaders), bodyBytes: \(body.count), receivedAt: \(receivedAt))"
    }

    public var debugDescription: String {
        description
    }
}
