import Foundation

public struct RetryExecutionOutcome<Value: Sendable>: Sendable {
    public let value: Value?
    public let error: FetchError?
    public let attempts: Int

    public var isSuccess: Bool {
        value != nil && error == nil
    }

    public init(value: Value?, error: FetchError?, attempts: Int) {
        self.value = value
        self.error = error
        self.attempts = attempts
    }
}

public struct RetryExecutor: Sendable {
    public init() {}

    public func execute<Value: Sendable>(
        sourceID: String,
        policy: RetryPolicy,
        context: FetchExecutionContext,
        operation: @escaping @Sendable () async throws -> Value
    ) async -> RetryExecutionOutcome<Value> {
        let maxAttempts = max(policy.maxAttempts, 1)
        var attempts = 0
        var lastError: FetchError?

        while attempts < maxAttempts {
            attempts += 1

            do {
                let value = try await operation()
                return RetryExecutionOutcome(value: value, error: nil, attempts: attempts)
            } catch let error as FetchError {
                lastError = error
            } catch {
                lastError = .transportFailed(
                    sourceID: sourceID,
                    message: "Transport operation failed."
                )
            }

            guard let lastError, attempts < maxAttempts, isRetryable(lastError, policy: policy) else {
                return RetryExecutionOutcome(value: nil, error: lastError, attempts: attempts)
            }

            let delaySeconds = delaySeconds(forFailedAttempt: attempts, policy: policy)
            if delaySeconds > 0 {
                await context.delay(delaySeconds)
            }
        }

        return RetryExecutionOutcome(
            value: nil,
            error: lastError ?? .transportFailed(sourceID: sourceID, message: "Retry execution failed."),
            attempts: attempts
        )
    }

    private func isRetryable(_ error: FetchError, policy: RetryPolicy) -> Bool {
        switch error {
        case .transportFailed, .timeout:
            return true
        case .serverError(_, let statusCode):
            if policy.retryableStatusCodes.isEmpty {
                return (500...599).contains(statusCode)
            }
            return policy.retryableStatusCodes.contains(statusCode)
        case .rateLimited:
            return true
        case .invalidRequest,
             .credentialResolutionFailed,
             .signingFailed,
             .unauthorized,
             .forbidden,
             .notFound,
             .decodingNormalizationFailed,
             .unsupported:
            return false
        }
    }

    private func delaySeconds(
        forFailedAttempt failedAttempt: Int,
        policy: RetryPolicy
    ) -> TimeInterval {
        guard policy.baseDelaySeconds > 0 else {
            return 0
        }

        switch policy.backoffStrategy {
        case .none:
            return 0
        case .fixed:
            return policy.baseDelaySeconds
        case .exponential:
            return policy.baseDelaySeconds * pow(2, Double(max(0, failedAttempt - 1)))
        }
    }
}
