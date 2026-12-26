public protocol SessionStoring: AnyObject, Sendable {
    func loadCurrentSession() async throws -> AuthenticatedSession?
    func save(_ session: AuthenticatedSession) async throws
    func clearSession() async throws
}
