import Foundation

public enum SourceFetchStatus: String, Codable, Hashable, Sendable {
    case success
    case partial
    case notModified = "not-modified"
    case failed
}

public struct SourceRateLimitState: Codable, Hashable, Sendable {
    public var remainingRequests: Int?
    public var resetAt: Date?
    public var retryAfterSeconds: Double?

    public init(
        remainingRequests: Int? = nil,
        resetAt: Date? = nil,
        retryAfterSeconds: Double? = nil
    ) {
        self.remainingRequests = remainingRequests
        self.resetAt = resetAt
        self.retryAfterSeconds = retryAfterSeconds
    }
}

public struct SourceFetchResult: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID { requestID }
    public let sourceID: String
    public let requestID: UUID
    public var fetchedAt: Date
    public var status: SourceFetchStatus
    public var rawPayload: String?
    public var dataReference: String?
    public var responseHeaders: [String: String]
    public var metadata: [String: String]
    public var rateLimitState: SourceRateLimitState?
    public var warnings: [String]
    public var errors: [SourceError]

    public init(
        sourceID: String,
        requestID: UUID,
        fetchedAt: Date = Date(),
        status: SourceFetchStatus,
        rawPayload: String? = nil,
        dataReference: String? = nil,
        responseHeaders: [String: String] = [:],
        metadata: [String: String] = [:],
        rateLimitState: SourceRateLimitState? = nil,
        warnings: [String] = [],
        errors: [SourceError] = []
    ) {
        self.sourceID = sourceID
        self.requestID = requestID
        self.fetchedAt = fetchedAt
        self.status = status
        self.rawPayload = rawPayload
        self.dataReference = dataReference
        self.responseHeaders = responseHeaders
        self.metadata = metadata
        self.rateLimitState = rateLimitState
        self.warnings = warnings
        self.errors = errors
    }
}
