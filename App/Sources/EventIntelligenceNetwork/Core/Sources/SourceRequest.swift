import Foundation

public enum SourceRequestPriority: String, Codable, Hashable, Sendable {
    case low
    case normal
    case high
}

public enum SourceCachePolicy: String, Codable, Hashable, Sendable {
    case useCacheIfAvailable = "use-cache-if-available"
    case reloadIgnoringCache = "reload-ignoring-cache"
    case returnCacheOnly = "return-cache-only"
}

public struct SourceRequest: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var sourceID: String
    public var resource: String
    public var queryParameters: [String: String]
    public var headers: [String: String]
    public var bodyPayload: String?
    public var requestedAt: Date
    public var priority: SourceRequestPriority
    public var cachePolicy: SourceCachePolicy
    public var timeoutSeconds: Double

    public init(
        id: UUID = UUID(),
        sourceID: String,
        resource: String,
        queryParameters: [String: String] = [:],
        headers: [String: String] = [:],
        bodyPayload: String? = nil,
        requestedAt: Date = Date(),
        priority: SourceRequestPriority = .normal,
        cachePolicy: SourceCachePolicy = .useCacheIfAvailable,
        timeoutSeconds: Double = 30
    ) {
        self.id = id
        self.sourceID = sourceID
        self.resource = resource
        self.queryParameters = queryParameters
        self.headers = headers
        self.bodyPayload = bodyPayload
        self.requestedAt = requestedAt
        self.priority = priority
        self.cachePolicy = cachePolicy
        self.timeoutSeconds = timeoutSeconds
    }
}
