import Foundation

public struct HackerNewsSignalPlugin: SignalSourcePlugin {
    public let metadata = PluginMetadata(
        id: "ein.hacker-news.signal.top-stories",
        name: "Hacker News Top Stories",
        description: "Normalizes Hacker News top stories into opportunity signals.",
        version: "0.1.0",
        category: .signalSource,
        permissions: [.network],
        defaultEnabled: false,
        author: "Event Intelligence Network"
    )

    public let sourceType: SignalSourceType = .hackerNews

    private let fixtureItems: [HackerNewsItem]?
    private let sourceAdapter: (any ExternalSourceAdapter)?
    private let sourceNormalizer: any SourceNormalizer

    public init(
        fixtureItems: [HackerNewsItem]? = nil,
        sourceAdapter: (any ExternalSourceAdapter)? = nil,
        sourceNormalizer: any SourceNormalizer = HackerNewsSourceNormalizer()
    ) {
        self.fixtureItems = fixtureItems
        self.sourceAdapter = sourceAdapter
        self.sourceNormalizer = sourceNormalizer
    }

    public func fetchRawSignals(context: PluginExecutionContext) async throws -> [RawSignal] {
        if let fixtureItems {
            return try await normalize(items: fixtureItems, context: context).rawSignals
        }

        guard let sourceAdapter else {
            return []
        }

        let request = SourceRequest(
            id: context.runID,
            sourceID: sourceAdapter.metadata.id,
            resource: HackerNewsSourceAdapter.topStoriesResource,
            requestedAt: context.now
        )
        let fetchResult = try await sourceAdapter.fetch(request)
        let output = await normalize(fetchResult: fetchResult, metadata: sourceAdapter.metadata, context: context)

        guard output.errors.isEmpty else {
            let reason = output.errors.map { $0.localizedDescription }.joined(separator: "; ")
            throw SourceError.fetchFailed(
                sourceID: sourceAdapter.metadata.id,
                message: reason.isEmpty ? "Hacker News normalizer failed." : reason
            )
        }

        return output.rawSignals
    }

    public func normalize(
        rawSignal: RawSignal,
        context: PluginExecutionContext
    ) async throws -> NormalizedSignal {
        let itemID = Int(rawSignal.metadata["hnID"] ?? "") ?? 0
        let score = Int(rawSignal.metadata["score"] ?? "") ?? 0
        let comments = Int(rawSignal.metadata["descendants"] ?? "") ?? 0
        let type = rawSignal.metadata["type"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        let evidence = EvidenceItem(
            id: itemID == 0 ? rawSignal.id : HackerNewsItem.stableUUID(itemID: itemID, salt: 2),
            kind: .source,
            title: rawSignal.content,
            detail: "Hacker News story score \(score), comments \(comments).",
            url: rawSignal.sourceURL,
            source: rawSignal.sourceName,
            capturedAt: rawSignal.receivedAt,
            confidence: rawSignal.metadata["externalURL"]?.isEmpty == false ? 0.86 : 0.68
        )
        let tags = makeTags(type: type, title: rawSignal.content)
        let confidence = min(1, 0.42 + min(Double(score) / 500, 0.28) + min(Double(comments) / 300, 0.18))

        return NormalizedSignal(
            id: itemID == 0 ? UUID() : HackerNewsItem.stableUUID(itemID: itemID, salt: 3),
            rawSignalID: rawSignal.id,
            title: rawSignal.content,
            summary: "Hacker News story with score \(score) and \(comments) comments.",
            source: rawSignal.sourceName,
            sourceURL: rawSignal.sourceURL,
            timestamp: rawSignal.receivedAt,
            entities: entities(from: rawSignal.content),
            marketCategory: marketCategory(for: rawSignal.content),
            sentiment: comments >= 75 ? .mixed : .unknown,
            confidenceScore: confidence,
            evidence: [evidence],
            tags: tags,
            rawPayloadReference: rawSignal.payloadReference
        )
    }

    private func normalize(
        items: [HackerNewsItem],
        context: PluginExecutionContext
    ) async throws -> NormalizationOutput {
        let data = try JSONEncoder().encode(items)
        let payload = String(data: data, encoding: .utf8) ?? "[]"
        let input = NormalizationInput(
            sourceID: HackerNewsSourceAdapter.sourceID,
            rawPayloadString: payload,
            contentType: "application/json",
            sourceSchemaVersion: HackerNewsSourceNormalizer.schemaVersion,
            fetchedAt: context.now,
            sourceMetadata: HackerNewsSourceAdapter.defaultMetadata,
            requestID: context.runID,
            traceID: context.runID.uuidString
        )
        let normalizationContext = makeNormalizationContext(metadata: HackerNewsSourceAdapter.defaultMetadata, context: context)
        return await sourceNormalizer.normalize(input, context: normalizationContext)
    }

    private func normalize(
        fetchResult: SourceFetchResult,
        metadata: SourceMetadata,
        context: PluginExecutionContext
    ) async -> NormalizationOutput {
        let schemaVersion = sourceNormalizer.supportedSchemaVersions.first ?? HackerNewsSourceNormalizer.schemaVersion
        let input = NormalizationInput(
            fetchResult: fetchResult,
            sourceMetadata: metadata,
            schemaVersion: schemaVersion,
            traceID: context.runID.uuidString
        )
        return await sourceNormalizer.normalize(
            input,
            context: makeNormalizationContext(metadata: metadata, context: context)
        )
    }

    private func makeNormalizationContext(
        metadata: SourceMetadata,
        context: PluginExecutionContext
    ) -> NormalizationContext {
        NormalizationContext(
            traceID: context.runID.uuidString,
            runTimestamp: context.now,
            strictMode: false,
            maximumPayloadSizeBytes: 1_000_000,
            allowedSchemaVersions: sourceNormalizer.supportedSchemaVersions,
            sourceMetadata: metadata,
            deterministicMode: context.environment == .test
        )
    }

    private func makeTags(type: String?, title: String) -> [String] {
        var tags = ["hacker-news"]
        if let type, !type.isEmpty {
            tags.append(type)
        }
        tags.append(contentsOf: entities(from: title).map { slugify($0) })
        return Array(NSOrderedSet(array: tags)) as? [String] ?? tags
    }

    private func entities(from title: String) -> [String] {
        let lowercased = title.lowercased()
        let pairs = [
            ("open source", "Open Source"),
            ("api", "API"),
            ("database", "Database"),
            ("ai", "AI"),
            ("startup", "Startup"),
            ("tool", "Tool"),
            ("cost", "Cost"),
            ("launch", "Launch")
        ]
        let matches = pairs.compactMap { needle, label in lowercased.contains(needle) ? label : nil }
        return Array(NSOrderedSet(array: matches)) as? [String] ?? matches
    }

    private func marketCategory(for title: String) -> MarketCategory {
        let lowercased = title.lowercased()
        if lowercased.contains("startup") || lowercased.contains("launch") {
            return .startups
        }
        if lowercased.contains("api") || lowercased.contains("database") || lowercased.contains("tool") || lowercased.contains("open source") || lowercased.contains("ai") {
            return .enterpriseSoftware
        }
        if lowercased.contains("problem") || lowercased.contains("slow") || lowercased.contains("broken") || lowercased.contains("cost") {
            return .productDemand
        }
        return .news
    }

    private func slugify(_ value: String) -> String {
        let lowercased = value.lowercased()
        let scalars = lowercased.unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) ? Character(scalar) : "-"
        }
        let collapsed = String(scalars)
            .split(separator: "-", omittingEmptySubsequences: true)
            .joined(separator: "-")
        return collapsed.isEmpty ? "unknown" : collapsed
    }
}
