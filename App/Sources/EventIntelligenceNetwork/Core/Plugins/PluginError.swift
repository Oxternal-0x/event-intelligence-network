import Foundation

public enum PluginError: Error, Equatable, Sendable {
    case invalidMetadata(pluginID: String, reason: String)
    case duplicatePluginID(String)
    case pluginNotFound(String)
    case pluginDisabled(String)
    case unsupportedPluginType(String)
    case invalidConfiguration(pluginID: String, reason: String)
    case permissionDenied(pluginID: String, permissions: [PluginPermission])
    case secretStoreUnavailable
    case executionFailed(pluginID: String, reason: String)
}

extension PluginError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidMetadata(let pluginID, let reason):
            "Invalid plugin metadata for \(pluginID): \(reason)"
        case .duplicatePluginID(let pluginID):
            "Plugin id already registered: \(pluginID)"
        case .pluginNotFound(let pluginID):
            "Plugin not found: \(pluginID)"
        case .pluginDisabled(let pluginID):
            "Plugin is disabled: \(pluginID)"
        case .unsupportedPluginType(let pluginID):
            "Unsupported plugin type: \(pluginID)"
        case .invalidConfiguration(let pluginID, let reason):
            "Invalid configuration for \(pluginID): \(reason)"
        case .permissionDenied(let pluginID, let permissions):
            "Permission denied for \(pluginID): \(permissions.map(\.rawValue).sorted().joined(separator: ", "))"
        case .secretStoreUnavailable:
            "Plugin secret store is unavailable."
        case .executionFailed(let pluginID, let reason):
            "Execution failed for \(pluginID): \(reason)"
        }
    }
}
