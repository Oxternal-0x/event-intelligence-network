import Foundation

public enum SourceHealthState: String, Codable, Hashable, Sendable {
    case healthy
    case degraded
    case unavailable
    case unauthorized
    case rateLimited = "rate-limited"
    case unknown
}

public struct SourceHealthStatus: Codable, Hashable, Sendable {
    public var sourceID: String
    public var state: SourceHealthState
    public var lastCheckedAt: Date
    public var diagnosticMessage: String?

    public init(
        sourceID: String,
        state: SourceHealthState,
        lastCheckedAt: Date = Date(),
        diagnosticMessage: String? = nil
    ) {
        self.sourceID = sourceID
        self.state = state
        self.lastCheckedAt = lastCheckedAt
        self.diagnosticMessage = diagnosticMessage
    }
}
