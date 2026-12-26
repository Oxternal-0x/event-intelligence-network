import XCTest
@testable import EventIntelligenceNetwork

final class ScoringAndEvidenceModelTests: XCTestCase {
    func testSignalQualityScoreIsDeterministicAndClamped() {
        let score = SignalQualityScore(
            sourceReliability: 2,
            recency: 0.50,
            marketRelevance: MarketRelevanceScore(value: 0.80),
            evidenceStrength: EvidenceStrengthScore(value: -1),
            novelty: NoveltyScore(value: 0.40)
        )

        XCTAssertEqual(score.sourceReliability, 1)
        XCTAssertEqual(score.evidenceStrength.value, 0)
        XCTAssertEqual(score.overall, 0.585, accuracy: 0.0001)
    }

    func testOpportunityScoreCombinesUrgencyAndRiskDeterministically() {
        let score = OpportunityScore(
            signalQuality: SignalQualityScore(
                sourceReliability: 0.80,
                recency: 0.80,
                marketRelevance: MarketRelevanceScore(value: 0.80),
                evidenceStrength: EvidenceStrengthScore(value: 0.80),
                novelty: NoveltyScore(value: 0.80)
            ),
            urgency: UrgencyScore(value: 0.75),
            risk: RiskScore(value: 0.25)
        )

        XCTAssertEqual(score.overall, 0.785, accuracy: 0.0001)
        XCTAssertEqual(score.urgency.level, .high)
        XCTAssertEqual(score.risk.level, .low)
    }

    func testEvidenceGraphSeedModelsAreStableValueTypes() {
        let entity = EntityNode(
            id: "entity:openai",
            name: "OpenAI",
            kind: .organization,
            aliases: ["OpenAI Global"],
            metadata: ["sector": "ai"]
        )
        let event = EventNode(
            id: "event:ai-regulation-bill",
            title: "AI regulation bill",
            category: .regulation,
            timestamp: Date(timeIntervalSince1970: 1_800_000_000),
            summary: "Pending AI regulation bill."
        )
        let edge = EvidenceEdge(
            id: "edge:entity-event",
            fromNodeID: entity.id,
            toNodeID: event.id,
            kind: .mentionedIn,
            confidence: 0.90
        )

        XCTAssertEqual(entity.id, "entity:openai")
        XCTAssertEqual(edge.fromNodeID, entity.id)
        XCTAssertEqual(edge.toNodeID, event.id)
        XCTAssertEqual(edge.confidence, 0.90)
    }
}
