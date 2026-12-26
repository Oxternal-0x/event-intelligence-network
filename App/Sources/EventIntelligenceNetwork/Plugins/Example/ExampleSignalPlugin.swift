import Foundation

public struct ExampleSignalPlugin: SignalSourcePlugin {
    public let metadata = PluginMetadata(
        id: "ein.example.signal.ai-regulation-volume",
        name: "Example AI Regulation Signal",
        description: "Simulates ingestion and normalization of a prediction-market attention signal.",
        version: "0.1.0",
        category: .signalSource,
        permissions: [],
        defaultEnabled: true,
        author: "Event Intelligence Network"
    )

    public let sourceType: SignalSourceType = .syntheticExample

    private let sourceAdapter: (any ExternalSourceAdapter)?
    private let sourceNormalizer: (any SourceNormalizer)?

    public init(
        sourceAdapter: (any ExternalSourceAdapter)? = nil,
        sourceNormalizer: (any SourceNormalizer)? = nil
    ) {
        self.sourceAdapter = sourceAdapter
        self.sourceNormalizer = sourceNormalizer
    }

    public func fetchRawSignals(context: PluginExecutionContext) async throws -> [RawSignal] {
        if let sourceAdapter {
            return [try await fetchAdapterBackedRawSignal(adapter: sourceAdapter, context: context)]
        }

        return [
            RawSignal(
                sourceType: sourceType,
                sourceName: "Synthetic Prediction Market Feed",
                sourceURL: URL(string: "https://example.local/prediction-markets/ai-regulation"),
                receivedAt: context.now,
                content: "A spike in prediction market volume around a pending AI regulation bill suggests increasing market attention.",
                payloadReference: "local://synthetic/ai-regulation-volume",
                metadata: [
                    "volumeChange": "3.4x",
                    "window": "24h",
                    "market": "AI regulation bill"
                ]
            )
        ]
    }

    public func normalize(
        rawSignal: RawSignal,
        context: PluginExecutionContext
    ) async throws -> NormalizedSignal {
        let market = rawSignal.metadata["market"] ?? "AI regulation market attention spike"
        let yesPrice = rawSignal.metadata["yesPrice"]
        let volume24h = rawSignal.metadata["volume24h"]
        let eventTags = rawSignal.metadata["eventTags"]?
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let evidenceDetail: String
        if let volume24h, let yesPrice {
            evidenceDetail = "Adapter example indicates \(volume24h) in 24h volume and a yes price of \(yesPrice)."
        } else {
            evidenceDetail = "Synthetic example indicates a 3.4x volume increase over 24 hours."
        }

        let evidence = EvidenceItem(
            kind: .marketData,
            title: "Prediction market volume signal",
            detail: evidenceDetail,
            url: rawSignal.sourceURL,
            source: rawSignal.sourceName,
            capturedAt: rawSignal.receivedAt,
            confidence: 0.72
        )

        return NormalizedSignal(
            rawSignalID: rawSignal.id,
            title: market,
            summary: rawSignal.content,
            source: rawSignal.sourceName,
            sourceURL: rawSignal.sourceURL,
            timestamp: rawSignal.receivedAt,
            entities: ["AI regulation", "prediction markets"],
            marketCategory: .regulation,
            sentiment: .mixed,
            confidenceScore: 0.74,
            evidence: [evidence],
            tags: eventTags ?? ["prediction-market", "regulation", "ai-policy"],
            rawPayloadReference: rawSignal.payloadReference
        )
    }

    private func fetchAdapterBackedRawSignal(
        adapter: any ExternalSourceAdapter,
        context: PluginExecutionContext
    ) async throws -> RawSignal {
        let request = SourceRequest(
            id: ExampleSourceAdapter.deterministicRequestID,
            sourceID: adapter.metadata.id,
            resource: "markets/ai-regulation",
            requestedAt: context.now
        )
        let result = try await adapter.fetch(request)

        if let sourceNormalizer {
            let schemaVersion = sourceNormalizer.supportedSchemaVersions.first ?? SourceSchemaVersion(
                sourceID: adapter.metadata.id,
                major: 0,
                minor: 0,
                patch: 0
            )
            let input = NormalizationInput(
                fetchResult: result,
                sourceMetadata: adapter.metadata,
                schemaVersion: schemaVersion,
                traceID: context.runID.uuidString
            )
            let normalizationContext = NormalizationContext(
                traceID: context.runID.uuidString,
                runTimestamp: context.now,
                strictMode: false,
                maximumPayloadSizeBytes: 1_000_000,
                allowedSchemaVersions: sourceNormalizer.supportedSchemaVersions,
                sourceMetadata: adapter.metadata,
                deterministicMode: context.environment == .test
            )
            let output = await sourceNormalizer.normalize(input, context: normalizationContext)

            guard let rawSignal = output.rawSignals.first else {
                let reason = output.errors
                    .map { $0.localizedDescription }
                    .joined(separator: "; ")
                throw SourceError.fetchFailed(
                    sourceID: adapter.metadata.id,
                    message: reason.isEmpty ? "normalizer produced no raw signals" : reason
                )
            }

            return rawSignal
        }

        let market = result.metadata["market"] ?? "Unknown prediction market"
        let volume24h = result.metadata["volume24h"] ?? "unknown"
        let yesPrice = result.metadata["yesPrice"] ?? "unknown"

        return RawSignal(
            sourceType: adapter.metadata.sourceType,
            sourceName: adapter.metadata.displayName,
            sourceURL: adapter.metadata.homepageURL,
            receivedAt: result.fetchedAt,
            content: "Prediction market \(market) shows 24h volume \(volume24h) with yes price \(yesPrice).",
            payloadReference: result.dataReference,
            metadata: result.metadata
        )
    }
}
