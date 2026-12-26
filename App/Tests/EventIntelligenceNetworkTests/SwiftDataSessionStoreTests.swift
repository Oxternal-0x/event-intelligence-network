import Foundation
import SwiftData
import Testing
@testable import EventIntelligenceNetwork

@Suite("SwiftDataSessionStore")
@MainActor
struct SwiftDataSessionStoreTests {
    @Test("saving a session restores it from SwiftData")
    func saveAndRestoreSession() async throws {
        let store = try makeStore()
        let session = AuthenticatedSession(
            id: UUID(uuidString: "22222222-2222-2222-2222-222222222222")!,
            providerUserID: "apple-user-2",
            displayName: "Persisted User",
            authProvider: .signInWithApple,
            issuedAt: Date(timeIntervalSince1970: 200),
            lastAuthenticatedAt: Date(timeIntervalSince1970: 200)
        )

        try await store.save(session)
        let restoredSession = try await store.loadCurrentSession()

        #expect(restoredSession == session)
    }

    @Test("saving a new session replaces the active session")
    func saveReplacesActiveSession() async throws {
        let store = try makeStore()
        let firstSession = AuthenticatedSession(
            id: UUID(uuidString: "33333333-3333-3333-3333-333333333333")!,
            providerUserID: "apple-user-3",
            displayName: "First User",
            authProvider: .signInWithApple,
            issuedAt: Date(timeIntervalSince1970: 300),
            lastAuthenticatedAt: Date(timeIntervalSince1970: 300)
        )
        let secondSession = AuthenticatedSession(
            id: UUID(uuidString: "44444444-4444-4444-4444-444444444444")!,
            providerUserID: "apple-user-4",
            displayName: "Second User",
            authProvider: .signInWithApple,
            issuedAt: Date(timeIntervalSince1970: 400),
            lastAuthenticatedAt: Date(timeIntervalSince1970: 400)
        )

        try await store.save(firstSession)
        try await store.save(secondSession)
        let restoredSession = try await store.loadCurrentSession()

        #expect(restoredSession == secondSession)
    }

    @Test("clearing a session removes authenticated state")
    func clearSessionRemovesAuthenticatedState() async throws {
        let store = try makeStore()
        let session = AuthenticatedSession(
            providerUserID: "apple-user-5",
            displayName: "Cleared User",
            authProvider: .signInWithApple
        )

        try await store.save(session)
        try await store.clearSession()
        let restoredSession = try await store.loadCurrentSession()

        #expect(restoredSession == nil)
    }

    private func makeStore() throws -> SwiftDataSessionStore {
        let container = try AppModelContainer.make(inMemory: true)
        return SwiftDataSessionStore(modelContext: ModelContext(container))
    }
}
