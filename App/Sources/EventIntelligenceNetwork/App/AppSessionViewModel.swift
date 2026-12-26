import Foundation
import Observation

public enum AppSessionRoute: Equatable {
    case loading
    case loggedOut
    case loggedIn(AuthenticatedSession)
}

@MainActor
@Observable
public final class AppSessionViewModel {
    public private(set) var route: AppSessionRoute = .loading
    public private(set) var errorMessage: String?

    private let sessionStore: any SessionStoring
    private var didRestoreSession = false

    public init(sessionStore: any SessionStoring) {
        self.sessionStore = sessionStore
    }

    public func restoreSession() async {
        guard !didRestoreSession else {
            return
        }

        didRestoreSession = true
        route = .loading

        do {
            if let session = try await sessionStore.loadCurrentSession() {
                route = .loggedIn(session)
            } else {
                route = .loggedOut
            }
        } catch {
            errorMessage = "Unable to restore your session."
            route = .loggedOut
        }
    }

    public func acceptAuthenticatedSession(_ session: AuthenticatedSession) {
        errorMessage = nil
        route = .loggedIn(session)
    }

    public func signOut() async {
        do {
            try await sessionStore.clearSession()
            errorMessage = nil
            route = .loggedOut
        } catch {
            errorMessage = "Unable to sign out. Try again."
        }
    }
}
