import Foundation

public actor PluginRegistry {
    public struct PluginState: Identifiable, Codable, Hashable, Sendable {
        public var id: String { metadata.id }
        public let metadata: PluginMetadata
        public let configuration: PluginConfiguration
        public let lastRunStatus: PluginRunStatus

        public init(
            metadata: PluginMetadata,
            configuration: PluginConfiguration,
            lastRunStatus: PluginRunStatus
        ) {
            self.metadata = metadata
            self.configuration = configuration
            self.lastRunStatus = lastRunStatus
        }
    }

    private var signalPlugins: [String: any SignalSourcePlugin] = [:]
    private var analysisPlugins: [String: any AnalysisPlugin] = [:]
    private var outputPlugins: [String: any OutputPlugin] = [:]
    private var configurations: [String: PluginConfiguration] = [:]
    private var statuses: [String: PluginRunStatus] = [:]
    private let configurationStore: PluginConfigurationStore?
    private let pluginSecretStore: (any PluginSecretStore)?

    public init(
        configurationStore: PluginConfigurationStore? = .applicationSupport(),
        pluginSecretStore: (any PluginSecretStore)? = nil
    ) {
        self.configurationStore = configurationStore
        self.pluginSecretStore = pluginSecretStore
        self.configurations = Self.loadConfigurations(from: configurationStore)
    }

    public func register(_ plugin: any SignalSourcePlugin) throws {
        try plugin.metadata.validate()
        guard plugin.metadata.category == .signalSource else {
            throw PluginError.unsupportedPluginType(plugin.metadata.id)
        }

        try ensureUniquePluginID(plugin.metadata.id)
        signalPlugins[plugin.metadata.id] = plugin
        seedState(for: plugin.metadata)
    }

    public func register(_ plugin: any AnalysisPlugin) throws {
        try plugin.metadata.validate()
        guard plugin.metadata.category == .analysis else {
            throw PluginError.unsupportedPluginType(plugin.metadata.id)
        }

        try ensureUniquePluginID(plugin.metadata.id)
        analysisPlugins[plugin.metadata.id] = plugin
        seedState(for: plugin.metadata)
    }

    public func register(_ plugin: any OutputPlugin) throws {
        try plugin.metadata.validate()
        guard plugin.metadata.category == .output else {
            throw PluginError.unsupportedPluginType(plugin.metadata.id)
        }

        try ensureUniquePluginID(plugin.metadata.id)
        outputPlugins[plugin.metadata.id] = plugin
        seedState(for: plugin.metadata)
    }

    public func listPlugins(category: PluginCategory? = nil) -> [PluginState] {
        metadataList()
            .filter { metadata in
                guard let category else { return true }
                return metadata.category == category
            }
            .map { metadata in
                state(for: metadata)
            }
            .sorted(by: sortPluginStates)
    }

    public func state(forPluginID pluginID: String) throws -> PluginState {
        guard let metadata = metadata(for: pluginID) else {
            throw PluginError.pluginNotFound(pluginID)
        }

        return state(for: metadata)
    }

    public func pluginMetadata(forPluginID pluginID: String) throws -> PluginMetadata {
        guard let metadata = metadata(for: pluginID) else {
            throw PluginError.pluginNotFound(pluginID)
        }

        return metadata
    }

    public func plugin(forPluginID pluginID: String) throws -> any EINPlugin {
        if let plugin = signalPlugins[pluginID] {
            return plugin
        }

        if let plugin = analysisPlugins[pluginID] {
            return plugin
        }

        if let plugin = outputPlugins[pluginID] {
            return plugin
        }

        throw PluginError.pluginNotFound(pluginID)
    }

    public func signalSourcePlugin(forPluginID pluginID: String) throws -> any SignalSourcePlugin {
        guard let plugin = signalPlugins[pluginID] else {
            throw PluginError.pluginNotFound(pluginID)
        }

        return plugin
    }

    public func analysisPlugin(forPluginID pluginID: String) throws -> any AnalysisPlugin {
        guard let plugin = analysisPlugins[pluginID] else {
            throw PluginError.pluginNotFound(pluginID)
        }

        return plugin
    }

    public func outputPlugin(forPluginID pluginID: String) throws -> any OutputPlugin {
        guard let plugin = outputPlugins[pluginID] else {
            throw PluginError.pluginNotFound(pluginID)
        }

        return plugin
    }

    public func pluginStates(category: PluginCategory) -> [PluginState] {
        listPlugins(category: category)
    }

    public func setPluginEnabled(id pluginID: String, isEnabled: Bool) throws {
        guard let metadata = metadata(for: pluginID) else {
            throw PluginError.pluginNotFound(pluginID)
        }

        var configuration = configurations[pluginID] ?? PluginConfiguration(isEnabled: metadata.defaultEnabled)
        configuration.isEnabled = isEnabled
        try setConfiguration(configuration, forPluginID: pluginID)
    }

    public func updateConfiguration(_ configuration: PluginConfiguration, forPluginID pluginID: String) throws {
        try ensureRegisteredPlugin(pluginID)
        try setConfiguration(configuration, forPluginID: pluginID)
    }

    public func configuration(forPluginID pluginID: String) throws -> PluginConfiguration {
        guard let metadata = metadata(for: pluginID) else {
            throw PluginError.pluginNotFound(pluginID)
        }

        return configurations[pluginID] ?? PluginConfiguration(isEnabled: metadata.defaultEnabled)
    }

    public func updateSecret(
        _ secret: ResolvedSecret,
        forPluginID pluginID: String,
        key: String,
        kind: CredentialKind
    ) async throws {
        try ensureRegisteredPlugin(pluginID)
        guard let pluginSecretStore else {
            throw PluginError.secretStoreUnavailable
        }

        try await pluginSecretStore.saveSecret(secret, forPluginID: pluginID, key: key, kind: kind)
    }

    public func secret(
        forPluginID pluginID: String,
        key: String,
        kind: CredentialKind
    ) async throws -> CredentialResolutionResult {
        try ensureRegisteredPlugin(pluginID)
        guard let pluginSecretStore else {
            throw PluginError.secretStoreUnavailable
        }

        return try await pluginSecretStore.loadSecret(forPluginID: pluginID, key: key, kind: kind)
    }

    public func deleteSecret(
        forPluginID pluginID: String,
        key: String,
        kind: CredentialKind
    ) async throws {
        try ensureRegisteredPlugin(pluginID)
        guard let pluginSecretStore else {
            throw PluginError.secretStoreUnavailable
        }

        try await pluginSecretStore.deleteSecret(forPluginID: pluginID, key: key, kind: kind)
    }

    public func runSignalPlugins(context: PluginExecutionContext) async throws -> [NormalizedSignal] {
        var allSignals: [NormalizedSignal] = []
        let plugins = sortedSignalSourcePlugins()

        for plugin in plugins {
            let signals = try await runPlugin(plugin, context: context, emptyOutput: []) { plugin, runContext in
                try await plugin.runSignalPipeline(context: runContext)
            }
            allSignals.append(contentsOf: signals)
        }

        return allSignals
    }

    public func runSignalPlugin(
        id pluginID: String,
        context: PluginExecutionContext
    ) async throws -> [NormalizedSignal] {
        let plugin = try signalSourcePlugin(forPluginID: pluginID)
        return try await runPlugin(plugin, context: context, emptyOutput: []) { plugin, runContext in
            try await plugin.runSignalPipeline(context: runContext)
        }
    }

    public func runAnalysisPlugins(
        signals: [NormalizedSignal],
        context: PluginExecutionContext
    ) async throws -> [AnalyzedSignal] {
        var allAnalyses: [AnalyzedSignal] = []
        let plugins = sortedAnalysisPlugins()

        for plugin in plugins {
            let analyses = try await runPlugin(plugin, context: context, emptyOutput: []) { plugin, runContext in
                try await plugin.analyze(signals: signals, context: runContext)
            }
            allAnalyses.append(contentsOf: analyses)
        }

        return allAnalyses
    }

    public func runAnalysisPlugin(
        id pluginID: String,
        signals: [NormalizedSignal],
        context: PluginExecutionContext
    ) async throws -> [AnalyzedSignal] {
        let plugin = try analysisPlugin(forPluginID: pluginID)
        return try await runPlugin(plugin, context: context, emptyOutput: []) { plugin, runContext in
            try await plugin.analyze(signals: signals, context: runContext)
        }
    }

    public func runOutputPlugins(
        analyses: [AnalyzedSignal],
        context: PluginExecutionContext
    ) async throws -> [OpportunityCandidate] {
        var allOutputs: [OpportunityCandidate] = []
        let plugins = sortedOutputPlugins()

        for plugin in plugins {
            let outputs = try await runPlugin(plugin, context: context, emptyOutput: []) { plugin, runContext in
                try await plugin.generateOutput(from: analyses, context: runContext)
            }
            allOutputs.append(contentsOf: outputs)
        }

        return allOutputs
    }

    public func runOutputPlugin(
        id pluginID: String,
        analyses: [AnalyzedSignal],
        context: PluginExecutionContext
    ) async throws -> [OpportunityCandidate] {
        let plugin = try outputPlugin(forPluginID: pluginID)
        return try await runPlugin(plugin, context: context, emptyOutput: []) { plugin, runContext in
            try await plugin.generateOutput(from: analyses, context: runContext)
        }
    }

    public func runPipeline(context: PluginExecutionContext) async throws -> [OpportunityCandidate] {
        let signals = try await runSignalPlugins(context: context)
        let analyses = try await runAnalysisPlugins(signals: signals, context: context)
        return try await runOutputPlugins(analyses: analyses, context: context)
    }

    private func runPlugin<Plugin: EINPlugin, Output: Sendable>(
        _ plugin: Plugin,
        context: PluginExecutionContext,
        emptyOutput: @autoclosure () -> Output,
        execute: (Plugin, PluginExecutionContext) async throws -> Output
    ) async throws -> Output {
        let pluginID = plugin.metadata.id
        let configuration = configurations[pluginID] ?? PluginConfiguration(isEnabled: plugin.metadata.defaultEnabled)

        guard configuration.isEnabled else {
            statuses[pluginID] = PluginRunStatus(
                state: .skipped,
                message: "Plugin disabled.",
                completedAt: context.now
            )
            return emptyOutput()
        }

        let runContext = context
            .mergingFeatureFlags(configuration.featureFlags)
            .granting(configuration.approvedPermissions)

        do {
            try plugin.validate(configuration: configuration, context: runContext)
        } catch {
            statuses[pluginID] = PluginRunStatus(
                state: .failed,
                message: error.localizedDescription,
                completedAt: Date()
            )
            throw error
        }

        let startedAt = context.now
        statuses[pluginID] = PluginRunStatus(
            state: .running,
            message: "Running.",
            startedAt: startedAt
        )

        do {
            let output = try await execute(plugin, runContext)
            statuses[pluginID] = PluginRunStatus(
                state: .succeeded,
                message: "Completed.",
                startedAt: startedAt,
                completedAt: context.now
            )
            return output
        } catch {
            statuses[pluginID] = PluginRunStatus(
                state: .failed,
                message: error.localizedDescription,
                startedAt: startedAt,
                completedAt: context.now
            )
            throw PluginError.executionFailed(
                pluginID: pluginID,
                reason: error.localizedDescription
            )
        }
    }

    private func ensureUniquePluginID(_ pluginID: String) throws {
        guard metadata(for: pluginID) == nil else {
            throw PluginError.duplicatePluginID(pluginID)
        }
    }

    private func ensureRegisteredPlugin(_ pluginID: String) throws {
        guard metadata(for: pluginID) != nil else {
            throw PluginError.pluginNotFound(pluginID)
        }
    }

    private func seedState(for metadata: PluginMetadata) {
        if configurations[metadata.id] == nil {
            configurations[metadata.id] = PluginConfiguration(isEnabled: metadata.defaultEnabled)
        }
        statuses[metadata.id] = .never
    }

    private func setConfiguration(_ configuration: PluginConfiguration, forPluginID pluginID: String) throws {
        let previousConfigurations = configurations
        configurations[pluginID] = configuration

        do {
            try configurationStore?.save(configurations)
        } catch {
            configurations = previousConfigurations
            throw error
        }
    }

    private static func loadConfigurations(
        from configurationStore: PluginConfigurationStore?
    ) -> [String: PluginConfiguration] {
        guard let configurationStore else {
            return [:]
        }

        return (try? configurationStore.load()) ?? [:]
    }

    private func metadataList() -> [PluginMetadata] {
        Array(signalPlugins.values.map(\.metadata))
            + Array(analysisPlugins.values.map(\.metadata))
            + Array(outputPlugins.values.map(\.metadata))
    }

    private func metadata(for pluginID: String) -> PluginMetadata? {
        signalPlugins[pluginID]?.metadata
            ?? analysisPlugins[pluginID]?.metadata
            ?? outputPlugins[pluginID]?.metadata
    }

    private func state(for metadata: PluginMetadata) -> PluginState {
        PluginState(
            metadata: metadata,
            configuration: configurations[metadata.id] ?? PluginConfiguration(isEnabled: metadata.defaultEnabled),
            lastRunStatus: statuses[metadata.id] ?? .never
        )
    }

    private func sortedSignalSourcePlugins() -> [any SignalSourcePlugin] {
        Array(signalPlugins.values).sorted { $0.metadata.id < $1.metadata.id }
    }

    private func sortedAnalysisPlugins() -> [any AnalysisPlugin] {
        Array(analysisPlugins.values).sorted { $0.metadata.id < $1.metadata.id }
    }

    private func sortedOutputPlugins() -> [any OutputPlugin] {
        Array(outputPlugins.values).sorted { $0.metadata.id < $1.metadata.id }
    }

    private func sortPluginStates(_ lhs: PluginState, _ rhs: PluginState) -> Bool {
        if lhs.metadata.category == rhs.metadata.category {
            return lhs.metadata.id < rhs.metadata.id
        }

        return executionOrder(lhs.metadata.category) < executionOrder(rhs.metadata.category)
    }

    private func executionOrder(_ category: PluginCategory) -> Int {
        switch category {
        case .signalSource:
            0
        case .analysis:
            1
        case .output:
            2
        }
    }
}
