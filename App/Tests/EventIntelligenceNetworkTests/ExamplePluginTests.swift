import XCTest
@testable import EventIntelligenceNetwork

final class ExamplePluginTests: XCTestCase {
    func testExampleSignalPluginNormalizesRawSignal() async throws {
        let plugin = ExampleSignalPlugin()
        let context = PluginExecutionContext.test

        let rawSignals = try await plugin.fetchRawSignals(context: context)
        let normalized = try await plugin.normalize(rawSignal: XCTUnwrap(rawSignals.first), context: context)

        XCTAssertEqual(rawSignals.count, 1)
        XCTAssertEqual(normalized.marketCategory, .regulation)
        XCTAssertEqual(normalized.sentiment, .mixed)
        XCTAssertFalse(normalized.evidence.isEmpty)
    }

    func testExamplePipelineProducesOpportunityCandidate() async throws {
        let registry = PluginRegistry(configurationStore: nil)

        try await registry.register(ExampleSignalPlugin())
        try await registry.register(ExampleAnalysisPlugin())
        try await registry.register(ExampleOutputPlugin())

        let opportunities = try await registry.runPipeline(context: .test)

        XCTAssertEqual(opportunities.count, 1)
        XCTAssertEqual(opportunities.first?.category, .regulation)
        XCTAssertFalse(opportunities.first?.evidence.isEmpty ?? true)
    }
}
