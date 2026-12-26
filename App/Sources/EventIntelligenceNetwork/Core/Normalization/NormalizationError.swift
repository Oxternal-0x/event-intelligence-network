import Foundation

public enum NormalizationError: Error, Codable, Hashable, Sendable {
    case duplicateNormalizer(sourceID: String)
    case normalizerNotFound(sourceID: String)
    case unsupportedSchemaVersion(sourceID: String, schemaVersion: SourceSchemaVersion)
    case payloadTooLarge(sourceID: String, byteCount: Int, maximumByteCount: Int)
    case missingPayload(sourceID: String)
    case malformedPayload(sourceID: String, reason: String)
    case missingRequiredField(sourceID: String, field: String)
    case malformedField(sourceID: String, field: String, reason: String)
    case sourceMismatch(expectedSourceID: String, actualSourceID: String)
    case strictModeViolation(sourceID: String, reason: String)
    case normalizationFailed(sourceID: String, reason: String)
}

extension NormalizationError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .duplicateNormalizer(let sourceID):
            return "Normalizer already registered for source \(sourceID)."
        case .normalizerNotFound(let sourceID):
            return "Normalizer not found for source \(sourceID)."
        case .unsupportedSchemaVersion(let sourceID, let schemaVersion):
            return "Unsupported schema version \(schemaVersion.rawLabel) for source \(sourceID)."
        case .payloadTooLarge(let sourceID, let byteCount, let maximumByteCount):
            return "Payload for source \(sourceID) is too large: \(byteCount) bytes exceeds \(maximumByteCount)."
        case .missingPayload(let sourceID):
            return "Payload is missing for source \(sourceID)."
        case .malformedPayload(let sourceID, let reason):
            return "Malformed payload for source \(sourceID): \(reason)"
        case .missingRequiredField(let sourceID, let field):
            return "Missing required field \(field) for source \(sourceID)."
        case .malformedField(let sourceID, let field, let reason):
            return "Malformed field \(field) for source \(sourceID): \(reason)"
        case .sourceMismatch(let expectedSourceID, let actualSourceID):
            return "Source mismatch. Expected \(expectedSourceID), received \(actualSourceID)."
        case .strictModeViolation(let sourceID, let reason):
            return "Strict normalization failed for source \(sourceID): \(reason)"
        case .normalizationFailed(let sourceID, let reason):
            return "Normalization failed for source \(sourceID): \(reason)"
        }
    }
}
