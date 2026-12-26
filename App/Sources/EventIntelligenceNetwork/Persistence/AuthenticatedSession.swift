import Foundation

public enum AuthProvider: String, Codable, CaseIterable, Sendable {
    case signInWithApple
}

public struct AuthenticatedSession: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let providerUserID: String
    public let displayName: String?
    public let authProvider: AuthProvider
    public let issuedAt: Date
    public let expiresAt: Date?
    public let lastAuthenticatedAt: Date
    public let cloudKitRecordName: String?
    public let isActive: Bool

    public init(
        id: UUID = UUID(),
        providerUserID: String,
        displayName: String? = nil,
        authProvider: AuthProvider,
        issuedAt: Date = Date(),
        expiresAt: Date? = nil,
        lastAuthenticatedAt: Date = Date(),
        cloudKitRecordName: String? = nil,
        isActive: Bool = true
    ) {
        self.id = id
        self.providerUserID = providerUserID
        self.displayName = displayName
        self.authProvider = authProvider
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
        self.lastAuthenticatedAt = lastAuthenticatedAt
        self.cloudKitRecordName = cloudKitRecordName
        self.isActive = isActive
    }

    public func isExpired(referenceDate: Date = Date()) -> Bool {
        guard let expiresAt else {
            return false
        }

        return expiresAt <= referenceDate
    }
}
