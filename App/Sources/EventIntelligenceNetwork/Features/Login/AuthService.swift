import Foundation

public protocol AuthServicing: Sendable {
    func signInWithApple() async throws -> AuthenticatedSession
}

public enum AuthServiceError: Error, Equatable {
    case cancelled
    case unavailable
}

public struct StubSignInWithAppleAuthService: AuthServicing, Sendable {
    public init() {}

    public func signInWithApple() async throws -> AuthenticatedSession {
        AuthenticatedSession(
            providerUserID: "local-stub-\(UUID().uuidString)",
            displayName: "Local User",
            authProvider: .signInWithApple
        )
    }
}
