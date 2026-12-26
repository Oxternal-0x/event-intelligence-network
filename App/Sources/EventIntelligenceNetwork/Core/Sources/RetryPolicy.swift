import Foundation

public enum RetryBackoffStrategy: String, Codable, Hashable, Sendable {
    case none
    case fixed
    case exponential
}

public struct RetryPolicy: Codable, Hashable, Sendable {
    public var maxAttempts: Int
    public var backoffStrategy: RetryBackoffStrategy
    public var baseDelaySeconds: Double
    public var retryableStatusCodes: Set<Int>

    public init(
        maxAttempts: Int = 1,
        backoffStrategy: RetryBackoffStrategy = .none,
        baseDelaySeconds: Double = 0,
        retryableStatusCodes: Set<Int> = []
    ) {
        self.maxAttempts = max(maxAttempts, 1)
        self.backoffStrategy = backoffStrategy
        self.baseDelaySeconds = max(baseDelaySeconds, 0)
        self.retryableStatusCodes = retryableStatusCodes
    }

    public static let none = RetryPolicy()
}
