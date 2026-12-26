import Foundation

public protocol SourceFetchExecuting: Sendable {
    func execute(
        request: SourceRequest,
        metadata: SourceMetadata,
        requestPolicy: RequestPolicy,
        rateLimitPolicy: RateLimitPolicy,
        retryPolicy: RetryPolicy,
        credentialPolicy: CredentialPolicy,
        context: FetchExecutionContext
    ) async -> FetchExecutionResult
}

public struct DefaultSourceFetchExecutor: SourceFetchExecuting {
    private let transport: any HTTPTransport
    private let requestInterceptor: CredentialResolvingRequestInterceptor
    private let rateLimitCoordinator: RateLimitCoordinator
    private let retryExecutor: RetryExecutor

    public init(
        transport: any HTTPTransport = URLSessionHTTPTransport(),
        requestInterceptor: CredentialResolvingRequestInterceptor = CredentialResolvingRequestInterceptor(),
        rateLimitCoordinator: RateLimitCoordinator = RateLimitCoordinator(),
        retryExecutor: RetryExecutor = RetryExecutor()
    ) {
        self.transport = transport
        self.requestInterceptor = requestInterceptor
        self.rateLimitCoordinator = rateLimitCoordinator
        self.retryExecutor = retryExecutor
    }

    public func execute(
        request: SourceRequest,
        metadata: SourceMetadata,
        requestPolicy: RequestPolicy,
        rateLimitPolicy: RateLimitPolicy,
        retryPolicy: RetryPolicy,
        credentialPolicy: CredentialPolicy,
        context: FetchExecutionContext
    ) async -> FetchExecutionResult {
        let startedAt = context.now()

        guard request.sourceID == metadata.id else {
            return failure(
                request: request,
                metadata: metadata,
                context: context,
                startedAt: startedAt,
                attempts: 0,
                error: .invalidRequest(
                    sourceID: request.sourceID,
                    reason: "Request source id does not match source metadata id."
                )
            )
        }

        do {
            try metadata.validate()
        } catch {
            return failure(
                request: request,
                metadata: metadata,
                context: context,
                startedAt: startedAt,
                attempts: 0,
                error: .invalidRequest(
                    sourceID: metadata.id,
                    reason: error.localizedDescription
                )
            )
        }

        let httpRequest: HTTPRequest
        do {
            httpRequest = try makeHTTPRequest(
                from: request,
                metadata: metadata,
                requestPolicy: requestPolicy,
                at: startedAt
            )
        } catch let error as FetchError {
            return failure(
                request: request,
                metadata: metadata,
                context: context,
                startedAt: startedAt,
                attempts: 0,
                error: error
            )
        } catch {
            return failure(
                request: request,
                metadata: metadata,
                context: context,
                startedAt: startedAt,
                attempts: 0,
                error: .invalidRequest(sourceID: metadata.id, reason: "Unable to construct HTTP request.")
            )
        }

        let credentialResult = await requestInterceptor.applyCredentials(
            to: httpRequest,
            metadata: metadata,
            credentialPolicy: credentialPolicy,
            context: context
        )

        let signedRequest: HTTPRequest
        switch credentialResult {
        case .success(let request):
            signedRequest = request
        case .failure(let error):
            return failure(
                request: request,
                metadata: metadata,
                context: context,
                startedAt: startedAt,
                attempts: 0,
                error: error
            )
        }

        let rateLimitDecision = await rateLimitCoordinator.checkAndRecordAttempt(
            sourceID: metadata.id,
            policy: rateLimitPolicy,
            at: context.now()
        )

        guard rateLimitDecision.isAllowed else {
            return failure(
                request: request,
                metadata: metadata,
                context: context,
                startedAt: startedAt,
                attempts: 0,
                rateLimitState: rateLimitDecision.sourceRateLimitState,
                error: .rateLimited(
                    sourceID: metadata.id,
                    retryAfterSeconds: rateLimitDecision.retryAfterSeconds
                )
            )
        }

        let outcome = await retryExecutor.execute(
            sourceID: metadata.id,
            policy: retryPolicy,
            context: context
        ) {
            let response: HTTPResponse
            do {
                response = try await transport.send(signedRequest)
            } catch let error as FetchError {
                throw error
            } catch {
                throw FetchError.transportFailed(
                    sourceID: metadata.id,
                    message: "Transport operation failed."
                )
            }

            if let error = Self.error(forHTTPStatusCode: response.statusCode, sourceID: metadata.id) {
                throw error
            }

            return response
        }

        guard let response = outcome.value else {
            let error = outcome.error ?? .transportFailed(
                sourceID: metadata.id,
                message: "Transport operation failed."
            )
            await rateLimitCoordinator.recordFailure(sourceID: metadata.id, policy: rateLimitPolicy, at: context.now())
            return failure(
                request: request,
                metadata: metadata,
                context: context,
                startedAt: startedAt,
                attempts: outcome.attempts,
                rateLimitState: rateLimitDecision.sourceRateLimitState,
                error: error
            )
        }

        await rateLimitCoordinator.recordSuccess(sourceID: metadata.id, at: context.now())

        let sourceFetchResult = SourceFetchResult(
            sourceID: metadata.id,
            requestID: request.id,
            fetchedAt: response.receivedAt,
            status: response.statusCode == 304 ? .notModified : .success,
            rawPayload: response.bodyString,
            dataReference: "fetch://\(metadata.id)/\(request.id.uuidString.lowercased())",
            responseHeaders: response.headers,
            metadata: [
                "attempts": "\(outcome.attempts)",
                "httpStatusCode": "\(response.statusCode)",
                "traceID": context.traceID
            ],
            rateLimitState: rateLimitDecision.sourceRateLimitState
        )

        return FetchExecutionResult(
            sourceID: metadata.id,
            requestID: request.id,
            traceID: context.traceID,
            startedAt: startedAt,
            finishedAt: context.now(),
            attempts: outcome.attempts,
            status: sourceFetchResult.status,
            httpResponse: response,
            sourceFetchResult: sourceFetchResult,
            rateLimitState: rateLimitDecision.sourceRateLimitState
        )
    }

    private func makeHTTPRequest(
        from sourceRequest: SourceRequest,
        metadata: SourceMetadata,
        requestPolicy: RequestPolicy,
        at date: Date
    ) throws -> HTTPRequest {
        guard requestPolicy.allowedMethods.map({ $0.uppercased() }).contains(HTTPMethod.get.rawValue) else {
            throw FetchError.invalidRequest(
                sourceID: metadata.id,
                reason: "Request policy does not allow GET."
            )
        }

        guard sourceRequest.bodyPayload == nil || requestPolicy.allowsBodyPayload else {
            throw FetchError.invalidRequest(
                sourceID: metadata.id,
                reason: "Request policy does not allow a body payload."
            )
        }

        guard !sourceRequest.resource.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw FetchError.invalidRequest(
                sourceID: metadata.id,
                reason: "Source request resource cannot be empty."
            )
        }

        guard let url = resolveURL(resource: sourceRequest.resource, metadata: metadata) else {
            throw FetchError.invalidRequest(
                sourceID: metadata.id,
                reason: "Source request resource is not a valid URL and no source homepage URL is available."
            )
        }

        return HTTPRequest(
            id: sourceRequest.id,
            url: url,
            method: .get,
            headers: sourceRequest.headers,
            queryParameters: sourceRequest.queryParameters,
            body: sourceRequest.bodyPayload?.data(using: .utf8),
            timeoutSeconds: sourceRequest.timeoutSeconds > 0 ? sourceRequest.timeoutSeconds : requestPolicy.defaultTimeoutSeconds,
            timestamp: sourceRequest.requestedAt == Date(timeIntervalSince1970: 0) ? date : sourceRequest.requestedAt
        )
    }

    private func resolveURL(resource: String, metadata: SourceMetadata) -> URL? {
        if let url = URL(string: resource), url.scheme != nil {
            return url
        }

        guard let homepageURL = metadata.homepageURL else {
            return nil
        }

        var base = homepageURL.absoluteString
        if !base.hasSuffix("/") {
            base += "/"
        }

        let trimmedResource = resource
            .split(separator: "/", omittingEmptySubsequences: true)
            .joined(separator: "/")

        return URL(string: trimmedResource, relativeTo: URL(string: base))?.absoluteURL
    }

    private func failure(
        request: SourceRequest,
        metadata: SourceMetadata,
        context: FetchExecutionContext,
        startedAt: Date,
        attempts: Int,
        rateLimitState: SourceRateLimitState? = nil,
        error: FetchError
    ) -> FetchExecutionResult {
        let sourceError = error.asSourceError()
        let sourceFetchResult = SourceFetchResult(
            sourceID: metadata.id,
            requestID: request.id,
            fetchedAt: context.now(),
            status: .failed,
            metadata: [
                "attempts": "\(attempts)",
                "traceID": context.traceID
            ],
            rateLimitState: rateLimitState,
            errors: [sourceError]
        )

        return FetchExecutionResult(
            sourceID: metadata.id,
            requestID: request.id,
            traceID: context.traceID,
            startedAt: startedAt,
            finishedAt: context.now(),
            attempts: attempts,
            status: .failed,
            sourceFetchResult: sourceFetchResult,
            rateLimitState: rateLimitState,
            error: error
        )
    }

    private static func error(forHTTPStatusCode statusCode: Int, sourceID: String) -> FetchError? {
        switch statusCode {
        case 200...299, 304:
            return nil
        case 401:
            return .unauthorized(sourceID: sourceID)
        case 403:
            return .forbidden(sourceID: sourceID)
        case 404:
            return .notFound(sourceID: sourceID)
        case 408:
            return .timeout(sourceID: sourceID)
        case 429:
            return .rateLimited(sourceID: sourceID, retryAfterSeconds: nil)
        case 500...599:
            return .serverError(sourceID: sourceID, statusCode: statusCode)
        default:
            return .transportFailed(sourceID: sourceID, message: "HTTP \(statusCode)")
        }
    }
}
