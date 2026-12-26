import SwiftUI
import XCTest
@testable import EventIntelligenceNetwork

final class HackerNewsVerticalSliceTests: XCTestCase {
    private static let fixedDate = Date(timeIntervalSince1970: 1_800_400_000)
    private static let storyTime = 1_800_399_000
    private static let requestID = UUID(uuidString: "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa")!

    func testHackerNewsItemDecoding() throws {
        let json = """
        {
          "id": 101,
          "title": "Show HN: Open source database tool",
          "url": "https://example.com/database-tool",
          "by": "founder",
          "score": 217,
          "time": 1800399000,
          "descendants": 48,
          "type": "story"
        }
        """

        let item = try JSONDecoder().decode(HackerNewsItem.self, from: Data(json.utf8))

        XCTAssertEqual(item.id, 101)
        XCTAssertEqual(item.title, "Show HN: Open source database tool")
        XCTAssertEqual(item.url, "https://example.com/database-tool")
        XCTAssertEqual(item.by, "founder")
        XCTAssertEqual(item.score, 217)
        XCTAssertEqual(item.time, Self.storyTime)
        XCTAssertEqual(item.descendants, 48)
        XCTAssertEqual(item.type, "story")
    }

    func testMockTopStoriesFetchUsesSharedExecutor() async throws {
        let transport = MockHTTPTransport(stubs: [
            .response(Self.makeHTTPResponse(body: "[101]")),
            .response(Self.makeHTTPResponse(body: Self.itemJSON(id: 101, title: "How to fix slow APIs")))
        ])
        let adapter = Self.makeAdapter(transport: transport, maxStories: 1)
        let request = Self.makeTopStoriesRequest()

        let result = try await adapter.fetch(request)
        let decoded = try JSONDecoder().decode([HackerNewsItem].self, from: Data(try XCTUnwrap(result.rawPayload).utf8))
        let recorded = await transport.recordedRequests()

        XCTAssertEqual(result.status, .success)
        XCTAssertEqual(decoded.map(\.id), [101])
        XCTAssertEqual(recorded.count, 2)
        XCTAssertTrue(recorded[0].url.absoluteString.hasSuffix("/v0/topstories.json"))
    }

    func testMockItemFetchUsesHackerNewsItemEndpoint() async throws {
        let transport = MockHTTPTransport(stubs: [
            .response(Self.makeHTTPResponse(body: "[202]")),
            .response(Self.makeHTTPResponse(body: Self.itemJSON(id: 202, title: "Startup launch API cost problem")))
        ])
        let adapter = Self.makeAdapter(transport: transport, maxStories: 1)

        _ = try await adapter.fetch(Self.makeTopStoriesRequest())
        let recorded = await transport.recordedRequests()

        XCTAssertEqual(recorded.count, 2)
        XCTAssertTrue(recorded[1].url.absoluteString.hasSuffix("/v0/item/202.json"))
    }

    func testAdapterLimitsTopStoriesToFiveItems() async throws {
        let transport = MockHTTPTransport(stubs: [
            .response(Self.makeHTTPResponse(body: "[1,2,3,4,5,6,7]")),
            .response(Self.makeHTTPResponse(body: Self.itemJSON(id: 1))),
            .response(Self.makeHTTPResponse(body: Self.itemJSON(id: 2))),
            .response(Self.makeHTTPResponse(body: Self.itemJSON(id: 3))),
            .response(Self.makeHTTPResponse(body: Self.itemJSON(id: 4))),
            .response(Self.makeHTTPResponse(body: Self.itemJSON(id: 5)))
        ])
        let adapter = Self.makeAdapter(transport: transport, maxStories: 5)

        let result = try await adapter.fetch(Self.makeTopStoriesRequest())
        let decoded = try JSONDecoder().decode([HackerNewsItem].self, from: Data(try XCTUnwrap(result.rawPayload).utf8))
        let recorded = await transport.recordedRequests()

        XCTAssertEqual(decoded.map(\.id), [1, 2, 3, 4, 5])
        XCTAssertEqual(recorded.count, 6)
    }

    func testNormalizerProducesSignalsEvidenceAndEntities() async throws {
        let item = HackerNewsItem(
            id: 303,
            title: "Open source AI database tool solves slow API cost problem",
            url: "https://example.com/ai-database",
            by: "engineer",
            score: 320,
            time: Self.storyTime,
            descendants: 88,
            type: "story"
        )
        let output = await Self.normalize(items: [item])

        XCTAssertTrue(output.isSuccess)
        XCTAssertEqual(output.rawSignals.count, 1)
        XCTAssertEqual(output.normalizedSignals.count, 1)
        XCTAssertEqual(output.evidenceItems.count, 1)
        XCTAssertFalse(output.entityExtractions.isEmpty)
        XCTAssertEqual(output.normalizedSignals.first?.title, item.title)
        XCTAssertEqual(output.normalizedSignals.first?.sourceURL?.absoluteString, item.url)
        XCTAssertTrue(output.normalizedSignals.first?.tags.contains("story") ?? false)
    }

    func testNormalizerHandlesMissingTitleOrURLSafely() async throws {
        let item = HackerNewsItem(
            id: 404,
            title: nil,
            url: nil,
            by: nil,
            score: 11,
            time: Self.storyTime,
            descendants: 0,
            type: "story"
        )
        let output = await Self.normalize(items: [item])
        let signal = try XCTUnwrap(output.normalizedSignals.first)

        XCTAssertTrue(output.isSuccess)
        XCTAssertEqual(signal.title, "Untitled Hacker News story #404")
        XCTAssertEqual(signal.sourceURL?.absoluteString, "https://news.ycombinator.com/item?id=404")
        XCTAssertGreaterThanOrEqual(output.qualityReport.missingFieldCount, 2)
        XCTAssertTrue(output.warnings.contains { $0.contains("404") })
    }

    func testOpportunityMapperScoresRelevantFreshStoriesAboveWeakStories() throws {
        let mapper = HackerNewsOpportunityMapper(now: Self.fixedDate)
        let strong = HackerNewsItem(
            id: 501,
            title: "Why database APIs are slow and broken for AI startups",
            url: "https://example.com/problem",
            by: "founder",
            score: 420,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 600,
            descendants: 190,
            type: "story"
        )
        let weak = HackerNewsItem(
            id: 502,
            title: "A quiet personal update",
            url: nil,
            by: "user",
            score: 4,
            time: Int(Self.fixedDate.timeIntervalSince1970) - 60 * 60 * 24 * 12,
            descendants: 0,
            type: "story"
        )

        let strongCandidate = mapper.map(item: strong)
        let weakCandidate = mapper.map(item: weak)

        XCTAssertGreaterThan(strongCandidate.confidenceScore, weakCandidate.confidenceScore)
        XCTAssertEqual(strongCandidate.urgency, .immediate)
        XCTAssertEqual(weakCandidate.urgency, .low)
        XCTAssertEqual(strongCandidate.riskLevel, .high)
        XCTAssertEqual(strongCandidate.evidence.count, 1)
    }

    func testSignalPluginFixturePathProducesNormalizedSignals() async throws {
        let plugin = HackerNewsSignalPlugin(fixtureItems: [
            HackerNewsItem(
                id: 601,
                title: "Show HN: AI tool for API cost visibility",
                url: "https://example.com/visibility",
                by: "builder",
                score: 180,
                time: Self.storyTime,
                descendants: 33,
                type: "story"
            )
        ])

        let signals = try await plugin.runSignalPipeline(context: Self.makePluginContext())

        XCTAssertEqual(plugin.sourceType, .hackerNews)
        XCTAssertEqual(signals.count, 1)
        XCTAssertEqual(signals.first?.source, "Hacker News")
        XCTAssertTrue(signals.first?.tags.contains("hacker-news") ?? false)
    }

    func testFullHackerNewsVerticalSliceWithMockTransport() async throws {
        let fetchedItems = [
            HackerNewsItem(
                id: 701,
                title: "How to fix broken AI API costs",
                url: "https://example.com/story-701",
                by: "unit-test",
                score: 260,
                time: Self.storyTime,
                descendants: 95,
                type: "story"
            ),
            HackerNewsItem(
                id: 702,
                title: "Launch notes for an open source database",
                url: "https://example.com/story-702",
                by: "unit-test",
                score: 140,
                time: Self.storyTime,
                descendants: 20,
                type: "story"
            )
        ]
        let transport = MockHTTPTransport(stubs: [
            .response(Self.makeHTTPResponse(body: "[701,702]")),
            .response(Self.makeHTTPResponse(body: Self.itemJSON(id: 701, title: "How to fix broken AI API costs", score: 260, descendants: 95))),
            .response(Self.makeHTTPResponse(body: Self.itemJSON(id: 702, title: "Launch notes for an open source database", score: 140, descendants: 20)))
        ])
        let adapter = Self.makeAdapter(transport: transport, maxStories: 5)
        let normalizer = HackerNewsSourceNormalizer()
        let plugin = HackerNewsSignalPlugin(sourceAdapter: adapter, sourceNormalizer: normalizer)
        let mapper = HackerNewsOpportunityMapper(now: Self.fixedDate)

        let signals = try await plugin.runSignalPipeline(context: Self.makePluginContext())
        let opportunities = mapper.map(items: fetchedItems, normalizedSignals: signals)

        XCTAssertEqual(signals.count, 2)
        XCTAssertEqual(opportunities.count, 2)
        XCTAssertGreaterThanOrEqual(opportunities[0].confidenceScore, opportunities[1].confidenceScore)
        XCTAssertTrue(opportunities[0].thesis.contains("Hacker News"))
    }

    @MainActor
    func testDashboardViewsCompileWithDemoOpportunity() throws {
        let candidate = HackerNewsOpportunityMapper(now: Self.fixedDate).map(item: HackerNewsItem(
            id: 801,
            title: "Problem: slow APIs increase startup cost",
            url: "https://example.com/slow-apis",
            by: "operator",
            score: 99,
            time: Self.storyTime,
            descendants: 12,
            type: "story"
        ))

        _ = OpportunityCardView(candidate: candidate)
        _ = DashboardView(opportunities: [candidate])
    }

    private static func normalize(items: [HackerNewsItem]) async -> NormalizationOutput {
        let normalizer = HackerNewsSourceNormalizer()
        let payload = String(data: try! JSONEncoder().encode(items), encoding: .utf8)!
        let input = NormalizationInput(
            sourceID: HackerNewsSourceAdapter.sourceID,
            rawPayloadString: payload,
            contentType: "application/json",
            sourceSchemaVersion: HackerNewsSourceNormalizer.schemaVersion,
            fetchedAt: fixedDate,
            sourceMetadata: HackerNewsSourceAdapter.defaultMetadata,
            requestID: requestID,
            traceID: "hn-normalizer-tests"
        )
        let context = NormalizationContext(
            traceID: "hn-normalizer-tests",
            runTimestamp: fixedDate,
            allowedSchemaVersions: normalizer.supportedSchemaVersions,
            sourceMetadata: HackerNewsSourceAdapter.defaultMetadata,
            deterministicMode: true
        )
        return await normalizer.normalize(input, context: context)
    }

    private static func makeAdapter(
        transport: MockHTTPTransport,
        maxStories: Int
    ) -> HackerNewsSourceAdapter {
        HackerNewsSourceAdapter(
            sourceFetchExecutor: DefaultSourceFetchExecutor(transport: transport),
            fetchContext: FetchExecutionContext(
                traceID: "hn-fetch-tests",
                now: { fixedDate },
                delay: { _ in }
            ),
            maxStories: maxStories,
            now: { fixedDate }
        )
    }

    private static func makeTopStoriesRequest() -> SourceRequest {
        SourceRequest(
            id: requestID,
            sourceID: HackerNewsSourceAdapter.sourceID,
            resource: HackerNewsSourceAdapter.topStoriesResource,
            requestedAt: fixedDate
        )
    }

    private static func makePluginContext() -> PluginExecutionContext {
        PluginExecutionContext(
            runID: requestID,
            now: fixedDate,
            environment: .test,
            allowedPermissions: [.network]
        )
    }

    private static func makeHTTPResponse(body: String) -> HTTPResponse {
        HTTPResponse(
            requestID: requestID,
            statusCode: 200,
            headers: ["content-type": "application/json"],
            body: Data(body.utf8),
            receivedAt: fixedDate
        )
    }

    private static func itemJSON(
        id: Int,
        title: String? = nil,
        score: Int = 120,
        descendants: Int = 24
    ) -> String {
        """
        {
          "id": \(id),
          "title": "\(title ?? "Story #\(id) API database tool")",
          "url": "https://example.com/story-\(id)",
          "by": "unit-test",
          "score": \(score),
          "time": \(storyTime),
          "descendants": \(descendants),
          "type": "story"
        }
        """
    }
}
