import XCTest
@testable import EventIntelligenceNetwork

final class HackerNewsLiveEvaluationTests: XCTestCase {
    private static let fixedDate = Date(timeIntervalSince1970: 1_800_500_000)

    func testHighHNScoreWithoutCommercialOrPainTermsGetsConfidenceCapped() throws {
        let item = HackerNewsItem(
            id: 901,
            title: "Decoding the obfuscated bash script on a t-shirt",
            url: "https://example.com/bash-shirt",
            by: "curious",
            score: 1_200,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 600,
            descendants: 240,
            type: "story"
        )

        let mapper = HackerNewsOpportunityMapper(now: Self.fixedDate)
        let explanation = mapper.explain(item: item)
        let candidate = mapper.map(item: item)

        XCTAssertGreaterThan(explanation.attentionScore, 0.85)
        XCTAssertLessThan(explanation.commercialRelevanceScore, 0.25)
        XCTAssertLessThan(explanation.painDemandScore, 0.25)
        XCTAssertTrue(explanation.confidenceCapApplied)
        XCTAssertLessThanOrEqual(explanation.finalConfidenceScore, 0.45)
        XCTAssertLessThanOrEqual(candidate.confidenceScore, 0.45)
    }

    func testHighHNScoreWithStrongCommercialTermsCanScoreHigher() throws {
        let item = HackerNewsItem(
            id: 902,
            title: "Open source developer tool for cloud database migration automation",
            url: "https://example.com/cloud-db-migration-tool",
            by: "builder",
            score: 420,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 900,
            descendants: 128,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertGreaterThan(explanation.commercialRelevanceScore, 0.55)
        XCTAssertGreaterThan(explanation.finalConfidenceScore, 0.60)
        XCTAssertFalse(explanation.confidenceCapApplied)
    }

    func testHighCommentCountWithoutRelevanceDoesNotCreateHighConfidenceAlone() throws {
        let item = HackerNewsItem(
            id: 903,
            title: "A strange artifact found in an old office",
            url: "https://example.com/artifact",
            by: "reader",
            score: 180,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 1_200,
            descendants: 480,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertGreaterThan(explanation.attentionScore, 0.55)
        XCTAssertEqual(explanation.commercialRelevanceScore, 0)
        XCTAssertEqual(explanation.painDemandScore, 0)
        XCTAssertTrue(explanation.confidenceCapApplied)
        XCTAssertLessThanOrEqual(explanation.finalConfidenceScore, 0.45)
    }

    func testShowHNDoesNotTriggerHowQuestionTerm() throws {
        let item = HackerNewsItem(
            id: 904,
            title: "Show HN: Microsoft releases visualization language for AI agents",
            url: "https://example.com/show-hn-ai",
            by: "builder",
            score: 80,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 600,
            descendants: 14,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertFalse(explanation.matchedCommercialTerms.contains("how"))
        XCTAssertTrue(explanation.matchedCommercialTerms.contains("ai agent"))
    }

    func testPainTermsRaisePainDemandScore() throws {
        let item = HackerNewsItem(
            id: 905,
            title: "Problem: cloud database migration is slow, expensive, and broken",
            url: "https://example.com/migration-pain",
            by: "operator",
            score: 95,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 1_200,
            descendants: 64,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertTrue(explanation.matchedPainTerms.contains("problem"))
        XCTAssertTrue(explanation.matchedPainTerms.contains("slow"))
        XCTAssertTrue(explanation.matchedPainTerms.contains("expensive"))
        XCTAssertTrue(explanation.matchedPainTerms.contains("broken"))
        XCTAssertGreaterThan(explanation.painDemandScore, 0.55)
    }

    func testCommercialTermsRaiseCommercialRelevanceScore() throws {
        let item = HackerNewsItem(
            id: 906,
            title: "API SDK for enterprise observability data pipelines",
            url: "https://example.com/observability-pipeline",
            by: "vendor",
            score: 88,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 2_400,
            descendants: 12,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertTrue(explanation.matchedCommercialTerms.contains("api"))
        XCTAssertTrue(explanation.matchedCommercialTerms.contains("sdk"))
        XCTAssertTrue(explanation.matchedCommercialTerms.contains("enterprise"))
        XCTAssertTrue(explanation.matchedCommercialTerms.contains("observability"))
        XCTAssertTrue(explanation.matchedCommercialTerms.contains("data pipeline"))
        XCTAssertGreaterThan(explanation.commercialRelevanceScore, 0.60)
    }

    func testStalePostsReduceUrgencyButDoNotEraseRelevance() throws {
        let item = HackerNewsItem(
            id: 907,
            title: "Broken database migration workflow for enterprise cloud teams",
            url: "https://example.com/stale-migration",
            by: "archive",
            score: 480,
            time: Int(Self.fixedDate.timeIntervalSince1970) - (60 * 60 * 24 * 12),
            descendants: 220,
            type: "story"
        )
        let mapper = HackerNewsOpportunityMapper(now: Self.fixedDate)

        let explanation = mapper.explain(item: item)
        let candidate = mapper.map(item: item)

        XCTAssertTrue(explanation.stalePostReducedUrgency)
        XCTAssertEqual(candidate.urgency, .low)
        XCTAssertGreaterThan(explanation.commercialRelevanceScore, 0.45)
        XCTAssertGreaterThan(explanation.painDemandScore, 0.25)
    }

    func testGeneratedThesisIncludesMonetizationReportOrServiceAngle() throws {
        let item = HackerNewsItem(
            id: 908,
            title: "Developers want an alternative to expensive API billing tools",
            url: "https://example.com/api-billing-alternative",
            by: "founder",
            score: 210,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 800,
            descendants: 81,
            type: "story"
        )

        let candidate = HackerNewsOpportunityMapper(now: Self.fixedDate).map(item: item)
        let thesis = candidate.thesis.lowercased()

        XCTAssertTrue(thesis.contains("signal:"))
        XCTAssertTrue(thesis.contains("commercial"))
        XCTAssertTrue(thesis.contains("angle:"))
        XCTAssertTrue(thesis.contains("evidence:"))
        XCTAssertTrue(thesis.contains("product") || thesis.contains("report") || thesis.contains("service"))
    }

    func testMatchedTermExtractionUsesWordAndPhraseBoundaries() throws {
        let item = HackerNewsItem(
            id: 909,
            title: "Showcase of APIs, SDKs, and data pipelines for cloud teams",
            url: "https://example.com/boundaries",
            by: "builder",
            score: 51,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 900,
            descendants: 9,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertFalse(explanation.matchedCommercialTerms.contains("how"))
        XCTAssertTrue(explanation.matchedCommercialTerms.contains("api"))
        XCTAssertTrue(explanation.matchedCommercialTerms.contains("sdk"))
        XCTAssertTrue(explanation.matchedCommercialTerms.contains("data pipeline"))
        XCTAssertTrue(explanation.matchedCommercialTerms.contains("cloud"))
    }

    func testLiveEvaluationSummaryIncludesComponentScores() async throws {
        let items = [
            HackerNewsItem(
                id: 910,
                title: "Why monitoring APIs are slow and expensive for startups",
                url: "https://example.com/monitoring-api-cost",
                by: "operator",
                score: 260,
                time: Int(Self.fixedDate.timeIntervalSince1970) - 900,
                descendants: 88,
                type: "story"
            )
        ]

        let evaluations = await HackerNewsLiveEvaluationRunner.evaluate(items: items, now: Self.fixedDate)
        let rendered = HackerNewsLiveEvaluationRunner.render(evaluations)

        XCTAssertTrue(rendered.contains("Attention score"))
        XCTAssertTrue(rendered.contains("Commercial relevance score"))
        XCTAssertTrue(rendered.contains("Pain/demand score"))
        XCTAssertTrue(rendered.contains("Commercial category"))
        XCTAssertTrue(rendered.contains("Buyer intent"))
        XCTAssertTrue(rendered.contains("Monetization angle"))
        XCTAssertTrue(rendered.contains("Buyer intent score"))
        XCTAssertTrue(rendered.contains("Monetization angle score"))
        XCTAssertTrue(rendered.contains("Evidence quality score"))
        XCTAssertTrue(rendered.contains("Novelty score"))
        XCTAssertTrue(rendered.contains("Final confidence"))
        XCTAssertTrue(rendered.contains("Confidence cap applied"))
        XCTAssertTrue(rendered.contains("Matched commercial terms"))
        XCTAssertTrue(rendered.contains("Matched pain terms"))
    }

    func testDeveloperToolingClassification() throws {
        let item = HackerNewsItem(
            id: 911,
            title: "API SDK CLI framework for GitHub developer tools",
            url: "https://github.com/example/devtool",
            by: "builder",
            score: 160,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 900,
            descendants: 24,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertEqual(explanation.commercialCategory, .developerTooling)
        XCTAssertEqual(explanation.buyerIntent, .strong)
    }

    func testAIModelInfrastructureClassification() throws {
        let item = HackerNewsItem(
            id: 912,
            title: "LLM inference model training for AI agents",
            url: "https://example.com/llm-inference",
            by: "builder",
            score: 180,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 1_000,
            descendants: 32,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertEqual(explanation.commercialCategory, .aiModelInfrastructure)
        XCTAssertEqual(explanation.monetizationAngle, .paidReport)
    }

    func testAIModelBrandTermsClassifyAsInfrastructure() throws {
        let item = HackerNewsItem(
            id: 923,
            title: "GPT and Opus benchmark for coding agents",
            url: "https://example.com/gpt-opus-agents",
            by: "builder",
            score: 150,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 900,
            descendants: 34,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertEqual(explanation.commercialCategory, .aiModelInfrastructure)
        XCTAssertEqual(explanation.buyerIntent, .moderate)
        XCTAssertEqual(explanation.monetizationAngle, .paidReport)
    }


    func testOpenSourceCommercializationClassificationAndHostedAlternative() throws {
        let item = HackerNewsItem(
            id: 913,
            title: "Open source GitHub repo license for a workflow tool",
            url: "https://github.com/example/workflow-tool",
            by: "maintainer",
            score: 210,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 1_100,
            descendants: 40,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertEqual(explanation.commercialCategory, .openSourceCommercialization)
        XCTAssertEqual(explanation.monetizationAngle, .hostedAlternative)
    }

    func testSecurityComplianceClassificationAndComplianceBrief() throws {
        let item = HackerNewsItem(
            id: 914,
            title: "SOC2 compliance auth vulnerability monitoring for startups",
            url: "https://example.com/security-compliance",
            by: "operator",
            score: 140,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 1_200,
            descendants: 45,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertEqual(explanation.commercialCategory, .securityCompliance)
        XCTAssertEqual(explanation.monetizationAngle, .complianceBrief)
    }

    func testDatabaseDataInfrastructureClassificationAndMigrationTool() throws {
        let item = HackerNewsItem(
            id: 915,
            title: "Postgres vector database ETL pipeline migration",
            url: "https://example.com/postgres-vector-etl",
            by: "operator",
            score: 155,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 1_300,
            descendants: 51,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertEqual(explanation.commercialCategory, .dataInfrastructure)
        XCTAssertEqual(explanation.monetizationAngle, .migrationTool)
    }

    func testBuyerIntentStrongClassification() throws {
        let item = HackerNewsItem(
            id: 916,
            title: "Alternative to expensive cloud database migration with API integration",
            url: "https://example.com/cloud-db-migration",
            by: "founder",
            score: 230,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 1_000,
            descendants: 86,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertEqual(explanation.buyerIntent, .strong)
        XCTAssertGreaterThan(explanation.buyerIntentScore, 0.80)
    }

    func testBuyerIntentModerateForShowHNLaunchToolPosts() throws {
        let item = HackerNewsItem(
            id: 917,
            title: "Show HN: Launching an open source workflow automation tool",
            url: "https://example.com/workflow-automation",
            by: "builder",
            score: 120,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 1_000,
            descendants: 18,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertEqual(explanation.buyerIntent, .moderate)
        XCTAssertGreaterThan(explanation.buyerIntentScore, 0.50)
    }

    func testBuyerIntentNoneForCuriosityHistoryNoveltyPosts() throws {
        let item = HackerNewsItem(
            id: 918,
            title: "History of an obfuscated script on a t-shirt",
            url: "https://example.com/t-shirt-script",
            by: "reader",
            score: 640,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 700,
            descendants: 170,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertEqual(explanation.buyerIntent, .none)
        XCTAssertEqual(explanation.monetizationAngle, .none)
    }

    func testMonetizationAngleIntegrationGuideOrAPIWrapper() throws {
        let item = HackerNewsItem(
            id: 919,
            title: "API SDK integration for billing webhooks",
            url: "https://example.com/api-webhooks",
            by: "builder",
            score: 112,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 1_000,
            descendants: 20,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertTrue([HackerNewsMonetizationAngle.integrationGuide, .apiWrapper].contains(explanation.monetizationAngle))
    }

    func testConfidenceCappedAtThirtyFiveWhenBuyerIntentAndMonetizationAreAbsent() throws {
        let item = HackerNewsItem(
            id: 920,
            title: "A strange historical artifact found in a desk drawer",
            url: "https://example.com/artifact",
            by: "reader",
            score: 1_100,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 600,
            descendants: 400,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertEqual(explanation.buyerIntent, .none)
        XCTAssertEqual(explanation.monetizationAngle, .none)
        XCTAssertTrue(explanation.confidenceCapApplied)
        XCTAssertLessThanOrEqual(explanation.finalConfidenceScore, 0.35)
    }

    func testConfidenceAllowedAboveSixtyWhenMonetizationAndEvidenceAreStrong() throws {
        let item = HackerNewsItem(
            id: 921,
            title: "Alternative to expensive API billing integration for cloud database migration",
            url: "https://example.com/api-billing-migration",
            by: "operator",
            score: 340,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 600,
            descendants: 130,
            type: "story"
        )

        let explanation = HackerNewsOpportunityMapper(now: Self.fixedDate).explain(item: item)

        XCTAssertNotEqual(explanation.monetizationAngle, .none)
        XCTAssertGreaterThan(explanation.evidenceQualityScore, 0.80)
        XCTAssertGreaterThan(explanation.finalConfidenceScore, 0.60)
    }

    func testThesisIncludesCategoryBuyerIntentAndMonetizationAngle() throws {
        let item = HackerNewsItem(
            id: 922,
            title: "Developers want an alternative to expensive API billing tools",
            url: "https://example.com/api-billing-alternative",
            by: "founder",
            score: 210,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 800,
            descendants: 81,
            type: "story"
        )

        let thesis = HackerNewsOpportunityMapper(now: Self.fixedDate).map(item: item).thesis.lowercased()

        XCTAssertTrue(thesis.contains("commercial category"))
        XCTAssertTrue(thesis.contains("buyer intent"))
        XCTAssertTrue(thesis.contains("monetization angle"))
    }

}
