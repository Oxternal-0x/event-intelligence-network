import Foundation

public struct SignalScore: Codable, Hashable, Sendable {
    public var sourceReliability: Double
    public var recency: Double
    public var marketRelevance: Double
    public var evidenceStrength: Double
    public var novelty: Double

    public var overall: Double {
        let weightedScore = (sourceReliability * 0.25)
            + (recency * 0.15)
            + (marketRelevance * 0.25)
            + (evidenceStrength * 0.20)
            + (novelty * 0.15)
        return min(max(weightedScore, 0), 1)
    }

    public init(
        sourceReliability: Double,
        recency: Double,
        marketRelevance: Double,
        evidenceStrength: Double,
        novelty: Double
    ) {
        self.sourceReliability = Self.clamped(sourceReliability)
        self.recency = Self.clamped(recency)
        self.marketRelevance = Self.clamped(marketRelevance)
        self.evidenceStrength = Self.clamped(evidenceStrength)
        self.novelty = Self.clamped(novelty)
    }

    public static let zero = SignalScore(
        sourceReliability: 0,
        recency: 0,
        marketRelevance: 0,
        evidenceStrength: 0,
        novelty: 0
    )

    private static func clamped(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}
