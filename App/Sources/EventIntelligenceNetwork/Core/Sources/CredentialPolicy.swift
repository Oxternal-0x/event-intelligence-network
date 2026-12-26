import Foundation

public enum CredentialRequirement: String, Codable, Hashable, Sendable {
    case none
    case apiKeyRequired = "api-key-required"
    case bearerTokenRequired = "bearer-token-required"
    case oauthRequired = "oauth-required"
    case walletPrivateKeyRequired = "wallet-private-key-required"
    case userSessionRequired = "user-session-required"
    case usernamePasswordRequired = "username-password-required"
    case unsupported
}

public struct CredentialPolicy: Codable, Hashable, Sendable {
    public var requirement: CredentialRequirement
    public var secretReference: SecretReference?
    public var scopes: [String]
    public var unsupportedReason: String?

    public init(
        requirement: CredentialRequirement,
        secretReference: SecretReference? = nil,
        scopes: [String] = [],
        unsupportedReason: String? = nil
    ) {
        self.requirement = requirement
        self.secretReference = secretReference
        self.scopes = scopes
        self.unsupportedReason = unsupportedReason
    }

    public static let none = CredentialPolicy(requirement: .none)

    public static func apiKey(name: String) -> CredentialPolicy {
        CredentialPolicy(
            requirement: .apiKeyRequired,
            secretReference: SecretReference(
                id: "env:\(name)",
                providerName: "Environment",
                credentialKind: .apiKey,
                environmentVariableName: name,
                label: name,
                createdAt: Date(timeIntervalSince1970: 0)
            )
        )
    }

    public static func oauth(scopes: [String]) -> CredentialPolicy {
        CredentialPolicy(requirement: .oauthRequired, scopes: scopes)
    }

    public static let walletPrivateKey = CredentialPolicy(requirement: .walletPrivateKeyRequired)
    public static let userSession = CredentialPolicy(requirement: .userSessionRequired)

    public static func unsupported(reason: String) -> CredentialPolicy {
        CredentialPolicy(requirement: .unsupported, unsupportedReason: reason)
    }

    public var requiredCredentialKind: CredentialKind {
        switch requirement {
        case .none:
            return .none
        case .apiKeyRequired:
            return .apiKey
        case .bearerTokenRequired:
            return .bearerToken
        case .oauthRequired:
            return .oauth
        case .walletPrivateKeyRequired:
            return .walletPrivateKey
        case .userSessionRequired:
            return .userSession
        case .usernamePasswordRequired:
            return .usernamePassword
        case .unsupported:
            return .unsupported
        }
    }

    public var storesSecretMaterial: Bool {
        false
    }
}
