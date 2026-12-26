import Foundation

public struct KeychainCredentialStore: WritableCredentialVault {
    public init() {}

    public func resolve(_ reference: SecretReference) async -> CredentialResolutionResult {
        .unsupported(reference: reference)
    }

    public func contains(_ reference: SecretReference) async -> Bool {
        false
    }

    public func store(_ secret: ResolvedSecret, for reference: SecretReference) async -> CredentialMutationResult {
        .unsupported(reference: reference)
    }

    public func delete(_ reference: SecretReference) async -> CredentialMutationResult {
        .unsupported(reference: reference)
    }
}
