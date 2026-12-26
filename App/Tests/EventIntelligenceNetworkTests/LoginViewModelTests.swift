import Foundation
import Testing
@testable import EventIntelligenceNetwork

@Suite("LoginViewModel")
@MainActor
struct LoginViewModelTests {
    @Test("successful sign in persists session and updates route callback")
    func successfulSignInPersistsSession() async {
        let expectedSession = AuthenticatedSession(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            providerUserID: "apple-user-1",
            displayName: "Test User",
            authProvider: .signInWithApple,
            issuedAt: Date(timeIntervalSince1970: 100),
            lastAuthenticatedAt: Date(timeIntervalSince1970: 100)
        )
        let authService = MockAuthService(result: .success(expectedSession))
        let sessionStore = MockSessionStore()
        var routedSession: AuthenticatedSession?

        let viewModel = LoginViewModel(
            authService: authService,
            sessionStore: sessionStore,
            onAuthenticated: { session in
                routedSession = session
            }
        )

        await viewModel.signIn()

        #expect(viewModel.state == .authenticated(expectedSession))
        #expect(sessionStore.savedSessions == [expectedSession])
        #expect(routedSession == expectedSession)
    }

    @Test("failed sign in reports error and does not persist")
    func failedSignInDoesNotPersistSession() async {
        let authService = MockAuthService(result: .failure(AuthServiceError.unavailable))
        let sessionStore = MockSessionStore()
        let viewModel = LoginViewModel(
            authService: authService,
            sessionStore: sessionStore
        )

        await viewModel.signIn()

        #expect(viewModel.state == .failed("Sign in is unavailable right now."))
        #expect(sessionStore.savedSessions.isEmpty)
    }
}

private struct MockAuthService: AuthServicing {
    let result: Result<AuthenticatedSession, AuthServiceError>

    func signInWithApple() async throws -> AuthenticatedSession {
        try result.get()
    }
}

@MainActor
private final class MockSessionStore: SessionStoring {
    var savedSessions: [AuthenticatedSession] = []
    var currentSession: AuthenticatedSession?

    func loadCurrentSession() async throws -> AuthenticatedSession? {
        currentSession
    }

    func save(_ session: AuthenticatedSession) async throws {
        savedSessions.append(session)
        currentSession = session
    }

    func clearSession() async throws {
        currentSession = nil
    }
}
