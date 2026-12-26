import Foundation

public struct CredentialAccessPolicy: Codable, Hashable, Sendable {
    public var allowedSourceIDs: Set<String>
    public var allowedPluginIDs: Set<String>
    public var requiresUserApproval: Bool
    public var allowsBackgroundAccess: Bool
    public var isReadOnly: Bool
    public var expiresAt: Date?

    public init(
        allowedSourceIDs: Set<String> = [],
        allowedPluginIDs: Set<String> = [],
        requiresUserApproval: Bool = false,
        allowsBackgroundAccess: Bool = true,
        isReadOnly: Bool = true,
        expiresAt: Date? = nil
    ) {
        self.allowedSourceIDs = allowedSourceIDs
        self.allowedPluginIDs = allowedPluginIDs
        self.requiresUserApproval = requiresUserApproval
        self.allowsBackgroundAccess = allowsBackgroundAccess
        self.isReadOnly = isReadOnly
        self.expiresAt = expiresAt
    }

    public static let allowLocalDevelopment = CredentialAccessPolicy()

    public func allows(
        sourceID: String? = nil,
        pluginID: String? = nil,
        at date: Date = Date(),
        userApproved: Bool = false
    ) -> Bool {
        if let expiresAt, date > expiresAt {
            return false
        }

        if requiresUserApproval && !userApproved {
            return false
        }

        if let sourceID, !allowedSourceIDs.isEmpty, !allowedSourceIDs.contains(sourceID) {
            return false
        }

        if let pluginID, !allowedPluginIDs.isEmpty, !allowedPluginIDs.contains(pluginID) {
            return false
        }

        return true
    }

    public func isExpired(at date: Date = Date()) -> Bool {
        guard let expiresAt else {
            return false
        }

        return date > expiresAt
    }
}
