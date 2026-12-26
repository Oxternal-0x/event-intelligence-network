import Foundation
import Observation

public enum LoginState: Equatable {
    case idle
    case authenticating
    case authenticated(AuthenticatedSession)
    case failed(String)

    public var isAuthenticating: Bool {
        if case .authenticating = self {
            return true
        }

        return false
    }
}

@MainActor
@Observable
public final class LoginViewModel {
    public private(set) var state: LoginState = .idle

    private let authService: any AuthServicing
    private let sessionStore: any SessionStoring
    private let onAuthenticated: @MainActor (AuthenticatedSession) -> Void

    public init(
        authService: any AuthServicing,
        sessionStore: any SessionStoring,
        onAuthenticated: @escaping @MainActor (AuthenticatedSession) -> Void = { _ in }
    ) {
        self.authService = authService
        self.sessionStore = sessionStore
        self.onAuthenticated = onAuthenticated
    }

    public var errorMessage: String? {
        if case let .failed(message) = state {
            return message
        }

        return nil
    }

    public var isSignInDisabled: Bool {
        state.isAuthenticating
    }

    public func signInTapped() {
        Task {
            await signIn()
        }
    }

    public func signIn() async {
        guard !state.isAuthenticating else {
            return
        }

        state = .authenticating

        do {
            let session = try await authService.signInWithApple()
            try await sessionStore.save(session)
            state = .authenticated(session)
            onAuthenticated(session)
        } catch {
            state = .failed(Self.errorMessage(for: error))
        }
    }

    private static func errorMessage(for error: any Error) -> String {
        if let authError = error as? AuthServiceError {
            switch authError {
            case .cancelled:
                return "Sign in was cancelled."
            case .unavailable:
                return "Sign in is unavailable right now."
            }
        }

        return "Unable to sign in. Try again."
    }
}
