import Foundation

public struct RateLimitPolicy: Codable, Hashable, Sendable {
    public var maxRequests: Int?
    public var windowSeconds: Int?
    public var burstLimit: Int?
    public var cooldownSeconds: Int?

    public init(
        maxRequests: Int? = nil,
        windowSeconds: Int? = nil,
        burstLimit: Int? = nil,
        cooldownSeconds: Int? = nil
    ) {
        self.maxRequests = maxRequests
        self.windowSeconds = windowSeconds
        self.burstLimit = burstLimit
        self.cooldownSeconds = cooldownSeconds
    }

    public static let unlimited = RateLimitPolicy()
}
