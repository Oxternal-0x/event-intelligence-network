import Foundation
import SwiftData

@Model
public final class UserSession {
    public var id: UUID = UUID()
    public var providerUserID: String = ""
    public var displayName: String?
    public var authProviderRawValue: String = AuthProvider.signInWithApple.rawValue
    public var issuedAt: Date = Date()
    public var expiresAt: Date?
    public var lastAuthenticatedAt: Date = Date()
    public var cloudKitRecordName: String?
    public var isActive: Bool = true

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
        self.authProviderRawValue = authProvider.rawValue
        self.issuedAt = issuedAt
        self.expiresAt = expiresAt
        self.lastAuthenticatedAt = lastAuthenticatedAt
        self.cloudKitRecordName = cloudKitRecordName
        self.isActive = isActive
    }

    public convenience init(session: AuthenticatedSession) {
        self.init(
            id: session.id,
            providerUserID: session.providerUserID,
            displayName: session.displayName,
            authProvider: session.authProvider,
            issuedAt: session.issuedAt,
            expiresAt: session.expiresAt,
            lastAuthenticatedAt: session.lastAuthenticatedAt,
            cloudKitRecordName: session.cloudKitRecordName,
            isActive: session.isActive
        )
    }

    public var snapshot: AuthenticatedSession {
        AuthenticatedSession(
            id: id,
            providerUserID: providerUserID,
            displayName: displayName,
            authProvider: AuthProvider(rawValue: authProviderRawValue) ?? .signInWithApple,
            issuedAt: issuedAt,
            expiresAt: expiresAt,
            lastAuthenticatedAt: lastAuthenticatedAt,
            cloudKitRecordName: cloudKitRecordName,
            isActive: isActive
        )
    }
}
