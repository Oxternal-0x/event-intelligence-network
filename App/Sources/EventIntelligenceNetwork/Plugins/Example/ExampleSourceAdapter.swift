import Foundation

public struct ExampleSourceAdapter: ExternalSourceAdapter {
    public enum Mode: Sendable {
        case successful
        case failing
    }

    public static let sourceID = "ein.example.adapter.prediction-market"
    public static let deterministicRequestID = UUID(uuidString: "66666666-6666-6666-6666-666666666666")!

    public let metadata = SourceMetadata(
        id: sourceID,
        displayName: "Example Prediction Market Adapter",
        description: "Simulates a prediction-market-style source fetch without network access.",
        sourceType: .syntheticExample,
        version: "0.1.0",
        homepageURL: URL(string: "https://example.local/prediction-markets"),
        supportedResources: ["markets/ai-regulation"]
    )

    public let requestPolicy = RequestPolicy.readOnly
    public let rateLimitPolicy = RateLimitPolicy(
        maxRequests: 100,
        windowSeconds: 60,
        burstLimit: 10,
        cooldownSeconds: 5
    )
    public let credentialPolicy = CredentialPolicy.none

    private let mode: Mode
    private let now: @Sendable () -> Date
    private let sourceFetchExecutor: (any SourceFetchExecuting)?
    private let fetchContext: FetchExecutionContext?

    public init(
        sourceFetchExecutor: (any SourceFetchExecuting)? = nil,
        fetchContext: FetchExecutionContext? = nil,
        mode: Mode = .successful,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.sourceFetchExecutor = sourceFetchExecutor
        self.fetchContext = fetchContext
        self.mode = mode
        self.now = now
    }

    public func fetch(_ request: SourceRequest) async throws -> SourceFetchResult {
        guard request.sourceID == metadata.id else {
            throw SourceError.invalidRequest(
                sourceID: request.sourceID,
                reason: "Request source id does not match adapter source id."
            )
        }

        guard mode == .successful else {
            throw SourceError.fetchFailed(
                sourceID: metadata.id,
                message: "simulated adapter failure"
            )
        }

        if let sourceFetchExecutor {
            let executionResult = await sourceFetchExecutor.execute(
                request: request,
                metadata: metadata,
                requestPolicy: requestPolicy,
                rateLimitPolicy: rateLimitPolicy,
                retryPolicy: .none,
                credentialPolicy: credentialPolicy,
                context: fetchContext ?? FetchExecutionContext(now: now)
            )

            guard executionResult.isSuccess, let sourceFetchResult = executionResult.sourceFetchResult else {
                throw executionResult.error?.asSourceError(defaultCredentialKind: credentialPolicy.requiredCredentialKind)
                    ?? SourceError.fetchFailed(
                        sourceID: metadata.id,
                        message: "shared fetch executor failed without a structured error"
                    )
            }

            return sourceFetchResult
        }

        let payload = """
        {
          "market": "AI regulation bill passes in 2026",
          "volume24h": 1250000,
          "yesPrice": 0.62,
          "noPrice": 0.38,
          "eventTags": ["AI", "Regulation", "Prediction Market"]
        }
        """

        return SourceFetchResult(
            sourceID: metadata.id,
            requestID: request.id,
            fetchedAt: now(),
            status: .success,
            rawPayload: payload,
            dataReference: "adapter://\(metadata.id)/\(request.id.uuidString.lowercased())",
            responseHeaders: [
                "content-type": "application/json"
            ],
            metadata: [
                "market": "AI regulation bill passes in 2026",
                "volume24h": "1250000",
                "yesPrice": "0.62",
                "noPrice": "0.38",
                "eventTags": "AI,Regulation,Prediction Market"
            ],
            rateLimitState: SourceRateLimitState(
                remainingRequests: 99,
                resetAt: now().addingTimeInterval(60)
            )
        )
    }

    public func healthStatus() async -> SourceHealthStatus {
        SourceHealthStatus(
            sourceID: metadata.id,
            state: mode == .successful ? .healthy : .degraded,
            lastCheckedAt: now(),
            diagnosticMessage: mode == .successful ? nil : "Simulated adapter failure mode."
        )
    }
}
