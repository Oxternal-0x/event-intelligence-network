import Foundation

public struct RequestPolicy: Codable, Hashable, Sendable {
    public var defaultTimeoutSeconds: Double
    public var cachePolicy: SourceCachePolicy
    public var allowedMethods: Set<String>
    public var allowsBodyPayload: Bool

    public init(
        defaultTimeoutSeconds: Double = 30,
        cachePolicy: SourceCachePolicy = .useCacheIfAvailable,
        allowedMethods: Set<String> = ["GET"],
        allowsBodyPayload: Bool = false
    ) {
        self.defaultTimeoutSeconds = defaultTimeoutSeconds
        self.cachePolicy = cachePolicy
        self.allowedMethods = allowedMethods
        self.allowsBodyPayload = allowsBodyPayload
    }

    public static let readOnly = RequestPolicy()
}
