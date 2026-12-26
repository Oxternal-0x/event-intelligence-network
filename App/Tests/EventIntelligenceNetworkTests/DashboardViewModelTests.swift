import SwiftUI
import XCTest
@testable import EventIntelligenceNetwork

@MainActor
final class DashboardViewModelTests: XCTestCase {
    private static let fixedDate = Date(timeIntervalSince1970: 1_800_600_000)

    func testDashboardViewModelStartsInEmptyStateWhenNoDemoIsInjected() {
        let viewModel = DashboardViewModel(refreshHackerNews: { [] })

        XCTAssertTrue(viewModel.opportunities.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.errorMessage)
    }

    func testDashboardViewModelStartsWithDemoState() {
        let viewModel = DashboardViewModel.demo(now: Self.fixedDate)

        XCTAssertFalse(viewModel.opportunities.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.errorMessage)
    }

    func testRefreshSuccessPopulatesOpportunitiesUsingFixtureHNData() async {
        let evaluation = Self.makeEvaluation(title: "API SDK integration for billing teams")
        let viewModel = DashboardViewModel(refreshHackerNews: { [evaluation] })

        await viewModel.refreshHackerNews()

        XCTAssertEqual(viewModel.opportunities.count, 1)
        XCTAssertEqual(viewModel.opportunities.first?.title, evaluation.generatedOpportunityTitle)
        XCTAssertEqual(viewModel.opportunities.first?.commercialCategory, .paymentsBilling)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertFalse(viewModel.isLoading)
    }

    func testRefreshFailureRecordsUserReadableErrorAndKeepsExistingResults() async {
        let existing = DashboardOpportunityViewModel(evaluation: Self.makeEvaluation(title: "Open source GitHub repo license for a workflow tool"))
        let viewModel = DashboardViewModel(opportunities: [existing], refreshHackerNews: {
            throw URLError(.notConnectedToInternet)
        })

        await viewModel.refreshHackerNews()

        XCTAssertEqual(viewModel.opportunities, [existing])
        XCTAssertEqual(viewModel.errorMessage, "Could not refresh Hacker News opportunities. The Internet connection appears to be offline.")
        XCTAssertFalse(viewModel.isLoading)
    }

    func testOpportunityCardViewModelExposesCategoryBuyerIntentAndMonetizationAngle() {
        let viewModel = DashboardOpportunityViewModel(evaluation: Self.makeEvaluation(
            title: "LLM inference model training for AI agents"
        ))

        XCTAssertEqual(viewModel.commercialCategory, .aiModelInfrastructure)
        XCTAssertEqual(viewModel.buyerIntent, .moderate)
        XCTAssertEqual(viewModel.monetizationAngle, .paidReport)
        XCTAssertEqual(viewModel.commercialCategoryLabel, "Ai Model Infrastructure")
        XCTAssertEqual(viewModel.buyerIntentLabel, "Moderate")
        XCTAssertEqual(viewModel.monetizationAngleLabel, "Paid Report")
    }

    func testOpportunityCardViewModelExposesConfidenceCapAndMatchedTerms() {
        let viewModel = DashboardOpportunityViewModel(evaluation: Self.makeEvaluation(
            title: "History of an obfuscated script on a t-shirt",
            score: 900,
            descendants: 220
        ))

        XCTAssertTrue(viewModel.confidenceCapApplied)
        XCTAssertTrue(viewModel.matchedRelevanceTerms.isEmpty)
        XCTAssertTrue(viewModel.matchedPainTerms.isEmpty)
        XCTAssertTrue(viewModel.qualityNotes.contains { $0.contains("Confidence cap applied") })
    }

    func testDashboardDoesNotRefreshUntilUserAction() {
        var refreshCount = 0
        let viewModel = DashboardViewModel(refreshHackerNews: {
            refreshCount += 1
            return []
        })

        _ = DashboardView(viewModel: viewModel)

        XCTAssertEqual(refreshCount, 0)
        XCTAssertTrue(viewModel.opportunities.isEmpty)
    }

    func testDashboardAndOpportunityCardViewsCompileWithViewModels() {
        let opportunity = DashboardOpportunityViewModel(evaluation: Self.makeEvaluation(
            title: "Alternative to expensive API billing integration"
        ))
        let viewModel = DashboardViewModel(opportunities: [opportunity], refreshHackerNews: { [] })

        _ = DashboardView(viewModel: viewModel)
        _ = OpportunityCardView(opportunity: opportunity)
    }

    private static func makeEvaluation(
        title: String,
        score: Int = 180,
        descendants: Int = 40
    ) -> HackerNewsOpportunityEvaluation {
        let item = HackerNewsItem(
            id: abs(title.hashValue % 100_000) + 1,
            title: title,
            url: "https://example.com/\(title.lowercased().replacingOccurrences(of: " ", with: "-"))",
            by: "fixture",
            score: score,
            time: Int(fixedDate.timeIntervalSince1970) - 900,
            descendants: descendants,
            type: "story"
        )
        let mapper = HackerNewsOpportunityMapper(now: fixedDate)
        let candidate = mapper.map(item: item)
        let explanation = mapper.explain(item: item)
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
            qualityNotes: explanation.qualityNotes,
            scoringExplanation: explanation
        )
    }
}
