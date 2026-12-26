import Foundation

public protocol PluginSecretStore: Sendable {
    func saveSecret(
        _ secret: ResolvedSecret,
        forPluginID pluginID: String,
        key: String,
        kind: CredentialKind
    ) async throws

    func loadSecret(
        forPluginID pluginID: String,
        key: String,
        kind: CredentialKind
    ) async throws -> CredentialResolutionResult

    func deleteSecret(
        forPluginID pluginID: String,
        key: String,
        kind: CredentialKind
    ) async throws
}

public enum PluginSecretStoreError: Error, Equatable, Sendable {
    case invalidIdentifier
    case unsupportedCredentialKind(CredentialKind)
    case credentialMutationFailed(CredentialError)
}

extension PluginSecretStoreError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidIdentifier:
            "Plugin secret identifiers cannot be empty."
        case .unsupportedCredentialKind(let kind):
            "Plugin secret credential kind is unsupported: \(kind.rawValue)."
        case .credentialMutationFailed(let error):
            error.localizedDescription
        }
    }
}

public struct CredentialVaultPluginSecretStore<Vault: WritableCredentialVault>: PluginSecretStore {
    private let vault: Vault
    private let now: @Sendable () -> Date
    private let keychainService: String

    public init(
        vault: Vault,
        keychainService: String = "EventIntelligenceNetwork.PluginSecrets",
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.vault = vault
        self.keychainService = keychainService
        self.now = now
    }

    public func saveSecret(
        _ secret: ResolvedSecret,
        forPluginID pluginID: String,
        key: String,
        kind: CredentialKind
    ) async throws {
        let reference = try makeReference(pluginID: pluginID, key: key, kind: kind)
        let result = await vault.store(secret, for: reference)
        guard result.isSuccessful else {
            throw PluginSecretStoreError.credentialMutationFailed(
                result.error ?? .resolutionFailed(referenceID: reference.id, reason: "Plugin secret store failed to save credential.")
            )
        }
    }

    public func loadSecret(
        forPluginID pluginID: String,
        key: String,
        kind: CredentialKind
    ) async throws -> CredentialResolutionResult {
        let reference = try makeReference(pluginID: pluginID, key: key, kind: kind)
        return await vault.resolve(reference)
    }

    public func deleteSecret(
        forPluginID pluginID: String,
        key: String,
        kind: CredentialKind
    ) async throws {
        let reference = try makeReference(pluginID: pluginID, key: key, kind: kind)
        let result = await vault.delete(reference)
        guard result.isSuccessful else {
            throw PluginSecretStoreError.credentialMutationFailed(
                result.error ?? .resolutionFailed(referenceID: reference.id, reason: "Plugin secret store failed to delete credential.")
            )
        }
    }

    private func makeReference(pluginID: String, key: String, kind: CredentialKind) throws -> SecretReference {
        guard
            !pluginID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else {
            throw PluginSecretStoreError.invalidIdentifier
        }

        guard kind != .none && kind != .unsupported else {
            throw PluginSecretStoreError.unsupportedCredentialKind(kind)
        }

        return SecretReference(
            id: "plugin-secret:\(pluginID):\(key)",
            providerName: "PluginSecrets",
            credentialKind: kind,
            keychainAccount: "\(pluginID):\(key)",
            keychainService: keychainService,
            label: "Plugin secret \(key)",
            createdAt: now(),
            accessPolicy: CredentialAccessPolicy(
                allowedPluginIDs: [pluginID],
                requiresUserApproval: false,
                allowsBackgroundAccess: true,
                isReadOnly: false
            )
        )
    }
}
