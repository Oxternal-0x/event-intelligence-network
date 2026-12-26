import Foundation

public struct DashboardOpportunityViewModel: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let title: String
    public let thesis: String
    public let confidence: Double
    public let urgency: OpportunityUrgency
    public let risk: OpportunityRiskLevel
    public let evidenceCount: Int
    public let sourceTitle: String
    public let sourceURL: URL?
    public let commercialCategory: HackerNewsCommercialCategory?
    public let buyerIntent: HackerNewsBuyerIntent?
    public let monetizationAngle: HackerNewsMonetizationAngle?
    public let matchedRelevanceTerms: [String]
    public let matchedPainTerms: [String]
    public let confidenceCapApplied: Bool
    public let qualityNotes: [String]

    public init(
        id: UUID,
        title: String,
        thesis: String,
        confidence: Double,
        urgency: OpportunityUrgency,
        risk: OpportunityRiskLevel,
        evidenceCount: Int,
        sourceTitle: String,
        sourceURL: URL?,
        commercialCategory: HackerNewsCommercialCategory?,
        buyerIntent: HackerNewsBuyerIntent?,
        monetizationAngle: HackerNewsMonetizationAngle?,
        matchedRelevanceTerms: [String],
        matchedPainTerms: [String],
        confidenceCapApplied: Bool,
        qualityNotes: [String]
    ) {
        self.id = id
        self.title = title
        self.thesis = thesis
        self.confidence = min(max(confidence, 0), 1)
        self.urgency = urgency
        self.risk = risk
        self.evidenceCount = evidenceCount
        self.sourceTitle = sourceTitle
        self.sourceURL = sourceURL
        self.commercialCategory = commercialCategory
        self.buyerIntent = buyerIntent
        self.monetizationAngle = monetizationAngle
        self.matchedRelevanceTerms = matchedRelevanceTerms
        self.matchedPainTerms = matchedPainTerms
        self.confidenceCapApplied = confidenceCapApplied
        self.qualityNotes = qualityNotes
    }

    public init(evaluation: HackerNewsOpportunityEvaluation) {
        self.init(
            id: evaluation.id,
            title: evaluation.generatedOpportunityTitle,
            thesis: evaluation.generatedThesis,
            confidence: evaluation.confidence,
            urgency: evaluation.urgency,
            risk: evaluation.risk,
            evidenceCount: evaluation.evidenceCount,
            sourceTitle: evaluation.sourceTitle,
            sourceURL: evaluation.sourceURL,
            commercialCategory: evaluation.scoringExplanation.commercialCategory,
            buyerIntent: evaluation.scoringExplanation.buyerIntent,
            monetizationAngle: evaluation.scoringExplanation.monetizationAngle,
            matchedRelevanceTerms: evaluation.scoringExplanation.matchedCommercialTerms,
            matchedPainTerms: evaluation.scoringExplanation.matchedPainTerms,
            confidenceCapApplied: evaluation.scoringExplanation.confidenceCapApplied,
            qualityNotes: evaluation.qualityNotes
        )
    }

    public init(candidate: OpportunityCandidate) {
        self.init(
            id: candidate.id,
            title: candidate.title,
            thesis: candidate.thesis,
            confidence: candidate.confidenceScore,
            urgency: candidate.urgency,
            risk: candidate.riskLevel,
            evidenceCount: candidate.evidence.count,
            sourceTitle: candidate.evidence.first?.title ?? candidate.evidence.first?.source ?? "Unknown Source",
            sourceURL: candidate.evidence.first?.url,
            commercialCategory: nil,
            buyerIntent: nil,
            monetizationAngle: nil,
            matchedRelevanceTerms: [],
            matchedPainTerms: [],
            confidenceCapApplied: false,
            qualityNotes: []
        )
    }

    public static func demo(now: Date = Date()) -> [DashboardOpportunityViewModel] {
        let mapper = HackerNewsOpportunityMapper(now: now)
        return HackerNewsOpportunityMapper.demoItems(now: now).map { item in
            let candidate = mapper.map(item: item)
            let explanation = mapper.explain(item: item)
            return DashboardOpportunityViewModel(
                id: candidate.id,
                title: candidate.title,
                thesis: candidate.thesis,
                confidence: candidate.confidenceScore,
                urgency: candidate.urgency,
                risk: candidate.riskLevel,
                evidenceCount: candidate.evidence.count,
                sourceTitle: item.displayTitle,
                sourceURL: item.bestSourceURL,
                commercialCategory: explanation.commercialCategory,
                buyerIntent: explanation.buyerIntent,
                monetizationAngle: explanation.monetizationAngle,
                matchedRelevanceTerms: explanation.matchedCommercialTerms,
                matchedPainTerms: explanation.matchedPainTerms,
                confidenceCapApplied: explanation.confidenceCapApplied,
                qualityNotes: explanation.qualityNotes
            )
        }
    }

    public var confidenceLabel: String {
        "\(Int((confidence * 100).rounded()))%"
    }

    public var commercialCategoryLabel: String {
        commercialCategory.map { Self.label(for: $0.rawValue) } ?? "Unknown"
    }

    public var buyerIntentLabel: String {
        buyerIntent.map { Self.label(for: $0.rawValue) } ?? "Unknown"
    }

    public var monetizationAngleLabel: String {
        monetizationAngle.map { Self.label(for: $0.rawValue) } ?? "None"
    }

    public var matchedRelevanceTermsLabel: String {
        matchedRelevanceTerms.isEmpty ? "none" : matchedRelevanceTerms.joined(separator: ", ")
    }

    public var matchedPainTermsLabel: String {
        matchedPainTerms.isEmpty ? "none" : matchedPainTerms.joined(separator: ", ")
    }

    public var confidenceCapLabel: String {
        confidenceCapApplied ? "applied" : "not applied"
    }

    public var shortQualityNotes: [String] {
        Array(qualityNotes.prefix(3))
    }

    private static func label(for rawValue: String) -> String {
        let spaced = rawValue.reduce(into: "") { result, character in
            if character.isUppercase, !result.isEmpty {
                result.append(" ")
            }
            result.append(character)
        }
        return spaced.replacingOccurrences(of: "_", with: " ").capitalized
    }
}
