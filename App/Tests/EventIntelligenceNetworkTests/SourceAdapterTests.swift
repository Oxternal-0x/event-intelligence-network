import XCTest
@testable import EventIntelligenceNetwork

final class SourceAdapterTests: XCTestCase {
    private static let fixedDate = Date(timeIntervalSince1970: 1_800_100_000)
    private static let fixedRequestID = UUID(uuidString: "66666666-6666-6666-6666-666666666666")!

    func testRegistersAndListsAdapters() async throws {
        let registry = SourceAdapterRegistry()
        let adapter = ExampleSourceAdapter()

        try await registry.register(adapter)
        let adapters = await registry.listAdapters()

        XCTAssertEqual(adapters.map(\.id), [adapter.metadata.id])
        XCTAssertEqual(adapters.first?.displayName, "Example Prediction Market Adapter")
    }

    func testRejectsDuplicateSourceID() async throws {
        let registry = SourceAdapterRegistry()
        let adapter = ExampleSourceAdapter()

        try await registry.register(adapter)

        do {
            try await registry.register(ExampleSourceAdapter())
            XCTFail("Expected duplicate adapter error.")
        } catch SourceError.duplicateSourceID(let sourceID) {
            XCTAssertEqual(sourceID, adapter.metadata.id)
        }
    }

    func testRetrievesAdapterBySourceID() async throws {
        let registry = SourceAdapterRegistry()
        let adapter = ExampleSourceAdapter()

        try await registry.register(adapter)
        let retrieved = try await registry.adapter(forSourceID: adapter.metadata.id)

        XCTAssertEqual(retrieved.metadata, adapter.metadata)
    }

    func testChecksHealthStatus() async throws {
        let registry = SourceAdapterRegistry()
        let adapter = ExampleSourceAdapter(now: { Self.fixedDate })

        try await registry.register(adapter)
        let status = try await registry.healthStatus(forSourceID: adapter.metadata.id)

        XCTAssertEqual(status.state, .healthy)
        XCTAssertEqual(status.lastCheckedAt, Self.fixedDate)
    }

    func testSuccessfulSimulatedFetch() async throws {
        let adapter = ExampleSourceAdapter(now: { Self.fixedDate })
        let request = SourceRequest(
            id: Self.fixedRequestID,
            sourceID: adapter.metadata.id,
            resource: "markets/ai-regulation",
            requestedAt: Self.fixedDate
        )

        let result = try await adapter.fetch(request)

        XCTAssertEqual(result.sourceID, adapter.metadata.id)
        XCTAssertEqual(result.requestID, Self.fixedRequestID)
        XCTAssertEqual(result.status, .success)
        XCTAssertTrue(result.rawPayload?.contains("AI regulation bill passes in 2026") ?? false)
        XCTAssertEqual(result.metadata["market"], "AI regulation bill passes in 2026")
        XCTAssertEqual(result.rateLimitState?.remainingRequests, 99)
        XCTAssertTrue(result.errors.isEmpty)
    }

    func testFailedSimulatedFetch() async throws {
        let adapter = ExampleSourceAdapter(mode: .failing, now: { Self.fixedDate })
        let request = SourceRequest(
            id: Self.fixedRequestID,
            sourceID: adapter.metadata.id,
            resource: "markets/ai-regulation",
            requestedAt: Self.fixedDate
        )

        do {
            _ = try await adapter.fetch(request)
            XCTFail("Expected simulated fetch failure.")
        } catch SourceError.fetchFailed(let sourceID, let message) {
            XCTAssertEqual(sourceID, adapter.metadata.id)
            XCTAssertTrue(message.contains("simulated"))
        }
    }

    func testCredentialPolicyModelingDoesNotStoreSecrets() {
        XCTAssertEqual(CredentialPolicy.none.requiredCredentialKind, .none)
        XCTAssertEqual(CredentialPolicy.apiKey(name: "POLYMARKET_API_KEY").requiredCredentialKind, .apiKey)
        XCTAssertEqual(CredentialPolicy.oauth(scopes: ["read:markets"]).requiredCredentialKind, .oauth)
        XCTAssertEqual(CredentialPolicy.walletPrivateKey.requiredCredentialKind, .walletPrivateKey)
        XCTAssertEqual(CredentialPolicy.userSession.requiredCredentialKind, .userSession)
        XCTAssertEqual(CredentialPolicy.unsupported(reason: "manual export only").requiredCredentialKind, .unsupported)
        XCTAssertFalse(CredentialPolicy.apiKey(name: "POLYMARKET_API_KEY").storesSecretMaterial)
    }

    func testRateLimitPolicyModelingIsDeterministic() {
        let policy = RateLimitPolicy(
            maxRequests: 120,
            windowSeconds: 60,
            burstLimit: 10,
            cooldownSeconds: 5
        )

        XCTAssertEqual(policy.maxRequests, 120)
        XCTAssertEqual(policy.windowSeconds, 60)
        XCTAssertEqual(policy.burstLimit, 10)
        XCTAssertEqual(policy.cooldownSeconds, 5)
        XCTAssertEqual(RateLimitPolicy.unlimited.maxRequests, nil)
    }

    func testSourceAdapterRegistryIsolation() async throws {
        let first = SourceAdapterRegistry()
        let second = SourceAdapterRegistry()
        let adapter = ExampleSourceAdapter()

        try await first.register(adapter)

        let firstAdapters = await first.listAdapters()
        let secondAdapters = await second.listAdapters()
        XCTAssertEqual(firstAdapters.count, 1)
        XCTAssertTrue(secondAdapters.isEmpty)

        do {
            _ = try await second.adapter(forSourceID: adapter.metadata.id)
            XCTFail("Expected source not found error.")
        } catch SourceError.sourceNotFound(let sourceID) {
            XCTAssertEqual(sourceID, adapter.metadata.id)
        }
    }

    func testExampleSignalPluginUsesAdapterOutput() async throws {
        let adapter = ExampleSourceAdapter(now: { Self.fixedDate })
        let plugin = ExampleSignalPlugin(sourceAdapter: adapter)
        let context = PluginExecutionContext(
            now: Self.fixedDate,
            environment: .test,
            allowedPermissions: Set(PluginPermission.allCases)
        )

        let rawSignals = try await plugin.fetchRawSignals(context: context)
        let rawSignal = try XCTUnwrap(rawSignals.first)
        let normalized = try await plugin.normalize(rawSignal: rawSignal, context: context)

        XCTAssertEqual(rawSignal.metadata["market"], "AI regulation bill passes in 2026")
        XCTAssertEqual(rawSignal.metadata["yesPrice"], "0.62")
        XCTAssertEqual(normalized.title, "AI regulation bill passes in 2026")
        XCTAssertTrue(normalized.tags.contains("Prediction Market"))
        XCTAssertEqual(normalized.rawPayloadReference, "adapter://ein.example.adapter.prediction-market/66666666-6666-6666-6666-666666666666")
    }

    func testFullPipelineStillPassesWithAdapterBackedSignalPlugin() async throws {
        let registry = PluginRegistry(configurationStore: nil)
        try await registry.register(ExampleSignalPlugin(sourceAdapter: ExampleSourceAdapter(now: { Self.fixedDate })))
        try await registry.register(ExampleAnalysisPlugin())
        try await registry.register(ExampleOutputPlugin())

        let result = await IntelligencePipeline(registry: registry).run(
            context: PluginExecutionContext(
                now: Self.fixedDate,
                environment: .test,
                allowedPermissions: Set(PluginPermission.allCases)
            )
        )

        XCTAssertEqual(result.normalizedSignals.count, 1)
        XCTAssertEqual(result.analyzedSignals.count, 1)
        XCTAssertEqual(result.opportunities.count, 1)
        XCTAssertTrue(result.errors.isEmpty)
    }
}
