import Foundation

public enum SourceError: Error, Codable, Hashable, Sendable {
    case duplicateSourceID(String)
    case sourceNotFound(String)
    case invalidSourceMetadata(sourceID: String, reason: String)
    case invalidRequest(sourceID: String, reason: String)
    case credentialRequired(sourceID: String, kind: CredentialKind)
    case unauthorized(sourceID: String, message: String)
    case rateLimited(sourceID: String, retryAfterSeconds: Double?)
    case fetchFailed(sourceID: String, message: String)
}

extension SourceError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .duplicateSourceID(let sourceID):
            return "Source adapter already registered: \(sourceID)"
        case .sourceNotFound(let sourceID):
            return "Source adapter not found: \(sourceID)"
        case .invalidSourceMetadata(let sourceID, let reason):
            return "Invalid source metadata for \(sourceID): \(reason)"
        case .invalidRequest(let sourceID, let reason):
            return "Invalid source request for \(sourceID): \(reason)"
        case .credentialRequired(let sourceID, let kind):
            return "Credential required for \(sourceID): \(kind.rawValue)"
        case .unauthorized(let sourceID, let message):
            return "Unauthorized source \(sourceID): \(message)"
        case .rateLimited(let sourceID, let retryAfterSeconds):
            if let retryAfterSeconds {
                return "Source \(sourceID) rate limited. Retry after \(retryAfterSeconds) seconds."
            }
            return "Source \(sourceID) rate limited."
        case .fetchFailed(let sourceID, let message):
            return "Source \(sourceID) fetch failed: \(message)"
        }
    }
}
