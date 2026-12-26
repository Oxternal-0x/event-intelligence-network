import Foundation

public enum CredentialKind: String, Codable, Hashable, Sendable {
    case none
    case apiKey = "api-key"
    case bearerToken = "bearer-token"
    case oauthToken = "oauth-token"
    case sessionToken = "session-token"
    case walletPrivateKey = "wallet-private-key"
    case usernamePassword = "username-password"
    case unsupported

    // Compatibility aliases for source adapter policy names established before the vault layer.
    case oauth
    case userSession = "user-session"
}
