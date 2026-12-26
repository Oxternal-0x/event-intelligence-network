import XCTest
@testable import EventIntelligenceNetwork

final class IntelligencePipelineTests: XCTestCase {
    private let fixedRunID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
    private let fixedDate = Date(timeIntervalSince1970: 1_800_000_000)

    func testFullPipelineReturnsStructuredRunResult() async throws {
        let registry = PluginRegistry(configurationStore: nil)
        try await registry.register(ExampleSignalPlugin())
        try await registry.register(ExampleAnalysisPlugin())
        try await registry.register(ExampleOutputPlugin())

        let pipeline = IntelligencePipeline(registry: registry)
        let result = await pipeline.run(context: fixedContext)

        XCTAssertEqual(result.runID, fixedRunID)
        XCTAssertEqual(result.startedAt, fixedDate)
        XCTAssertEqual(result.completedAt, fixedDate)
        XCTAssertEqual(result.normalizedSignals.count, 1)
        XCTAssertEqual(result.analyzedSignals.count, 1)
        XCTAssertEqual(result.opportunities.count, 1)
        XCTAssertEqual(result.stageResults.count, 3)
        XCTAssertTrue(result.errors.isEmpty)
        XCTAssertEqual(Set(result.stageResults.map(\.status)), [.succeeded])
    }

    func testSourcePluginFailureIsIsolated() async throws {
        let registry = PluginRegistry(configurationStore: nil)
        try await registry.register(FailingSignalPlugin())
        try await registry.register(ExampleSignalPlugin())
        try await registry.register(ExampleAnalysisPlugin())
        try await registry.register(ExampleOutputPlugin())

        let result = await IntelligencePipeline(registry: registry).run(context: fixedContext)

        XCTAssertEqual(result.normalizedSignals.count, 1)
        XCTAssertEqual(result.opportunities.count, 1)
        XCTAssertEqual(result.errors.map(\.pluginID), ["ein.test.source.failing"])
        XCTAssertEqual(result.stageResults.filter { $0.stage == .signalSource && $0.status == .failed }.count, 1)
    }

    func testAnalysisPluginFailureIsIsolated() async throws {
        let registry = PluginRegistry(configurationStore: nil)
        try await registry.register(ExampleSignalPlugin())
        try await registry.register(FailingAnalysisPlugin())
        try await registry.register(ExampleAnalysisPlugin())
        try await registry.register(ExampleOutputPlugin())

        let result = await IntelligencePipeline(registry: registry).run(context: fixedContext)

        XCTAssertEqual(result.analyzedSignals.count, 1)
        XCTAssertEqual(result.opportunities.count, 1)
        XCTAssertEqual(result.errors.map(\.pluginID), ["ein.test.analysis.failing"])
        XCTAssertEqual(result.stageResults.filter { $0.stage == .analysis && $0.status == .failed }.count, 1)
    }

    func testOutputPluginFailureIsIsolated() async throws {
        let registry = PluginRegistry(configurationStore: nil)
        try await registry.register(ExampleSignalPlugin())
        try await registry.register(ExampleAnalysisPlugin())
        try await registry.register(FailingOutputPlugin())
        try await registry.register(ExampleOutputPlugin())

        let result = await IntelligencePipeline(registry: registry).run(context: fixedContext)

        XCTAssertEqual(result.opportunities.count, 1)
        XCTAssertEqual(result.errors.map(\.pluginID), ["ein.test.output.failing"])
        XCTAssertEqual(result.stageResults.filter { $0.stage == .output && $0.status == .failed }.count, 1)
    }

    func testDisabledPluginIsSkippedByPipeline() async throws {
        let registry = PluginRegistry(configurationStore: nil)
        let disabledPlugin = ExampleSignalPlugin()
        try await registry.register(disabledPlugin)
        try await registry.register(ExampleAnalysisPlugin())
        try await registry.register(ExampleOutputPlugin())
        try await registry.setPluginEnabled(id: disabledPlugin.metadata.id, isEnabled: false)

        let result = await IntelligencePipeline(registry: registry).run(context: fixedContext)

        XCTAssertTrue(result.normalizedSignals.isEmpty)
        XCTAssertTrue(result.opportunities.isEmpty)
        XCTAssertEqual(result.stageResults.first?.status, .skipped)
        XCTAssertEqual(result.stageResults.first?.pluginID, disabledPlugin.metadata.id)
    }

    func testDeterministicPipelineFixturesProduceStableResults() async throws {
        let firstRegistry = PluginRegistry(configurationStore: nil)
        try await firstRegistry.register(DeterministicSignalPlugin())
        try await firstRegistry.register(DeterministicAnalysisPlugin())
        try await firstRegistry.register(DeterministicOutputPlugin())

        let secondRegistry = PluginRegistry(configurationStore: nil)
        try await secondRegistry.register(DeterministicSignalPlugin())
        try await secondRegistry.register(DeterministicAnalysisPlugin())
        try await secondRegistry.register(DeterministicOutputPlugin())

        let first = await IntelligencePipeline(registry: firstRegistry).run(context: fixedContext)
        let second = await IntelligencePipeline(registry: secondRegistry).run(context: fixedContext)

        XCTAssertEqual(first.normalizedSignals, second.normalizedSignals)
        XCTAssertEqual(first.analyzedSignals, second.analyzedSignals)
        XCTAssertEqual(first.opportunities, second.opportunities)
        XCTAssertEqual(first.stageResults, second.stageResults)
    }

    private var fixedContext: PluginExecutionContext {
        PluginExecutionContext(
            runID: fixedRunID,
            now: fixedDate,
            environment: .test,
            allowedPermissions: Set(PluginPermission.allCases)
        )
    }
}

private struct FailingSignalPlugin: SignalSourcePlugin {
    let metadata = PluginMetadata(
        id: "ein.test.source.failing",
        name: "Failing Source",
        description: "Fails during source fetch.",
        version: "0.1.0",
        category: .signalSource
    )

    let sourceType: SignalSourceType = "failing-source"

    func fetchRawSignals(context: PluginExecutionContext) async throws -> [RawSignal] {
        throw FixtureError.expectedFailure("source failed")
    }

    func normalize(rawSignal: RawSignal, context: PluginExecutionContext) async throws -> NormalizedSignal {
        throw FixtureError.expectedFailure("not reached")
    }
}

private struct FailingAnalysisPlugin: AnalysisPlugin {
    let metadata = PluginMetadata(
        id: "ein.test.analysis.failing",
        name: "Failing Analysis",
        description: "Fails during analysis.",
        version: "0.1.0",
        category: .analysis
    )

    func analyze(signals: [NormalizedSignal], context: PluginExecutionContext) async throws -> [AnalyzedSignal] {
        throw FixtureError.expectedFailure("analysis failed")
    }
}

private struct FailingOutputPlugin: OutputPlugin {
    let metadata = PluginMetadata(
        id: "ein.test.output.failing",
        name: "Failing Output",
        description: "Fails during output generation.",
        version: "0.1.0",
        category: .output
    )

    let outputKind: OutputPluginKind = .dashboardCard

    func generateOutput(from analyses: [AnalyzedSignal], context: PluginExecutionContext) async throws -> [OpportunityCandidate] {
        throw FixtureError.expectedFailure("output failed")
    }
}

private struct DeterministicSignalPlugin: SignalSourcePlugin {
    private let rawID = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
    private let signalID = UUID(uuidString: "33333333-3333-3333-3333-333333333333")!

    let metadata = PluginMetadata(
        id: "ein.test.source.deterministic",
        name: "Deterministic Source",
        description: "Emits fixed signal fixtures.",
        version: "0.1.0",
        category: .signalSource
    )

    let sourceType: SignalSourceType = "deterministic"

    func fetchRawSignals(context: PluginExecutionContext) async throws -> [RawSignal] {
        [
            RawSignal(
                id: rawID,
                sourceType: sourceType,
                sourceName: "Fixture Source",
                receivedAt: context.now,
                content: "Fixed raw signal.",
                payloadReference: "fixture://raw-signal"
            )
        ]
    }

    func normalize(rawSignal: RawSignal, context: PluginExecutionContext) async throws -> NormalizedSignal {
        NormalizedSignal(
            id: signalID,
            rawSignalID: rawSignal.id,
            title: "Fixed signal",
            summary: rawSignal.content,
            source: rawSignal.sourceName,
            timestamp: context.now,
            entities: ["FixtureCo"],
            marketCategory: .productDemand,
            sentiment: .positive,
            confidenceScore: 0.80,
            evidence: [],
            tags: ["fixture"],
            rawPayloadReference: rawSignal.payloadReference
        )
    }
}

private struct DeterministicAnalysisPlugin: AnalysisPlugin {
    private let analysisID = UUID(uuidString: "44444444-4444-4444-4444-444444444444")!

    let metadata = PluginMetadata(
        id: "ein.test.analysis.deterministic",
        name: "Deterministic Analysis",
        description: "Scores fixed signal fixtures.",
        version: "0.1.0",
        category: .analysis
    )

    func analyze(signals: [NormalizedSignal], context: PluginExecutionContext) async throws -> [AnalyzedSignal] {
        signals.map { signal in
            AnalyzedSignal(
                id: analysisID,
                signal: signal,
                score: SignalScore(
                    sourceReliability: 0.80,
                    recency: 0.90,
                    marketRelevance: 0.70,
                    evidenceStrength: 0.60,
                    novelty: 0.50
                ),
                evidence: [],
                notes: ["fixture"],
                analyzedAt: context.now
            )
        }
    }
}

private struct DeterministicOutputPlugin: OutputPlugin {
    private let opportunityID = UUID(uuidString: "55555555-5555-5555-5555-555555555555")!

    let metadata = PluginMetadata(
        id: "ein.test.output.deterministic",
        name: "Deterministic Output",
        description: "Generates fixed opportunity fixtures.",
        version: "0.1.0",
        category: .output
    )

    let outputKind: OutputPluginKind = .dashboardCard

    func generateOutput(from analyses: [AnalyzedSignal], context: PluginExecutionContext) async throws -> [OpportunityCandidate] {
        analyses.map { analysis in
            OpportunityCandidate(
                id: opportunityID,
                title: "Fixed opportunity",
                thesis: "Fixed thesis.",
                category: analysis.signal.marketCategory,
                confidenceScore: analysis.score.overall,
                evidence: [],
                relatedSignalIDs: [analysis.signal.id],
                monetizationAngle: "Fixture report.",
                urgency: .medium,
                riskLevel: .low,
                createdAt: context.now
            )
        }
    }
}

private enum FixtureError: LocalizedError {
    case expectedFailure(String)

    var errorDescription: String? {
        switch self {
        case .expectedFailure(let message):
            message
        }
    }
}
