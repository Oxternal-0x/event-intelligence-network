import SwiftData
import SwiftUI

public struct AppRootView: View {
    @Environment(\.modelContext) private var modelContext

    public init() {}

    public var body: some View {
        AppRootScene(
            authService: StubSignInWithAppleAuthService(),
            sessionStore: SwiftDataSessionStore(modelContext: modelContext)
        )
    }
}

struct AppRootScene: View {
    @State private var sessionViewModel: AppSessionViewModel

    private let authService: any AuthServicing
    private let sessionStore: any SessionStoring

    init(
        authService: any AuthServicing,
        sessionStore: any SessionStoring
    ) {
        self.authService = authService
        self.sessionStore = sessionStore
        _sessionViewModel = State(
            initialValue: AppSessionViewModel(sessionStore: sessionStore)
        )
    }

    var body: some View {
        Group {
            switch sessionViewModel.route {
            case .loading:
                ProgressView("Restoring session...")
                    .accessibilityIdentifier("app.restoringSession")
            case .loggedOut:
                LoginView(
                    viewModel: LoginViewModel(
                        authService: authService,
                        sessionStore: sessionStore,
                        onAuthenticated: sessionViewModel.acceptAuthenticatedSession
                    )
                )
            case let .loggedIn(session):
                AuthenticatedHomeView(
                    session: session,
                    signOut: {
                        Task {
                            await sessionViewModel.signOut()
                        }
                    }
                )
            }
        }
        .task {
            await sessionViewModel.restoreSession()
        }
        .animation(.default, value: sessionViewModel.route)
    }
}
