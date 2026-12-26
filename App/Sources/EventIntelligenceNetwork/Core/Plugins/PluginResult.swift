import Foundation

public struct PluginResult<Output: Sendable>: Sendable {
    public let pluginID: String
    public let metadata: PluginMetadata
    public let value: Output
    public let startedAt: Date
    public let completedAt: Date
    public let warnings: [String]

    public init(
        pluginID: String,
        metadata: PluginMetadata,
        value: Output,
        startedAt: Date,
        completedAt: Date = Date(),
        warnings: [String] = []
    ) {
        self.pluginID = pluginID
        self.metadata = metadata
        self.value = value
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.warnings = warnings
    }
}
