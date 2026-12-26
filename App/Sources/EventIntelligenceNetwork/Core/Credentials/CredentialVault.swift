import Foundation

public protocol CredentialVault: Sendable {
    func resolve(_ reference: SecretReference) async -> CredentialResolutionResult
    func contains(_ reference: SecretReference) async -> Bool
}

public protocol WritableCredentialVault: CredentialVault {
    func store(_ secret: ResolvedSecret, for reference: SecretReference) async -> CredentialMutationResult
    func delete(_ reference: SecretReference) async -> CredentialMutationResult
}

public enum CredentialMutationStatus: String, Codable, Hashable, Sendable {
    case stored
    case deleted
    case unsupported
    case failed
}

public struct CredentialMutationResult: Sendable {
    public let reference: SecretReference
    public let status: CredentialMutationStatus
    public let error: CredentialError?

    public var isSuccessful: Bool {
        status == .stored || status == .deleted
    }

    public init(
        reference: SecretReference,
        status: CredentialMutationStatus,
        error: CredentialError? = nil
    ) {
        self.reference = reference
        self.status = status
        self.error = error
    }

    public static func stored(reference: SecretReference) -> CredentialMutationResult {
        CredentialMutationResult(reference: reference, status: .stored)
    }

    public static func deleted(reference: SecretReference) -> CredentialMutationResult {
        CredentialMutationResult(reference: reference, status: .deleted)
    }

    public static func unsupported(reference: SecretReference, kind: CredentialKind? = nil) -> CredentialMutationResult {
        CredentialMutationResult(
            reference: reference,
            status: .unsupported,
            error: .unsupportedCredentialKind(referenceID: reference.id, kind: kind ?? reference.credentialKind)
        )
    }

    public static func failed(reference: SecretReference, error: CredentialError) -> CredentialMutationResult {
        CredentialMutationResult(reference: reference, status: .failed, error: error)
    }
}
