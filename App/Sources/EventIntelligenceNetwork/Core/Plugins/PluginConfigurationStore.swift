import Foundation

public enum PluginConfigurationStoreError: Error, Equatable, Sendable {
    case sensitiveOptionKey(pluginID: String, optionKey: String)
}

extension PluginConfigurationStoreError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .sensitiveOptionKey(let pluginID, let optionKey):
            "Sensitive plugin configuration option key rejected for \(pluginID): \(optionKey)"
        }
    }
}

public struct PluginConfigurationStore: Sendable {
    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public static func applicationSupport(
        applicationName: String = "EventIntelligenceNetwork"
    ) -> PluginConfigurationStore {
        let baseURL = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.temporaryDirectory

        return PluginConfigurationStore(
            fileURL: baseURL
                .appendingPathComponent(applicationName, isDirectory: true)
                .appendingPathComponent("PluginConfigurations.json")
        )
    }

    public func load() throws -> [String: PluginConfiguration] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return [:]
        }

        let data = try Data(contentsOf: fileURL)
        let persistedState = try JSONDecoder.pluginConfigurationStore.decode(
            PersistedPluginConfigurationState.self,
            from: data
        )
        try validate(persistedState.configurations)
        return persistedState.configurations
    }

    public func save(_ configurations: [String: PluginConfiguration]) throws {
        try validate(configurations)

        let directoryURL = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(
            at: directoryURL,
            withIntermediateDirectories: true
        )

        let persistedState = PersistedPluginConfigurationState(
            configurations: configurations
        )
        let data = try JSONEncoder.pluginConfigurationStore.encode(persistedState)
        try data.write(to: fileURL, options: [.atomic])
    }

    private func validate(_ configurations: [String: PluginConfiguration]) throws {
        for pluginID in configurations.keys.sorted() {
            guard let configuration = configurations[pluginID] else {
                continue
            }

            if let optionKey = PluginConfiguration.sensitiveOptionKey(in: configuration.options) {
                throw PluginConfigurationStoreError.sensitiveOptionKey(
                    pluginID: pluginID,
                    optionKey: optionKey
                )
            }
        }
    }
}

private struct PersistedPluginConfigurationState: Codable, Sendable {
    var schemaVersion: Int
    var configurations: [String: PluginConfiguration]

    init(
        schemaVersion: Int = 1,
        configurations: [String: PluginConfiguration]
    ) {
        self.schemaVersion = schemaVersion
        self.configurations = configurations
    }
}

private extension JSONDecoder {
    static var pluginConfigurationStore: JSONDecoder {
        JSONDecoder()
    }
}

private extension JSONEncoder {
    static var pluginConfigurationStore: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return encoder
    }
}
