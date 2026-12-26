import Foundation

public struct SecretReference: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var providerName: String
    public var credentialKind: CredentialKind
    public var environmentVariableName: String?
    public var keychainAccount: String?
    public var keychainService: String?
    public var label: String
    public var createdAt: Date
    public var lastUsedAt: Date?
    public var accessPolicy: CredentialAccessPolicy

    public init(
        id: String,
        providerName: String,
        credentialKind: CredentialKind,
        environmentVariableName: String? = nil,
        keychainAccount: String? = nil,
        keychainService: String? = nil,
        label: String,
        createdAt: Date = Date(),
        lastUsedAt: Date? = nil,
        accessPolicy: CredentialAccessPolicy = .allowLocalDevelopment
    ) {
        self.id = id
        self.providerName = providerName
        self.credentialKind = credentialKind
        self.environmentVariableName = environmentVariableName
        self.keychainAccount = keychainAccount
        self.keychainService = keychainService
        self.label = label
        self.createdAt = createdAt
        self.lastUsedAt = lastUsedAt
        self.accessPolicy = accessPolicy
    }

    public func validate() -> CredentialError? {
        guard !id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .invalidReference(referenceID: id, reason: "Secret reference id cannot be empty.")
        }

        guard credentialKind != .none else {
            return nil
        }

        guard credentialKind != .unsupported else {
            return .unsupportedCredentialKind(referenceID: id, kind: credentialKind)
        }

        return nil
    }
}
