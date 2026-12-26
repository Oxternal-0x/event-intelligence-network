import Foundation

public struct EvidenceStrengthScore: Codable, Hashable, Sendable {
    public let value: Double

    public init(value: Double) {
        self.value = ScoreClamp.clamp(value)
    }

    public static func score(evidence: [EvidenceItem]) -> EvidenceStrengthScore {
        guard !evidence.isEmpty else {
            return EvidenceStrengthScore(value: 0)
        }

        let averageConfidence = evidence.map(\.confidence).reduce(0, +) / Double(evidence.count)
        let countBoost = min(Double(evidence.count) * 0.15, 0.30)
        return EvidenceStrengthScore(value: averageConfidence + countBoost)
    }
}

public struct MarketRelevanceScore: Codable, Hashable, Sendable {
    public let value: Double

    public init(value: Double) {
        self.value = ScoreClamp.clamp(value)
    }

    public static func score(
        signal: NormalizedSignal,
        focusCategories: Set<MarketCategory>
    ) -> MarketRelevanceScore {
        guard !focusCategories.isEmpty else {
            return MarketRelevanceScore(value: signal.marketCategory == .unknown ? 0.40 : 0.65)
        }

        return MarketRelevanceScore(value: focusCategories.contains(signal.marketCategory) ? 0.85 : 0.45)
    }
}

public struct NoveltyScore: Codable, Hashable, Sendable {
    public let value: Double

    public init(value: Double) {
        self.value = ScoreClamp.clamp(value)
    }

    public static func score(signalTags: [String], knownTags: Set<String>) -> NoveltyScore {
        guard !signalTags.isEmpty else {
            return NoveltyScore(value: 0.40)
        }

        let normalizedKnownTags = Set(knownTags.map { $0.lowercased() })
        let unseenCount = signalTags.filter { !normalizedKnownTags.contains($0.lowercased()) }.count
        return NoveltyScore(value: Double(unseenCount) / Double(signalTags.count))
    }
}

public struct UrgencyScore: Codable, Hashable, Sendable {
    public let value: Double

    public var level: OpportunityUrgency {
        switch value {
        case 0.75...1:
            .high
        case 0.45..<0.75:
            .medium
        default:
            .low
        }
    }

    public init(value: Double) {
        self.value = ScoreClamp.clamp(value)
    }

    public static func score(timestamp: Date, now: Date) -> UrgencyScore {
        let age = max(now.timeIntervalSince(timestamp), 0)
        let day: TimeInterval = 60 * 60 * 24

        switch age {
        case 0..<day:
            return UrgencyScore(value: 0.90)
        case day..<(day * 7):
            return UrgencyScore(value: 0.65)
        case (day * 7)..<(day * 30):
            return UrgencyScore(value: 0.35)
        default:
            return UrgencyScore(value: 0.15)
        }
    }
}

public struct RiskScore: Codable, Hashable, Sendable {
    public let value: Double

    public var level: OpportunityRiskLevel {
        switch value {
        case 0..<0.34:
            .low
        case 0.34..<0.67:
            .medium
        default:
            .high
        }
    }

    public init(value: Double) {
        self.value = ScoreClamp.clamp(value)
    }

    public static func score(confidence: Double, evidenceStrength: EvidenceStrengthScore) -> RiskScore {
        let risk = 1 - ((ScoreClamp.clamp(confidence) * 0.60) + (evidenceStrength.value * 0.40))
        return RiskScore(value: risk)
    }
}

public struct SignalQualityScore: Codable, Hashable, Sendable {
    public let sourceReliability: Double
    public let recency: Double
    public let marketRelevance: MarketRelevanceScore
    public let evidenceStrength: EvidenceStrengthScore
    public let novelty: NoveltyScore

    public var overall: Double {
        let weightedScore = (sourceReliability * 0.25)
            + (recency * 0.15)
            + (marketRelevance.value * 0.25)
            + (evidenceStrength.value * 0.20)
            + (novelty.value * 0.15)
        return ScoreClamp.clamp(weightedScore)
    }

    public init(
        sourceReliability: Double,
        recency: Double,
        marketRelevance: MarketRelevanceScore,
        evidenceStrength: EvidenceStrengthScore,
        novelty: NoveltyScore
    ) {
        self.sourceReliability = ScoreClamp.clamp(sourceReliability)
        self.recency = ScoreClamp.clamp(recency)
        self.marketRelevance = marketRelevance
        self.evidenceStrength = evidenceStrength
        self.novelty = novelty
    }

    public var legacySignalScore: SignalScore {
        SignalScore(
            sourceReliability: sourceReliability,
            recency: recency,
            marketRelevance: marketRelevance.value,
            evidenceStrength: evidenceStrength.value,
            novelty: novelty.value
        )
    }
}

public struct OpportunityScore: Codable, Hashable, Sendable {
    public let signalQuality: SignalQualityScore
    public let urgency: UrgencyScore
    public let risk: RiskScore

    public var overall: Double {
        ScoreClamp.clamp(
            (signalQuality.overall * 0.70)
                + (urgency.value * 0.20)
                + ((1 - risk.value) * 0.10)
        )
    }

    public init(
        signalQuality: SignalQualityScore,
        urgency: UrgencyScore,
        risk: RiskScore
    ) {
        self.signalQuality = signalQuality
        self.urgency = urgency
        self.risk = risk
    }
}

private enum ScoreClamp {
    static func clamp(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}
