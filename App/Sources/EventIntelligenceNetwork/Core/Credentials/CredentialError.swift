import Foundation

public enum CredentialError: Error, Codable, Hashable, Sendable {
    case missingSecret(referenceID: String)
    case unsupportedCredentialKind(referenceID: String, kind: CredentialKind)
    case accessDenied(referenceID: String)
    case expiredCredential(referenceID: String)
    case invalidReference(referenceID: String, reason: String)
    case storeUnavailable(reason: String)
    case resolutionFailed(referenceID: String, reason: String)
}

extension CredentialError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .missingSecret(let referenceID):
            return "Credential is missing for reference \(referenceID)."
        case .unsupportedCredentialKind(let referenceID, let kind):
            return "Credential kind \(kind.rawValue) is unsupported for reference \(referenceID)."
        case .accessDenied(let referenceID):
            return "Credential access denied for reference \(referenceID)."
        case .expiredCredential(let referenceID):
            return "Credential expired for reference \(referenceID)."
        case .invalidReference(let referenceID, let reason):
            return "Invalid credential reference \(referenceID): \(reason)"
        case .storeUnavailable(let reason):
            return "Credential store unavailable: \(reason)"
        case .resolutionFailed(let referenceID, let reason):
            return "Credential resolution failed for reference \(referenceID): \(reason)"
        }
    }
}
