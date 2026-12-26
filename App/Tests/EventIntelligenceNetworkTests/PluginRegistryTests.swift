import XCTest
@testable import EventIntelligenceNetwork

final class PluginRegistryTests: XCTestCase {
    func testRegistersAndListsPlugins() async throws {
        let registry = PluginRegistry(configurationStore: nil)

        try await registry.register(ExampleSignalPlugin())
        try await registry.register(ExampleAnalysisPlugin())
        try await registry.register(ExampleOutputPlugin())

        let plugins = await registry.listPlugins()

        XCTAssertEqual(plugins.count, 3)
        XCTAssertEqual(
            Set(plugins.map(\.metadata.category)),
            [.signalSource, .analysis, .output]
        )
    }

    func testRejectsDuplicatePluginID() async throws {
        let registry = PluginRegistry(configurationStore: nil)

        try await registry.register(ExampleSignalPlugin())

        do {
            try await registry.register(ExampleSignalPlugin())
            XCTFail("Expected duplicate plugin id error.")
        } catch PluginError.duplicatePluginID(let pluginID) {
            XCTAssertEqual(pluginID, "ein.example.signal.ai-regulation-volume")
        }
    }

    func testDisabledSignalPluginDoesNotRun() async throws {
        let registry = PluginRegistry(configurationStore: nil)
        let plugin = ExampleSignalPlugin()

        try await registry.register(plugin)
        try await registry.setPluginEnabled(id: plugin.metadata.id, isEnabled: false)

        let signals = try await registry.runSignalPlugins(context: .test)
        let state = try await registry.state(forPluginID: plugin.metadata.id)

        XCTAssertTrue(signals.isEmpty)
        XCTAssertEqual(state.lastRunStatus.state, .skipped)
    }

    func testRetrievesPluginsByConcreteType() async throws {
        let registry = PluginRegistry(configurationStore: nil)
        let signalPlugin = ExampleSignalPlugin()
        let analysisPlugin = ExampleAnalysisPlugin()
        let outputPlugin = ExampleOutputPlugin()

        try await registry.register(signalPlugin)
        try await registry.register(analysisPlugin)
        try await registry.register(outputPlugin)

        let retrievedSignal = try await registry.signalSourcePlugin(forPluginID: signalPlugin.metadata.id)
        let retrievedAnalysis = try await registry.analysisPlugin(forPluginID: analysisPlugin.metadata.id)
        let retrievedOutput = try await registry.outputPlugin(forPluginID: outputPlugin.metadata.id)

        XCTAssertEqual(retrievedSignal.sourceType, .syntheticExample)
        XCTAssertEqual(retrievedAnalysis.metadata.category, .analysis)
        XCTAssertEqual(retrievedOutput.outputKind, .dashboardCard)
    }

    func testRejectsInvalidMetadataAtRegistration() async throws {
        let registry = PluginRegistry(configurationStore: nil)

        do {
            try await registry.register(InvalidMetadataSignalPlugin())
            XCTFail("Expected invalid metadata error.")
        } catch PluginError.invalidMetadata(let pluginID, let reason) {
            XCTAssertEqual(pluginID, "")
            XCTAssertTrue(reason.contains("id"))
        }
    }

    func testPermissionDeniedIsStructured() async throws {
        let registry = PluginRegistry(configurationStore: nil)
        let plugin = PermissionedSignalPlugin()

        try await registry.register(plugin)

        do {
            _ = try await registry.runSignalPlugin(id: plugin.metadata.id, context: PluginExecutionContext())
            XCTFail("Expected permission denied error.")
        } catch PluginError.permissionDenied(let pluginID, let permissions) {
            XCTAssertEqual(pluginID, plugin.metadata.id)
            XCTAssertEqual(permissions, [.network])
        }
    }
}

private struct InvalidMetadataSignalPlugin: SignalSourcePlugin {
    let metadata = PluginMetadata(
        id: "",
        name: "Invalid",
        description: "Invalid metadata fixture.",
        version: "0.1.0",
        category: .signalSource
    )

    let sourceType: SignalSourceType = "invalid"

    func fetchRawSignals(context: PluginExecutionContext) async throws -> [RawSignal] {
        []
    }

    func normalize(rawSignal: RawSignal, context: PluginExecutionContext) async throws -> NormalizedSignal {
        throw PluginError.executionFailed(pluginID: metadata.id, reason: "Fixture should not normalize.")
    }
}

private struct PermissionedSignalPlugin: SignalSourcePlugin {
    let metadata = PluginMetadata(
        id: "ein.test.source.permissioned",
        name: "Permissioned Source",
        description: "Requires network permission.",
        version: "0.1.0",
        category: .signalSource,
        permissions: [.network]
    )

    let sourceType: SignalSourceType = "permissioned"

    func fetchRawSignals(context: PluginExecutionContext) async throws -> [RawSignal] {
        []
    }

    func normalize(rawSignal: RawSignal, context: PluginExecutionContext) async throws -> NormalizedSignal {
        throw PluginError.executionFailed(pluginID: metadata.id, reason: "Fixture should not normalize.")
    }
}
