import Foundation

public struct HackerNewsSourceNormalizer: SourceNormalizer {
    public static let schemaVersion = SourceSchemaVersion(
        sourceID: HackerNewsSourceAdapter.sourceID,
        major: 1,
        minor: 0,
        patch: 0,
        rawLabel: "hacker-news-firebase-v1"
    )

    public let sourceID = HackerNewsSourceAdapter.sourceID
    public let supportedSchemaVersions: [SourceSchemaVersion] = [schemaVersion]

    public init() {}

    public func normalize(
        _ input: NormalizationInput,
        context: NormalizationContext
    ) async -> NormalizationOutput {
        guard input.sourceID == sourceID else {
            return .failure(
                input: input,
                errors: [.sourceMismatch(expectedSourceID: sourceID, actualSourceID: input.sourceID)]
            )
        }

        guard supportedSchemaVersions.contains(input.sourceSchemaVersion),
              context.allows(schemaVersion: input.sourceSchemaVersion) else {
            return .failure(
                input: input,
                errors: [.unsupportedSchemaVersion(sourceID: input.sourceID, schemaVersion: input.sourceSchemaVersion)]
            )
        }

        guard input.payloadEnvelope.rawSizeBytes <= context.maximumPayloadSizeBytes else {
            return .failure(
                input: input,
                errors: [
                    .payloadTooLarge(
                        sourceID: input.sourceID,
                        byteCount: input.payloadEnvelope.rawSizeBytes,
                        maximumByteCount: context.maximumPayloadSizeBytes
                    )
                ]
            )
        }

        guard let data = input.payloadDataForParsing, !data.isEmpty else {
            return .failure(input: input, errors: [.missingPayload(sourceID: input.sourceID)])
        }

        let items: [HackerNewsItem]
        do {
            items = try Self.decodeItems(from: data)
        } catch {
            return .failure(
                input: input,
                errors: [.malformedPayload(sourceID: input.sourceID, reason: "Expected a Hacker News item or item array.")]
            )
        }

        var rawSignals: [RawSignal] = []
        var normalizedSignals: [NormalizedSignal] = []
        var evidenceItems: [EvidenceItem] = []
        var entityExtractions: [NormalizedEntityExtraction] = []
        var warnings = input.warnings
        var missingFieldCount = 0

        for item in items {
            let fieldWarnings = missingFieldWarnings(for: item)
            warnings.append(contentsOf: fieldWarnings)
            missingFieldCount += fieldWarnings.count

            let rawSignal = makeRawSignal(item: item, input: input, context: context)
            let evidence = makeEvidence(item: item)
            let entities = extractEntities(from: item.displayTitle)
            let extractions = makeEntityExtractions(entities: entities, item: item, evidenceID: evidence.id)
            let normalizedSignal = makeNormalizedSignal(
                item: item,
                rawSignal: rawSignal,
                evidence: evidence,
                entities: extractions,
                input: input
            )

            rawSignals.append(rawSignal)
            normalizedSignals.append(normalizedSignal)
            evidenceItems.append(evidence)
            entityExtractions.append(contentsOf: extractions)
        }

        let quality = qualityReport(
            parseSuccess: true,
            itemCount: items.count,
            missingFieldCount: missingFieldCount,
            evidenceCount: evidenceItems.count,
            entityCount: entityExtractions.count
        )

        return NormalizationOutput(
            sourceID: input.sourceID,
            requestID: input.requestID,
            traceID: input.traceID,
            rawSignals: rawSignals,
            normalizedSignals: normalizedSignals,
            evidenceItems: evidenceItems,
            entityExtractions: entityExtractions,
            qualityReport: quality,
            warnings: warnings
        )
    }

    private static func decodeItems(from data: Data) throws -> [HackerNewsItem] {
        let decoder = JSONDecoder()
        if let items = try? decoder.decode([HackerNewsItem].self, from: data) {
            return items
        }
        return [try decoder.decode(HackerNewsItem.self, from: data)]
    }

    private func makeRawSignal(
        item: HackerNewsItem,
        input: NormalizationInput,
        context: NormalizationContext
    ) -> RawSignal {
        let sourceMetadata = input.sourceMetadata ?? context.sourceMetadata ?? HackerNewsSourceAdapter.defaultMetadata
        let timestamp = item.storyDate ?? input.fetchedAt
        let score = item.score ?? 0
        let comments = item.descendants ?? 0

        return RawSignal(
            id: HackerNewsItem.stableUUID(itemID: item.id, salt: 1),
            sourceType: .hackerNews,
            sourceName: sourceMetadata.displayName,
            sourceURL: item.bestSourceURL,
            receivedAt: timestamp,
            content: item.displayTitle,
            payloadReference: "hn://item/\(item.id)",
            metadata: [
                "hnID": "\(item.id)",
                "title": item.displayTitle,
                "by": item.by ?? "unknown",
                "score": "\(score)",
                "descendants": "\(comments)",
                "time": item.time.map(String.init) ?? "unknown",
                "type": item.type ?? "unknown",
                "externalURL": item.externalURL?.absoluteString ?? "",
                "discussionURL": item.discussionURL.absoluteString,
                "normalizationSchemaVersion": input.sourceSchemaVersion.rawLabel,
                "normalizationTraceID": input.traceID
            ]
        )
    }

    private func makeEvidence(item: HackerNewsItem) -> EvidenceItem {
        let score = item.score ?? 0
        let comments = item.descendants ?? 0
        let detail = "Hacker News story score \(score), comments \(comments), author \(item.by ?? "unknown")."

        return EvidenceItem(
            id: HackerNewsItem.stableUUID(itemID: item.id, salt: 2),
            kind: .source,
            title: item.displayTitle,
            detail: detail,
            url: item.bestSourceURL,
            source: "Hacker News",
            capturedAt: item.storyDate ?? Date(timeIntervalSince1970: 0),
            confidence: item.externalURL == nil ? 0.68 : 0.86
        )
    }

    private func makeNormalizedSignal(
        item: HackerNewsItem,
        rawSignal: RawSignal,
        evidence: EvidenceItem,
        entities: [NormalizedEntityExtraction],
        input: NormalizationInput
    ) -> NormalizedSignal {
        let score = item.score ?? 0
        let comments = item.descendants ?? 0
        let tags = makeTags(item: item, entities: entities.map(\.entity.name))
        let category = marketCategory(for: item.displayTitle)
        let confidence = min(1, 0.42 + min(Double(score) / 500, 0.28) + min(Double(comments) / 300, 0.18) + (item.externalURL == nil ? 0 : 0.12))

        return NormalizedSignal(
            id: HackerNewsItem.stableUUID(itemID: item.id, salt: 3),
            rawSignalID: rawSignal.id,
            title: item.displayTitle,
            summary: "Hacker News story with score \(score) and \(comments) comments.",
            source: "Hacker News",
            sourceURL: item.bestSourceURL,
            timestamp: item.storyDate ?? input.fetchedAt,
            entities: entities.map(\.entity.name),
            marketCategory: category,
            sentiment: comments >= 75 ? .mixed : .unknown,
            confidenceScore: confidence,
            evidence: [evidence],
            tags: tags,
            rawPayloadReference: rawSignal.payloadReference
        )
    }

    private func makeEntityExtractions(
        entities: [String],
        item: HackerNewsItem,
        evidenceID: UUID
    ) -> [NormalizedEntityExtraction] {
        entities.map { entityName in
            let slug = slugify(entityName)
            let kind = entityKind(for: entityName)
            let entity = EntityNode(
                id: "entity:hacker-news:\(slug)",
                name: entityName,
                kind: kind,
                metadata: ["sourceID": sourceID]
            )

            return NormalizedEntityExtraction(
                id: "entity-extraction:hacker-news:\(item.id):\(slug)",
                entity: entity,
                sourceField: "title",
                confidence: kind == .unknown ? 0.55 : 0.82,
                evidenceIDs: [evidenceID],
                metadata: ["normalizer": "HackerNewsSourceNormalizer"]
            )
        }
    }

    private func extractEntities(from title: String) -> [String] {
        let lowercased = title.lowercased()
        let candidates: [(String, String)] = [
            ("open source", "Open Source"),
            ("api", "API"),
            ("database", "Database"),
            ("ai", "AI"),
            ("startup", "Startup"),
            ("tool", "Tool"),
            ("cost", "Cost"),
            ("launch", "Launch")
        ]

        var entities = candidates.compactMap { needle, label in
            lowercased.contains(needle) ? label : nil
        }

        if entities.isEmpty, let firstWord = title.split(separator: " ").first, firstWord.count > 2 {
            entities.append(String(firstWord))
        }

        return Array(NSOrderedSet(array: entities)) as? [String] ?? entities
    }

    private func makeTags(item: HackerNewsItem, entities: [String]) -> [String] {
        var tags = ["hacker-news"]
        if let type = item.type?.trimmingCharacters(in: .whitespacesAndNewlines), !type.isEmpty {
            tags.append(type)
        }
        tags.append(contentsOf: entities.map { slugify($0) })
        return Array(NSOrderedSet(array: tags)) as? [String] ?? tags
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

    private func entityKind(for entity: String) -> EntityKind {
        switch entity.lowercased() {
        case "ai", "api", "database", "open source":
            return .technology
        case "startup", "launch", "tool":
            return .product
        case "cost":
            return .market
        default:
            return .unknown
        }
    }

    private func missingFieldWarnings(for item: HackerNewsItem) -> [String] {
        var warnings: [String] = []
        if item.title?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true {
            warnings.append("Hacker News item \(item.id) is missing title.")
        }
        if item.externalURL == nil {
            warnings.append("Hacker News item \(item.id) is missing URL; using Hacker News discussion URL.")
        }
        return warnings
    }

    private func qualityReport(
        parseSuccess: Bool,
        itemCount: Int,
        missingFieldCount: Int,
        evidenceCount: Int,
        entityCount: Int
    ) -> NormalizationQualityReport {
        let evidenceCompleteness = itemCount == 0 ? 0 : Double(evidenceCount) / Double(itemCount)
        let entityConfidence = entityCount > 0 ? 0.78 : 0.2

        return NormalizationQualityReport(
            parseSuccess: parseSuccess,
            schemaMatchConfidence: parseSuccess ? 1 : 0,
            missingFieldCount: missingFieldCount,
            malformedFieldCount: 0,
            evidenceCompleteness: evidenceCompleteness,
            entityExtractionConfidence: entityConfidence,
            eventExtractionConfidence: 0,
            overallConfidence: parseSuccess ? min(1, 0.62 + (evidenceCompleteness * 0.2) + (entityConfidence * 0.1)) : 0
        )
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
