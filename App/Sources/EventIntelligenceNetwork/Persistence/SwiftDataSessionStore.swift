import Foundation
import SwiftData

@MainActor
public final class SwiftDataSessionStore: SessionStoring {
    private let modelContext: ModelContext

    public init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    public func loadCurrentSession() async throws -> AuthenticatedSession? {
        var descriptor = FetchDescriptor<UserSession>(
            predicate: #Predicate<UserSession> { session in
                session.isActive == true
            },
            sortBy: [
                SortDescriptor(\UserSession.lastAuthenticatedAt, order: .reverse)
            ]
        )
        descriptor.fetchLimit = 1

        guard let session = try modelContext.fetch(descriptor).first?.snapshot else {
            return nil
        }

        if session.isExpired() {
            try await clearSession()
            return nil
        }

        return session
    }

    public func save(_ session: AuthenticatedSession) async throws {
        let activeSessions = try fetchActiveSessions()
        for activeSession in activeSessions {
            activeSession.isActive = false
        }

        modelContext.insert(UserSession(session: session))
        try modelContext.save()
    }

    public func clearSession() async throws {
        let activeSessions = try fetchActiveSessions()
        for activeSession in activeSessions {
            activeSession.isActive = false
        }

        try modelContext.save()
    }

    private func fetchActiveSessions() throws -> [UserSession] {
        let descriptor = FetchDescriptor<UserSession>(
            predicate: #Predicate<UserSession> { session in
                session.isActive == true
            },
            sortBy: [
                SortDescriptor(\UserSession.lastAuthenticatedAt, order: .reverse)
            ]
        )

        return try modelContext.fetch(descriptor)
    }
}
