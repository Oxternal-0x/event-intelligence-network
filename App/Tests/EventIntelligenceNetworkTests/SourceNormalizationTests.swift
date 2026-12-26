import XCTest
@testable import EventIntelligenceNetwork

final class SourceNormalizationTests: XCTestCase {
    private static let fixedDate = Date(timeIntervalSince1970: 1_800_400_000)
    private static let requestID = UUID(uuidString: "88888888-8888-8888-8888-888888888888")!
    private static let traceID = "trace-normalization-tests"
    private static let sourceID = ExampleSourceAdapter.sourceID
    private static let schemaVersion = SourceSchemaVersion(
        sourceID: sourceID,
        major: 1,
        minor: 0,
        patch: 0,
        rawLabel: "example-prediction-market-v1"
    )

    func testSourceSchemaVersionComparisonIsDeterministic() {
        let v1 = SourceSchemaVersion(sourceID: "source.a", major: 1, minor: 0, patch: 0)
        let v1Patch = SourceSchemaVersion(sourceID: "source.a", major: 1, minor: 0, patch: 1)
        let v1Minor = SourceSchemaVersion(sourceID: "source.a", major: 1, minor: 1, patch: 0)
        let v2 = SourceSchemaVersion(sourceID: "source.a", major: 2, minor: 0, patch: 0)
        let otherSource = SourceSchemaVersion(sourceID: "source.b", major: 0, minor: 1, patch: 0)

        XCTAssertLessThan(v1, v1Patch)
        XCTAssertLessThan(v1Patch, v1Minor)
        XCTAssertLessThan(v1Minor, v2)
        XCTAssertEqual([otherSource, v1Minor, v1, v2, v1Patch].sorted(), [v1, v1Patch, v1Minor, v2, otherSource])
    }

    func testPayloadEnvelopePreservesMetadataWithoutRawPayload() throws {
        let payload = examplePayload()
        let data = Data(payload.utf8)
        let hash = SourcePayloadEnvelope.payloadHash(for: data)
        let envelope = SourcePayloadEnvelope(
            payloadID: Self.requestID,
            sourceID: Self.sourceID,
            contentType: "application/json",
            schemaVersion: Self.schemaVersion,
            fetchedAt: Self.fixedDate,
            payloadHash: hash,
            rawSizeBytes: data.count,
            sourceURL: try XCTUnwrap(URL(string: "https://example.local/prediction-markets")),
            metadata: ["market": "AI regulation bill passes in 2026"]
        )

        XCTAssertEqual(envelope.id, Self.requestID)
        XCTAssertEqual(envelope.payloadHash, hash)
        XCTAssertEqual(envelope.rawSizeBytes, data.count)
        XCTAssertEqual(envelope.metadata["market"], "AI regulation bill passes in 2026")
        XCTAssertFalse(String(describing: envelope).contains(payload))
    }

    func testNormalizationInputAndOutputValueBehavior() throws {
        let fetchResult = makeFetchResult(payload: examplePayload())
        let input = NormalizationInput(
            fetchResult: fetchResult,
            sourceMetadata: makeMetadata(),
            schemaVersion: Self.schemaVersion,
            traceID: Self.traceID
        )
        let rawSignal = RawSignal(
            id: Self.requestID,
            sourceType: .syntheticExample,
            sourceName: "Example Prediction Market Adapter",
            receivedAt: Self.fixedDate,
            content: "raw content",
            payloadReference: fetchResult.dataReference,
            metadata: ["market": "AI regulation bill passes in 2026"]
        )
        let quality = NormalizationQualityReport(
            parseSuccess: true,
            schemaMatchConfidence: 1,
            missingFieldCount: 0,
            malformedFieldCount: 0,
            evidenceCompleteness: 1,
            entityExtractionConfidence: 0.8,
            eventExtractionConfidence: 0.9
        )
        let output = NormalizationOutput(
            sourceID: Self.sourceID,
            requestID: Self.requestID,
            traceID: Self.traceID,
            rawSignals: [rawSignal],
            normalizedSignals: [],
            evidenceItems: [],
            entityExtractions: [],
            eventExtractions: [],
            qualityReport: quality
        )

        XCTAssertEqual(input.sourceID, Self.sourceID)
        XCTAssertEqual(input.requestID, Self.requestID)
        XCTAssertEqual(input.rawPayloadString, examplePayload())
        XCTAssertEqual(input.payloadEnvelope.rawSizeBytes, Data(examplePayload().utf8).count)
        XCTAssertTrue(output.isSuccess)
        XCTAssertEqual(output.rawSignals.first?.id, Self.requestID)
        XCTAssertEqual(output.qualityReport.overallConfidence, quality.overallConfidence)
    }

    func testQualityReportClampsAndComputesOverallConfidence() {
        let report = NormalizationQualityReport(
            parseSuccess: true,
            schemaMatchConfidence: 2,
            missingFieldCount: -1,
            malformedFieldCount: -3,
            evidenceCompleteness: 0.8,
            entityExtractionConfidence: 0.6,
            eventExtractionConfidence: 0.4
        )

        XCTAssertEqual(report.schemaMatchConfidence, 1)
        XCTAssertEqual(report.missingFieldCount, 0)
        XCTAssertEqual(report.malformedFieldCount, 0)
        XCTAssertEqual(report.overallConfidence, 0.7, accuracy: 0.0001)
    }

    func testExampleNormalizerSuccessProducesSignalsEvidenceEntitiesAndEvent() async throws {
        let normalizer = ExampleSourceNormalizer()
        let output = await normalizer.normalize(
            makeInput(payload: examplePayload()),
            context: makeContext(strictMode: false)
        )

        XCTAssertTrue(output.isSuccess)
        XCTAssertEqual(output.rawSignals.count, 1)
        XCTAssertEqual(output.normalizedSignals.count, 1)
        XCTAssertEqual(output.evidenceItems.count, 1)
        XCTAssertGreaterThanOrEqual(output.entityExtractions.count, 2)
        XCTAssertEqual(output.eventExtractions.count, 1)
        XCTAssertEqual(output.rawSignals.first?.metadata["market"], "AI regulation bill passes in 2026")
        XCTAssertEqual(output.normalizedSignals.first?.title, "AI regulation bill passes in 2026")
        XCTAssertEqual(output.eventExtractions.first?.event.title, "AI regulation bill passes in 2026")
        XCTAssertTrue(output.qualityReport.parseSuccess)
        XCTAssertTrue(output.errors.isEmpty)
    }

    func testExampleNormalizerMalformedPayloadReportsStructuredError() async {
        let normalizer = ExampleSourceNormalizer()
        let output = await normalizer.normalize(
            makeInput(payload: "{ malformed json"),
            context: makeContext(strictMode: false)
        )

        XCTAssertFalse(output.isSuccess)
        XCTAssertFalse(output.qualityReport.parseSuccess)
        XCTAssertTrue(output.rawSignals.isEmpty)
        XCTAssertTrue(output.errors.contains { error in
            if case .malformedPayload(let sourceID, _) = error {
                return sourceID == Self.sourceID
            }
            return false
        })
    }

    func testStrictModeRejectsMissingRequiredFields() async {
        let normalizer = ExampleSourceNormalizer()
        let output = await normalizer.normalize(
            makeInput(payload: missingPricePayload()),
            context: makeContext(strictMode: true)
        )

        XCTAssertFalse(output.isSuccess)
        XCTAssertTrue(output.rawSignals.isEmpty)
        XCTAssertEqual(output.qualityReport.missingFieldCount, 1)
        XCTAssertTrue(output.errors.contains { error in
            if case .strictModeViolation(let sourceID, _) = error {
                return sourceID == Self.sourceID
            }
            return false
        })
    }

    func testLenientModeAllowsPartialOutputForMissingOptionalFields() async throws {
        let normalizer = ExampleSourceNormalizer()
        let output = await normalizer.normalize(
            makeInput(payload: missingPricePayload()),
            context: makeContext(strictMode: false)
        )

        XCTAssertTrue(output.isSuccess)
        XCTAssertEqual(output.rawSignals.count, 1)
        XCTAssertEqual(output.normalizedSignals.count, 1)
        XCTAssertEqual(output.qualityReport.missingFieldCount, 1)
        XCTAssertTrue(output.warnings.contains { $0.contains("yesPrice") })
        XCTAssertNil(output.rawSignals.first?.metadata["yesPrice"] ?? nil)
    }

    func testNormalizationRegistryRegistersAndListsNormalizers() async throws {
        let registry = NormalizationRegistry()
        try await registry.register(ExampleSourceNormalizer())

        let entries = await registry.listNormalizers()

        XCTAssertEqual(entries.map(\.sourceID), [Self.sourceID])
        XCTAssertEqual(entries.first?.supportedSchemaVersions, [Self.schemaVersion])
    }

    func testNormalizationRegistryRejectsDuplicateNormalizers() async throws {
        let registry = NormalizationRegistry()
        try await registry.register(ExampleSourceNormalizer())

        do {
            try await registry.register(ExampleSourceNormalizer())
            XCTFail("Expected duplicate normalizer rejection.")
        } catch NormalizationError.duplicateNormalizer(let sourceID) {
            XCTAssertEqual(sourceID, Self.sourceID)
        }
    }

    func testNormalizationRegistryRetrievesNormalizerBySourceID() async throws {
        let registry = NormalizationRegistry()
        try await registry.register(ExampleSourceNormalizer())

        let normalizer = try await registry.normalizer(forSourceID: Self.sourceID)

        XCTAssertEqual(normalizer.sourceID, Self.sourceID)
    }

    func testNormalizationRegistryRunsNormalization() async throws {
        let registry = NormalizationRegistry()
        try await registry.register(ExampleSourceNormalizer())

        let output = await registry.normalize(
            makeInput(payload: examplePayload()),
            context: makeContext(strictMode: false)
        )

        XCTAssertTrue(output.isSuccess)
        XCTAssertEqual(output.normalizedSignals.first?.title, "AI regulation bill passes in 2026")
    }

    func testExampleSignalPluginUsesNormalizerBackedAdapterOutput() async throws {
        let adapter = ExampleSourceAdapter(now: { Self.fixedDate })
        let plugin = ExampleSignalPlugin(
            sourceAdapter: adapter,
            sourceNormalizer: ExampleSourceNormalizer()
        )
        let context = makePluginContext()

        let rawSignals = try await plugin.fetchRawSignals(context: context)
        let rawSignal = try XCTUnwrap(rawSignals.first)
        let normalized = try await plugin.normalize(rawSignal: rawSignal, context: context)

        XCTAssertEqual(rawSignal.metadata["market"], "AI regulation bill passes in 2026")
        XCTAssertEqual(rawSignal.metadata["normalizationSchemaVersion"], "example-prediction-market-v1")
        XCTAssertEqual(normalized.title, "AI regulation bill passes in 2026")
        XCTAssertEqual(
            normalized.rawPayloadReference,
            "adapter://ein.example.adapter.prediction-market/\(ExampleSourceAdapter.deterministicRequestID.uuidString.lowercased())"
        )
    }

    func testFullPipelineCompatibilityWithNormalizerBackedSignalPlugin() async throws {
        let registry = PluginRegistry(configurationStore: nil)
        try await registry.register(
            ExampleSignalPlugin(
                sourceAdapter: ExampleSourceAdapter(now: { Self.fixedDate }),
                sourceNormalizer: ExampleSourceNormalizer()
            )
        )
        try await registry.register(ExampleAnalysisPlugin())
        try await registry.register(ExampleOutputPlugin())

        let result = await IntelligencePipeline(registry: registry).run(context: makePluginContext())

        XCTAssertEqual(result.normalizedSignals.count, 1)
        XCTAssertEqual(result.analyzedSignals.count, 1)
        XCTAssertEqual(result.opportunities.count, 1)
        XCTAssertTrue(result.errors.isEmpty)
    }

    private func makeInput(payload: String) -> NormalizationInput {
        NormalizationInput(
            fetchResult: makeFetchResult(payload: payload),
            sourceMetadata: makeMetadata(),
            schemaVersion: Self.schemaVersion,
            traceID: Self.traceID
        )
    }

    private func makeFetchResult(payload: String) -> SourceFetchResult {
        SourceFetchResult(
            sourceID: Self.sourceID,
            requestID: Self.requestID,
            fetchedAt: Self.fixedDate,
            status: .success,
            rawPayload: payload,
            dataReference: "adapter://ein.example.adapter.prediction-market/\(Self.requestID.uuidString.lowercased())",
            responseHeaders: ["content-type": "application/json"],
            metadata: ["fixture": "normalization"]
        )
    }

    private func makeMetadata() -> SourceMetadata {
        SourceMetadata(
            id: Self.sourceID,
            displayName: "Example Prediction Market Adapter",
            description: "Simulated prediction-market payload.",
            sourceType: .syntheticExample,
            version: "0.1.0",
            homepageURL: URL(string: "https://example.local/prediction-markets"),
            supportedResources: ["markets/ai-regulation"]
        )
    }

    private func makeContext(strictMode: Bool) -> NormalizationContext {
        NormalizationContext(
            traceID: Self.traceID,
            runTimestamp: Self.fixedDate,
            strictMode: strictMode,
            maximumPayloadSizeBytes: 10_000,
            allowedSchemaVersions: [Self.schemaVersion],
            sourceMetadata: makeMetadata(),
            deterministicMode: true
        )
    }

    private func makePluginContext() -> PluginExecutionContext {
        PluginExecutionContext(
            now: Self.fixedDate,
            environment: .test,
            allowedPermissions: Set(PluginPermission.allCases)
        )
    }

    private func examplePayload() -> String {
        """
        {
          "market": "AI regulation bill passes in 2026",
          "volume24h": 1250000,
          "yesPrice": 0.62,
          "noPrice": 0.38,
          "eventTags": ["AI", "Regulation", "Prediction Market"]
        }
        """
    }

    private func missingPricePayload() -> String {
        """
        {
          "market": "AI regulation bill passes in 2026",
          "volume24h": 1250000,
          "noPrice": 0.38,
          "eventTags": ["AI", "Regulation", "Prediction Market"]
        }
        """
    }
}
