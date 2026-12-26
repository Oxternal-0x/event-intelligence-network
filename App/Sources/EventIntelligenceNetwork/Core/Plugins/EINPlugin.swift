import Foundation

public enum PluginCategory: String, CaseIterable, Codable, Hashable, Sendable {
    case signalSource = "signal-source"
    case analysis
    case output

    public var displayName: String {
        switch self {
        case .signalSource:
            "Signal Source"
        case .analysis:
            "Analysis"
        case .output:
            "Output"
        }
    }
}

public enum PluginPermission: String, CaseIterable, Codable, Hashable, Sendable {
    case network
    case localFileRead = "local-file-read"
    case localFileWrite = "local-file-write"
    case keychain
    case database
    case localModel = "local-model"
    case notifications

    public var displayName: String {
        switch self {
        case .network:
            "Network"
        case .localFileRead:
            "File Read"
        case .localFileWrite:
            "File Write"
        case .keychain:
            "Keychain"
        case .database:
            "Database"
        case .localModel:
            "Local Model"
        case .notifications:
            "Notifications"
        }
    }
}

public struct PluginMetadata: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let description: String
    public let version: String
    public let category: PluginCategory
    public let permissions: Set<PluginPermission>
    public let defaultEnabled: Bool
    public let author: String?

    public init(
        id: String,
        name: String,
        description: String,
        version: String,
        category: PluginCategory,
        permissions: Set<PluginPermission> = [],
        defaultEnabled: Bool = true,
        author: String? = nil
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.version = version
        self.category = category
        self.permissions = permissions
        self.defaultEnabled = defaultEnabled
        self.author = author
    }

    public func validate() throws {
        let trimmedID = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedID.isEmpty else {
            throw PluginError.invalidMetadata(pluginID: id, reason: "Plugin metadata id cannot be empty.")
        }

        guard trimmedID == id else {
            throw PluginError.invalidMetadata(pluginID: id, reason: "Plugin metadata id cannot contain leading or trailing whitespace.")
        }

        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw PluginError.invalidMetadata(pluginID: id, reason: "Plugin metadata name cannot be empty.")
        }

        guard !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw PluginError.invalidMetadata(pluginID: id, reason: "Plugin metadata description cannot be empty.")
        }

        guard !version.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw PluginError.invalidMetadata(pluginID: id, reason: "Plugin metadata version cannot be empty.")
        }
    }
}

public protocol EINPlugin: Sendable {
    var metadata: PluginMetadata { get }

    func validate(
        configuration: PluginConfiguration,
        context: PluginExecutionContext
    ) throws
}

public extension EINPlugin {
    func validate(
        configuration: PluginConfiguration,
        context: PluginExecutionContext
    ) throws {
        guard !metadata.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw PluginError.invalidConfiguration(
                pluginID: metadata.id,
                reason: "Plugin metadata id cannot be empty."
            )
        }

        guard configuration.isEnabled else {
            throw PluginError.pluginDisabled(metadata.id)
        }

        let grantedPermissions = context.allowedPermissions.union(configuration.approvedPermissions)
        let missingPermissions = metadata.permissions.subtracting(grantedPermissions)
        guard missingPermissions.isEmpty else {
            throw PluginError.permissionDenied(
                pluginID: metadata.id,
                permissions: missingPermissions.sorted { $0.rawValue < $1.rawValue }
            )
        }
    }
}
