import Foundation

public struct FetchExecutionResult: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID { requestID }
    public let sourceID: String
    public let requestID: UUID
    public let traceID: String
    public let startedAt: Date
    public let finishedAt: Date
    public let attempts: Int
    public let status: SourceFetchStatus
    public let httpResponse: HTTPResponse?
    public let sourceFetchResult: SourceFetchResult?
    public let rateLimitState: SourceRateLimitState?
    public let error: FetchError?

    public var isSuccess: Bool {
        status == .success && error == nil
    }

    public init(
        sourceID: String,
        requestID: UUID,
        traceID: String,
        startedAt: Date,
        finishedAt: Date,
        attempts: Int,
        status: SourceFetchStatus,
        httpResponse: HTTPResponse? = nil,
        sourceFetchResult: SourceFetchResult? = nil,
        rateLimitState: SourceRateLimitState? = nil,
        error: FetchError? = nil
    ) {
        self.sourceID = sourceID
        self.requestID = requestID
        self.traceID = traceID
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.attempts = attempts
        self.status = status
        self.httpResponse = httpResponse
        self.sourceFetchResult = sourceFetchResult
        self.rateLimitState = rateLimitState
        self.error = error
    }
}

extension FetchExecutionResult: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String {
        "FetchExecutionResult(sourceID: \(sourceID), requestID: \(requestID), traceID: \(traceID), attempts: \(attempts), status: \(status.rawValue), httpStatus: \(httpResponse?.statusCode.description ?? "none"), error: \(error?.description ?? "none"))"
    }

    public var debugDescription: String {
        description
    }
}
