import XCTest
@testable import EventIntelligenceNetwork

final class SourceFetchExecutorTests: XCTestCase {
    private static let fixedDate = Date(timeIntervalSince1970: 1_800_300_000)
    private static let laterDate = Date(timeIntervalSince1970: 1_800_300_060)
    private static let requestID = UUID(uuidString: "77777777-7777-7777-7777-777777777777")!
    private static let sourceID = "source.fetch.tests"

    func testHTTPModelsPreserveValuesAndRedactSensitiveDescriptions() throws {
        let request = HTTPRequest(
            id: Self.requestID,
            url: try XCTUnwrap(URL(string: "https://example.local/markets")),
            method: .post,
            headers: [
                "Authorization": "Bearer raw-token",
                "x-api-key": "raw-key",
                "accept": "application/json"
            ],
            queryParameters: ["cursor": "abc"],
            body: Data("payload".utf8),
            timeoutSeconds: 12,
            timestamp: Self.fixedDate
        )
        let response = HTTPResponse(
            requestID: Self.requestID,
            statusCode: 200,
            headers: ["Authorization": "Bearer response-token"],
            body: Data("{\"ok\":true}".utf8),
            receivedAt: Self.laterDate
        )

        XCTAssertEqual(request.id, Self.requestID)
        XCTAssertEqual(request.method, .post)
        XCTAssertEqual(request.queryParameters["cursor"], "abc")
        XCTAssertEqual(request.body, Data("payload".utf8))
        XCTAssertEqual(response.bodyString, "{\"ok\":true}")
        XCTAssertFalse(String(describing: request).contains("raw-token"))
        XCTAssertFalse(String(describing: request).contains("raw-key"))
        XCTAssertFalse(String(describing: response).contains("response-token"))
    }

    func testMockHTTPTransportSuccessRecordsRequest() async throws {
        let response = makeHTTPResponse(statusCode: 200, body: "ok")
        let transport = MockHTTPTransport(stubs: [.response(response)])
        let request = try makeHTTPRequest()

        let returned = try await transport.send(request)
        let recorded = await transport.recordedRequests()

        XCTAssertEqual(returned.statusCode, 200)
        XCTAssertEqual(returned.bodyString, "ok")
        XCTAssertEqual(recorded.map(\.id), [request.id])
    }

    func testMockHTTPTransportFailureThrowsStructuredError() async throws {
        let transport = MockHTTPTransport(stubs: [
            .failure(.transportFailed(sourceID: Self.sourceID, message: "transient"))
        ])

        do {
            _ = try await transport.send(makeHTTPRequest())
            XCTFail("Expected transport failure.")
        } catch let error as FetchError {
            XCTAssertEqual(error, .transportFailed(sourceID: Self.sourceID, message: "transient"))
        }
    }

    func testCredentialFreeRequestExecutionReturnsSourceFetchResult() async throws {
        let transport = MockHTTPTransport(stubs: [
            .response(makeHTTPResponse(statusCode: 200, body: "{\"market\":\"AI\"}"))
        ])
        let executor = DefaultSourceFetchExecutor(transport: transport)

        let result = await executor.execute(
            request: makeSourceRequest(),
            metadata: makeMetadata(),
            requestPolicy: .readOnly,
            rateLimitPolicy: .unlimited,
            retryPolicy: .none,
            credentialPolicy: .none,
            context: makeContext()
        )

        XCTAssertTrue(result.isSuccess)
        XCTAssertEqual(result.status, .success)
        XCTAssertEqual(result.attempts, 1)
        XCTAssertEqual(result.sourceFetchResult?.rawPayload, "{\"market\":\"AI\"}")
        XCTAssertEqual(result.sourceFetchResult?.responseHeaders["content-type"], "application/json")
        XCTAssertNil(result.error)
    }

    func testAPIKeySigningUsesMockSecretWithoutLeakingDescriptions() async throws {
        let reference = makeSecretReference(kind: .apiKey)
        let vault = MockCredentialStore()
        await vault.add(ResolvedSecret(unsafeValue: "unit-api-key"), for: reference)
        let transport = MockHTTPTransport(stubs: [
            .response(makeHTTPResponse(statusCode: 200, body: "signed"))
        ])
        let executor = DefaultSourceFetchExecutor(transport: transport)

        let result = await executor.execute(
            request: makeSourceRequest(),
            metadata: makeMetadata(),
            requestPolicy: .readOnly,
            rateLimitPolicy: .unlimited,
            retryPolicy: .none,
            credentialPolicy: CredentialPolicy(requirement: .apiKeyRequired, secretReference: reference),
            context: makeContext(credentialVault: vault)
        )
        let recorded = await transport.recordedRequests()

        XCTAssertTrue(result.isSuccess)
        XCTAssertEqual(recorded.first?.headers["x-api-key"], "unit-api-key")
        XCTAssertFalse(String(describing: result).contains("unit-api-key"))
        XCTAssertFalse(String(describing: recorded.first).contains("unit-api-key"))
    }

    func testBearerTokenSigningUsesMockSecretWithoutLeakingDescriptions() async throws {
        let reference = makeSecretReference(kind: .bearerToken)
        let vault = MockCredentialStore()
        await vault.add(ResolvedSecret(unsafeValue: "unit-bearer-token"), for: reference)
        let transport = MockHTTPTransport(stubs: [
            .response(makeHTTPResponse(statusCode: 200, body: "signed"))
        ])
        let executor = DefaultSourceFetchExecutor(transport: transport)

        let result = await executor.execute(
            request: makeSourceRequest(),
            metadata: makeMetadata(),
            requestPolicy: .readOnly,
            rateLimitPolicy: .unlimited,
            retryPolicy: .none,
            credentialPolicy: CredentialPolicy(requirement: .bearerTokenRequired, secretReference: reference),
            context: makeContext(credentialVault: vault)
        )
        let recorded = await transport.recordedRequests()

        XCTAssertTrue(result.isSuccess)
        XCTAssertEqual(recorded.first?.headers["Authorization"], "Bearer unit-bearer-token")
        XCTAssertFalse(String(describing: result).contains("unit-bearer-token"))
        XCTAssertFalse(String(describing: recorded.first).contains("unit-bearer-token"))
    }

    func testMissingCredentialFailsBeforeTransport() async throws {
        let reference = makeSecretReference(kind: .apiKey)
        let vault = MockCredentialStore()
        let transport = MockHTTPTransport(stubs: [
            .response(makeHTTPResponse(statusCode: 200, body: "should-not-send"))
        ])
        let executor = DefaultSourceFetchExecutor(transport: transport)

        let result = await executor.execute(
            request: makeSourceRequest(),
            metadata: makeMetadata(),
            requestPolicy: .readOnly,
            rateLimitPolicy: .unlimited,
            retryPolicy: .none,
            credentialPolicy: CredentialPolicy(requirement: .apiKeyRequired, secretReference: reference),
            context: makeContext(credentialVault: vault)
        )
        let recorded = await transport.recordedRequests()

        XCTAssertFalse(result.isSuccess)
        XCTAssertEqual(result.status, .failed)
        XCTAssertEqual(recorded.count, 0)
        guard case .credentialResolutionFailed(let sourceID, let status, _) = result.error else {
            return XCTFail("Expected credential resolution failure.")
        }
        XCTAssertEqual(sourceID, Self.sourceID)
        XCTAssertEqual(status, .missing)
    }

    func testDeniedCredentialFailsBeforeTransport() async throws {
        let reference = makeSecretReference(kind: .apiKey)
        let vault = MockCredentialStore()
        await vault.add(ResolvedSecret(unsafeValue: "denied-secret"), for: reference)
        await vault.deny(reference)
        let transport = MockHTTPTransport(stubs: [
            .response(makeHTTPResponse(statusCode: 200, body: "should-not-send"))
        ])
        let executor = DefaultSourceFetchExecutor(transport: transport)

        let result = await executor.execute(
            request: makeSourceRequest(),
            metadata: makeMetadata(),
            requestPolicy: .readOnly,
            rateLimitPolicy: .unlimited,
            retryPolicy: .none,
            credentialPolicy: CredentialPolicy(requirement: .apiKeyRequired, secretReference: reference),
            context: makeContext(credentialVault: vault)
        )
        let recorded = await transport.recordedRequests()

        XCTAssertFalse(result.isSuccess)
        XCTAssertEqual(recorded.count, 0)
        guard case .credentialResolutionFailed(_, let status, _) = result.error else {
            return XCTFail("Expected credential resolution failure.")
        }
        XCTAssertEqual(status, .denied)
        XCTAssertFalse(String(describing: result).contains("denied-secret"))
    }

    func testUnsupportedCredentialFailsBeforeTransport() async throws {
        let reference = makeSecretReference(kind: .apiKey)
        let vault = MockCredentialStore()
        await vault.markUnsupported(reference)
        let transport = MockHTTPTransport(stubs: [
            .response(makeHTTPResponse(statusCode: 200, body: "should-not-send"))
        ])
        let executor = DefaultSourceFetchExecutor(transport: transport)

        let result = await executor.execute(
            request: makeSourceRequest(),
            metadata: makeMetadata(),
            requestPolicy: .readOnly,
            rateLimitPolicy: .unlimited,
            retryPolicy: .none,
            credentialPolicy: CredentialPolicy(requirement: .apiKeyRequired, secretReference: reference),
            context: makeContext(credentialVault: vault)
        )
        let recorded = await transport.recordedRequests()

        XCTAssertFalse(result.isSuccess)
        XCTAssertEqual(recorded.count, 0)
        guard case .credentialResolutionFailed(_, let status, _) = result.error else {
            return XCTFail("Expected credential resolution failure.")
        }
        XCTAssertEqual(status, .unsupported)
    }

    func testRateLimitCoordinatorAllowsWithinPolicy() async {
        let coordinator = RateLimitCoordinator()
        let decision = await coordinator.checkAndRecordAttempt(
            sourceID: Self.sourceID,
            policy: RateLimitPolicy(maxRequests: 2, windowSeconds: 60),
            at: Self.fixedDate
        )

        XCTAssertTrue(decision.isAllowed)
        XCTAssertEqual(decision.remainingRequests, 1)
        XCTAssertNil(decision.retryAfterSeconds)
    }

    func testRateLimitCoordinatorDeniesAfterWindowCapacityIsUsed() async {
        let coordinator = RateLimitCoordinator()
        let policy = RateLimitPolicy(maxRequests: 1, windowSeconds: 60)

        _ = await coordinator.checkAndRecordAttempt(
            sourceID: Self.sourceID,
            policy: policy,
            at: Self.fixedDate
        )
        let denied = await coordinator.checkAndRecordAttempt(
            sourceID: Self.sourceID,
            policy: policy,
            at: Self.fixedDate.addingTimeInterval(1)
        )

        XCTAssertFalse(denied.isAllowed)
        XCTAssertEqual(denied.remainingRequests, 0)
        XCTAssertEqual(denied.retryAfterSeconds, 59)
    }

    func testRetrySucceedsAfterTransientFailure() async throws {
        let transport = MockHTTPTransport(stubs: [
            .failure(.transportFailed(sourceID: Self.sourceID, message: "transient")),
            .response(makeHTTPResponse(statusCode: 200, body: "retried"))
        ])
        let executor = DefaultSourceFetchExecutor(transport: transport)

        let result = await executor.execute(
            request: makeSourceRequest(),
            metadata: makeMetadata(),
            requestPolicy: .readOnly,
            rateLimitPolicy: .unlimited,
            retryPolicy: RetryPolicy(maxAttempts: 2, backoffStrategy: .fixed, baseDelaySeconds: 0),
            credentialPolicy: .none,
            context: makeContext()
        )
        let recorded = await transport.recordedRequests()

        XCTAssertTrue(result.isSuccess)
        XCTAssertEqual(result.attempts, 2)
        XCTAssertEqual(result.sourceFetchResult?.rawPayload, "retried")
        XCTAssertEqual(recorded.count, 2)
    }

    func testExampleSourceAdapterCanUseFetchExecutorWithoutNetwork() async throws {
        let transport = MockHTTPTransport(stubs: [
            .response(makeHTTPResponse(statusCode: 200, body: "{\"market\":\"AI regulation bill passes in 2026\"}"))
        ])
        let executor = DefaultSourceFetchExecutor(transport: transport)
        let adapter = ExampleSourceAdapter(
            sourceFetchExecutor: executor,
            fetchContext: makeContext()
        )
        let request = SourceRequest(
            id: Self.requestID,
            sourceID: ExampleSourceAdapter.sourceID,
            resource: "markets/ai-regulation",
            requestedAt: Self.fixedDate
        )

        let result = try await adapter.fetch(request)
        let recorded = await transport.recordedRequests()

        XCTAssertEqual(result.status, .success)
        XCTAssertEqual(result.rawPayload, "{\"market\":\"AI regulation bill passes in 2026\"}")
        XCTAssertEqual(recorded.count, 1)
        XCTAssertTrue(recorded.first?.url.absoluteString.contains("example.local") ?? false)
    }

    private func makeContext(
        credentialVault: (any CredentialVault)? = nil
    ) -> FetchExecutionContext {
        FetchExecutionContext(
            credentialVault: credentialVault,
            traceID: "trace-fetch-tests",
            isUserInitiated: true,
            userApprovedCredentialAccess: true,
            now: { Self.fixedDate },
            delay: { _ in }
        )
    }

    private func makeMetadata() -> SourceMetadata {
        SourceMetadata(
            id: Self.sourceID,
            displayName: "Fetch Test Source",
            description: "Source used for fetch executor tests.",
            sourceType: .syntheticExample,
            version: "1.0.0",
            homepageURL: URL(string: "https://example.local/api"),
            supportedResources: ["markets"]
        )
    }

    private func makeSourceRequest(
        id: UUID? = nil,
        resource: String = "https://example.local/api/markets"
    ) -> SourceRequest {
        SourceRequest(
            id: id ?? Self.requestID,
            sourceID: Self.sourceID,
            resource: resource,
            requestedAt: Self.fixedDate
        )
    }

    private func makeHTTPRequest() throws -> HTTPRequest {
        HTTPRequest(
            id: Self.requestID,
            url: try XCTUnwrap(URL(string: "https://example.local/api/markets")),
            method: .get,
            timestamp: Self.fixedDate
        )
    }

    private func makeHTTPResponse(
        statusCode: Int,
        body: String
    ) -> HTTPResponse {
        HTTPResponse(
            requestID: Self.requestID,
            statusCode: statusCode,
            headers: ["content-type": "application/json"],
            body: Data(body.utf8),
            receivedAt: Self.laterDate
        )
    }

    private func makeSecretReference(kind: CredentialKind) -> SecretReference {
        SecretReference(
            id: "secret:\(kind.rawValue)",
            providerName: "Unit Tests",
            credentialKind: kind,
            label: "Unit test secret",
            createdAt: Self.fixedDate
        )
    }
}
