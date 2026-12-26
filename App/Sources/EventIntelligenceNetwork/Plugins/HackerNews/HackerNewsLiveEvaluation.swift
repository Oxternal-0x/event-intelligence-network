import Foundation

public struct HackerNewsOpportunityEvaluation: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var sourceTitle: String
    public var sourceURL: URL
    public var hnScore: Int
    public var commentCount: Int
    public var generatedOpportunityTitle: String
    public var generatedThesis: String
    public var confidence: Double
    public var urgency: OpportunityUrgency
    public var risk: OpportunityRiskLevel
    public var evidenceCount: Int
    public var qualityNotes: [String]
    public var scoringExplanation: HackerNewsOpportunityScoringExplanation

    public init(
        id: UUID = UUID(),
        sourceTitle: String,
        sourceURL: URL,
        hnScore: Int,
        commentCount: Int,
        generatedOpportunityTitle: String,
        generatedThesis: String,
        confidence: Double,
        urgency: OpportunityUrgency,
        risk: OpportunityRiskLevel,
        evidenceCount: Int,
        qualityNotes: [String],
        scoringExplanation: HackerNewsOpportunityScoringExplanation
    ) {
        self.id = id
        self.sourceTitle = sourceTitle
        self.sourceURL = sourceURL
        self.hnScore = hnScore
        self.commentCount = commentCount
        self.generatedOpportunityTitle = generatedOpportunityTitle
        self.generatedThesis = generatedThesis
        self.confidence = min(max(confidence, 0), 1)
        self.urgency = urgency
        self.risk = risk
        self.evidenceCount = evidenceCount
        self.qualityNotes = qualityNotes
        self.scoringExplanation = scoringExplanation
    }

    public var readableSummary: String {
        let commercialTerms = scoringExplanation.matchedCommercialTerms.isEmpty
            ? "none"
            : scoringExplanation.matchedCommercialTerms.joined(separator: ", ")
        let painTerms = scoringExplanation.matchedPainTerms.isEmpty
            ? "none"
            : scoringExplanation.matchedPainTerms.joined(separator: ", ")
        return """
        Source: \(sourceTitle)
        URL: \(sourceURL.absoluteString)
        HN: score \(hnScore), comments \(commentCount)
        Opportunity: \(generatedOpportunityTitle)
        Commercial category: \(scoringExplanation.commercialCategory.rawValue)
        Buyer intent: \(scoringExplanation.buyerIntent.rawValue)
        Monetization angle: \(scoringExplanation.monetizationAngle.rawValue)
        Attention score: \(Self.percent(scoringExplanation.attentionScore))
        Commercial relevance score: \(Self.percent(scoringExplanation.commercialRelevanceScore))
        Pain/demand score: \(Self.percent(scoringExplanation.painDemandScore))
        Buyer intent score: \(Self.percent(scoringExplanation.buyerIntentScore))
        Monetization angle score: \(Self.percent(scoringExplanation.monetizationAngleScore))
        Evidence quality score: \(Self.percent(scoringExplanation.evidenceQualityScore))
        Novelty score: \(Self.percent(scoringExplanation.noveltyScore))
        Urgency score: \(Self.percent(scoringExplanation.urgencyScore)) | Urgency: \(urgency.rawValue)
        Risk score: \(Self.percent(scoringExplanation.riskScore)) | Risk: \(risk.rawValue)
        Final confidence: \(Self.percent(scoringExplanation.finalConfidenceScore))
        Confidence cap applied: \(scoringExplanation.confidenceCapApplied ? "yes" : "no")
        Evidence: \(evidenceCount)
        Matched commercial terms: \(commercialTerms)
        Matched pain terms: \(painTerms)
        Thesis: \(generatedThesis)
        Notes: \(qualityNotes.joined(separator: " "))
        """
    }

    private static func percent(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }
}

public struct HackerNewsLiveEvaluationRunner: Sendable {
    private let adapter: any ExternalSourceAdapter
    private let normalizer: any SourceNormalizer
    private let now: @Sendable () -> Date

    public init(
        adapter: any ExternalSourceAdapter = HackerNewsSourceAdapter(),
        normalizer: any SourceNormalizer = HackerNewsSourceNormalizer(),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.adapter = adapter
        self.normalizer = normalizer
        self.now = now
    }

    public func run(maxStories: Int = HackerNewsSourceAdapter.maximumStoryCount) async throws -> [HackerNewsOpportunityEvaluation] {
        let cappedMaxStories = min(max(maxStories, 0), HackerNewsSourceAdapter.maximumStoryCount)
        let request = SourceRequest(
            sourceID: adapter.metadata.id,
            resource: HackerNewsSourceAdapter.topStoriesResource,
            requestedAt: now()
        )
        let fetchResult = try await adapter.fetch(request)
        guard let payload = fetchResult.rawPayload, let data = payload.data(using: .utf8) else {
            throw SourceError.fetchFailed(sourceID: adapter.metadata.id, message: "Live Hacker News evaluation returned no payload.")
        }

        let items = try JSONDecoder().decode([HackerNewsItem].self, from: data)
        return await Self.evaluate(
            items: Array(items.prefix(cappedMaxStories)),
            now: now(),
            sourceMetadata: adapter.metadata,
            normalizer: normalizer
        )
    }

    public func readableSummary(maxStories: Int = HackerNewsSourceAdapter.maximumStoryCount) async throws -> String {
        let evaluations = try await run(maxStories: maxStories)
        return Self.render(evaluations)
    }

    public static func evaluate(
        items: [HackerNewsItem],
        now: Date = Date(),
        sourceMetadata: SourceMetadata = HackerNewsSourceAdapter.defaultMetadata,
        normalizer: any SourceNormalizer = HackerNewsSourceNormalizer()
    ) async -> [HackerNewsOpportunityEvaluation] {
        let mapper = HackerNewsOpportunityMapper(now: now)
        let output = await normalize(
            items: items,
            now: now,
            sourceMetadata: sourceMetadata,
            normalizer: normalizer
        )

        return items
            .map { item in
                let signal = output.normalizedSignals.first { $0.rawPayloadReference == "hn://item/\(item.id)" }
                let candidate = mapper.map(item: item, normalizedSignal: signal)
                let explanation = mapper.explain(item: item)
                let itemWarnings = output.warnings.filter { $0.contains("\(item.id)") }
                let notes = explanation.qualityNotes
                    + itemWarnings
                    + ["Normalization confidence: \(percent(output.qualityReport.overallConfidence))."]

                return HackerNewsOpportunityEvaluation(
                    id: candidate.id,
                    sourceTitle: item.displayTitle,
                    sourceURL: item.bestSourceURL,
                    hnScore: item.score ?? 0,
                    commentCount: item.descendants ?? 0,
                    generatedOpportunityTitle: candidate.title,
                    generatedThesis: candidate.thesis,
                    confidence: candidate.confidenceScore,
                    urgency: candidate.urgency,
                    risk: candidate.riskLevel,
                    evidenceCount: candidate.evidence.count,
                    qualityNotes: notes,
                    scoringExplanation: explanation
                )
            }
            .sorted { lhs, rhs in
                if lhs.confidence == rhs.confidence {
                    return lhs.sourceTitle < rhs.sourceTitle
                }
                return lhs.confidence > rhs.confidence
            }
    }

    public static func render(_ evaluations: [HackerNewsOpportunityEvaluation]) -> String {
        guard !evaluations.isEmpty else {
            return "No Hacker News opportunity candidates generated."
        }

        return evaluations.enumerated().map { index, evaluation in
            """
            #\(index + 1)
            \(evaluation.readableSummary)
            """
        }
        .joined(separator: "\n---\n")
    }

    private static func normalize(
        items: [HackerNewsItem],
        now: Date,
        sourceMetadata: SourceMetadata,
        normalizer: any SourceNormalizer
    ) async -> NormalizationOutput {
        let payloadData = (try? JSONEncoder().encode(items)) ?? Data("[]".utf8)
        let payload = String(data: payloadData, encoding: .utf8) ?? "[]"
        let schemaVersion = normalizer.supportedSchemaVersions.first ?? HackerNewsSourceNormalizer.schemaVersion
        let input = NormalizationInput(
            sourceID: sourceMetadata.id,
            rawPayloadString: payload,
            contentType: "application/json",
            sourceSchemaVersion: schemaVersion,
            fetchedAt: now,
            sourceMetadata: sourceMetadata,
            requestID: UUID(uuidString: "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb") ?? UUID(),
            traceID: "hn-live-evaluation"
        )
        let context = NormalizationContext(
            traceID: "hn-live-evaluation",
            runTimestamp: now,
            allowedSchemaVersions: normalizer.supportedSchemaVersions,
            sourceMetadata: sourceMetadata,
            deterministicMode: true
        )
        return await normalizer.normalize(input, context: context)
    }

    private static func percent(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }
}
