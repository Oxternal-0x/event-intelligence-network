import Foundation

public enum FetchError: Error, Codable, Hashable, Sendable {
    case invalidRequest(sourceID: String, reason: String)
    case credentialResolutionFailed(sourceID: String, status: CredentialResolutionStatus, reason: String)
    case signingFailed(sourceID: String, reason: String)
    case rateLimited(sourceID: String, retryAfterSeconds: Double?)
    case transportFailed(sourceID: String, message: String)
    case timeout(sourceID: String)
    case unauthorized(sourceID: String)
    case forbidden(sourceID: String)
    case notFound(sourceID: String)
    case serverError(sourceID: String, statusCode: Int)
    case decodingNormalizationFailed(sourceID: String, reason: String)
    case unsupported(sourceID: String, reason: String)
}

extension FetchError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidRequest(let sourceID, let reason):
            return "Invalid fetch request for \(sourceID): \(reason)"
        case .credentialResolutionFailed(let sourceID, let status, let reason):
            return "Credential resolution failed for \(sourceID) with status \(status.rawValue): \(reason)"
        case .signingFailed(let sourceID, let reason):
            return "Request signing failed for \(sourceID): \(reason)"
        case .rateLimited(let sourceID, let retryAfterSeconds):
            if let retryAfterSeconds {
                return "Fetch for \(sourceID) is rate limited. Retry after \(retryAfterSeconds) seconds."
            }
            return "Fetch for \(sourceID) is rate limited."
        case .transportFailed(let sourceID, let message):
            return "Fetch transport failed for \(sourceID): \(message)"
        case .timeout(let sourceID):
            return "Fetch timed out for \(sourceID)."
        case .unauthorized(let sourceID):
            return "Fetch unauthorized for \(sourceID)."
        case .forbidden(let sourceID):
            return "Fetch forbidden for \(sourceID)."
        case .notFound(let sourceID):
            return "Fetch resource not found for \(sourceID)."
        case .serverError(let sourceID, let statusCode):
            return "Fetch server error for \(sourceID): HTTP \(statusCode)."
        case .decodingNormalizationFailed(let sourceID, let reason):
            return "Fetch decoding or normalization failed for \(sourceID): \(reason)"
        case .unsupported(let sourceID, let reason):
            return "Fetch unsupported for \(sourceID): \(reason)"
        }
    }
}

extension FetchError: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String {
        errorDescription ?? "Fetch failed."
    }

    public var debugDescription: String {
        description
    }
}

public extension FetchError {
    func asSourceError(defaultCredentialKind: CredentialKind = .unsupported) -> SourceError {
        switch self {
        case .invalidRequest(let sourceID, let reason):
            return .invalidRequest(sourceID: sourceID, reason: reason)
        case .credentialResolutionFailed(let sourceID, _, _):
            return .credentialRequired(sourceID: sourceID, kind: defaultCredentialKind)
        case .signingFailed(let sourceID, let reason):
            return .fetchFailed(sourceID: sourceID, message: reason)
        case .rateLimited(let sourceID, let retryAfterSeconds):
            return .rateLimited(sourceID: sourceID, retryAfterSeconds: retryAfterSeconds)
        case .transportFailed(let sourceID, let message):
            return .fetchFailed(sourceID: sourceID, message: message)
        case .timeout(let sourceID):
            return .fetchFailed(sourceID: sourceID, message: "timeout")
        case .unauthorized(let sourceID):
            return .unauthorized(sourceID: sourceID, message: "unauthorized")
        case .forbidden(let sourceID):
            return .unauthorized(sourceID: sourceID, message: "forbidden")
        case .notFound(let sourceID):
            return .fetchFailed(sourceID: sourceID, message: "resource not found")
        case .serverError(let sourceID, let statusCode):
            return .fetchFailed(sourceID: sourceID, message: "server error HTTP \(statusCode)")
        case .decodingNormalizationFailed(let sourceID, let reason):
            return .fetchFailed(sourceID: sourceID, message: reason)
        case .unsupported(let sourceID, let reason):
            return .fetchFailed(sourceID: sourceID, message: reason)
        }
    }
}
