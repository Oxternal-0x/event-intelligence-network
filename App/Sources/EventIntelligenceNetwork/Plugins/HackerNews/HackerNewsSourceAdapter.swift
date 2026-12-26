import Foundation

public struct HackerNewsSourceAdapter: ExternalSourceAdapter {
    public static let sourceID = "ein.hacker-news.topstories"
    public static let topStoriesResource = "v0/topstories.json"
    public static let itemResourcePrefix = "v0/item/"
    public static let maximumStoryCount = 5

    public static let defaultMetadata = SourceMetadata(
        id: sourceID,
        displayName: "Hacker News",
        description: "Fetches top stories from the public Hacker News Firebase API.",
        sourceType: .hackerNews,
        version: "0.1.0",
        homepageURL: URL(string: "https://hacker-news.firebaseio.com"),
        supportedResources: [topStoriesResource, "v0/item/{id}.json"]
    )

    public let metadata: SourceMetadata
    public let requestPolicy = RequestPolicy.readOnly
    public let rateLimitPolicy = RateLimitPolicy(
        maxRequests: 120,
        windowSeconds: 60,
        burstLimit: 10,
        cooldownSeconds: 5
    )
    public let credentialPolicy = CredentialPolicy.none

    private let sourceFetchExecutor: any SourceFetchExecuting
    private let fetchContext: FetchExecutionContext?
    private let maxStories: Int
    private let now: @Sendable () -> Date

    public init(
        sourceFetchExecutor: any SourceFetchExecuting = DefaultSourceFetchExecutor(),
        fetchContext: FetchExecutionContext? = nil,
        maxStories: Int = maximumStoryCount,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.metadata = Self.defaultMetadata
        self.sourceFetchExecutor = sourceFetchExecutor
        self.fetchContext = fetchContext
        self.maxStories = min(max(maxStories, 0), Self.maximumStoryCount)
        self.now = now
    }

    public func fetch(_ request: SourceRequest) async throws -> SourceFetchResult {
        guard request.sourceID == metadata.id else {
            throw SourceError.invalidRequest(
                sourceID: request.sourceID,
                reason: "Request source id does not match Hacker News adapter source id."
            )
        }

        if request.resource.hasPrefix(Self.itemResourcePrefix) {
            return try await execute(request)
        }

        guard request.resource == Self.topStoriesResource else {
            throw SourceError.invalidRequest(
                sourceID: metadata.id,
                reason: "Unsupported Hacker News resource: \(request.resource)."
            )
        }

        let topStoriesResult = try await execute(request)
        let topStoryIDs = try decodeTopStoryIDs(from: topStoriesResult)
        let selectedStoryIDs = Array(topStoryIDs.prefix(maxStories))

        var items: [HackerNewsItem] = []
        var warnings = topStoriesResult.warnings
        var errors: [SourceError] = []

        for storyID in selectedStoryIDs {
            do {
                let itemResult = try await execute(itemRequest(for: storyID, parentRequest: request))
                guard let payload = itemResult.rawPayload, let data = payload.data(using: .utf8) else {
                    warnings.append("Hacker News item \(storyID) returned an empty payload.")
                    continue
                }
                items.append(try JSONDecoder().decode(HackerNewsItem.self, from: data))
                warnings.append(contentsOf: itemResult.warnings)
            } catch let error as SourceError {
                warnings.append("Hacker News item \(storyID) could not be fetched.")
                errors.append(error)
            } catch {
                warnings.append("Hacker News item \(storyID) could not be decoded.")
                errors.append(.fetchFailed(sourceID: metadata.id, message: "Unable to decode item \(storyID)."))
            }
        }

        let payload = try encode(items)
        let status: SourceFetchStatus
        if errors.isEmpty {
            status = .success
        } else if items.isEmpty {
            status = .failed
        } else {
            status = .partial
        }

        return SourceFetchResult(
            sourceID: metadata.id,
            requestID: request.id,
            fetchedAt: topStoriesResult.fetchedAt,
            status: status,
            rawPayload: payload,
            dataReference: "adapter://\(metadata.id)/\(request.id.uuidString.lowercased())",
            responseHeaders: ["content-type": "application/json"],
            metadata: [
                "topStoryIDCount": "\(topStoryIDs.count)",
                "requestedStoryCount": "\(selectedStoryIDs.count)",
                "fetchedStoryCount": "\(items.count)",
                "itemIDs": items.map { String($0.id) }.joined(separator: ",")
            ],
            rateLimitState: topStoriesResult.rateLimitState,
            warnings: warnings,
            errors: errors
        )
    }

    public func healthStatus() async -> SourceHealthStatus {
        SourceHealthStatus(
            sourceID: metadata.id,
            state: .unknown,
            lastCheckedAt: now(),
            diagnosticMessage: "Hacker News live health is checked only when an explicit fetch is requested."
        )
    }

    private func itemRequest(for storyID: Int, parentRequest: SourceRequest) -> SourceRequest {
        SourceRequest(
            id: HackerNewsItem.stableUUID(itemID: storyID, salt: 90),
            sourceID: metadata.id,
            resource: "\(Self.itemResourcePrefix)\(storyID).json",
            queryParameters: parentRequest.queryParameters,
            headers: parentRequest.headers,
            requestedAt: parentRequest.requestedAt,
            priority: parentRequest.priority,
            cachePolicy: parentRequest.cachePolicy,
            timeoutSeconds: parentRequest.timeoutSeconds
        )
    }

    private func execute(_ request: SourceRequest) async throws -> SourceFetchResult {
        let result = await sourceFetchExecutor.execute(
            request: request,
            metadata: metadata,
            requestPolicy: requestPolicy,
            rateLimitPolicy: rateLimitPolicy,
            retryPolicy: .none,
            credentialPolicy: credentialPolicy,
            context: fetchContext ?? FetchExecutionContext(now: now)
        )

        guard result.isSuccess, let sourceFetchResult = result.sourceFetchResult else {
            throw result.error?.asSourceError(defaultCredentialKind: credentialPolicy.requiredCredentialKind)
                ?? SourceError.fetchFailed(
                    sourceID: metadata.id,
                    message: "Hacker News fetch executor failed without a structured error."
                )
        }

        return sourceFetchResult
    }

    private func decodeTopStoryIDs(from result: SourceFetchResult) throws -> [Int] {
        guard let payload = result.rawPayload, let data = payload.data(using: .utf8) else {
            throw SourceError.fetchFailed(sourceID: metadata.id, message: "Top stories response was empty.")
        }

        do {
            return try JSONDecoder().decode([Int].self, from: data)
        } catch {
            throw SourceError.fetchFailed(sourceID: metadata.id, message: "Top stories response was not an array of ids.")
        }
    }

    private func encode(_ items: [HackerNewsItem]) throws -> String {
        let data = try JSONEncoder().encode(items)
        guard let payload = String(data: data, encoding: .utf8) else {
            throw SourceError.fetchFailed(sourceID: metadata.id, message: "Unable to encode Hacker News adapter payload.")
        }
        return payload
    }
}
