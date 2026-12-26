import Foundation

public struct SignalSourceType: RawRepresentable, Codable, Hashable, Sendable, ExpressibleByStringLiteral {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public init(stringLiteral value: String) {
        self.rawValue = value
    }

    public static let polymarket = Self("polymarket")
    public static let kalshi = Self("kalshi")
    public static let reddit = Self("reddit")
    public static let hackerNews = Self("hacker-news")
    public static let secFilings = Self("sec-filings")
    public static let jobBoard = Self("job-board")
    public static let appReviews = Self("app-reviews")
    public static let news = Self("news")
    public static let syntheticExample = Self("synthetic-example")
}

public protocol SignalSourcePlugin: EINPlugin {
    var sourceType: SignalSourceType { get }

    func fetchRawSignals(context: PluginExecutionContext) async throws -> [RawSignal]

    func normalize(
        rawSignal: RawSignal,
        context: PluginExecutionContext
    ) async throws -> NormalizedSignal
}

public extension SignalSourcePlugin {
    func runSignalPipeline(context: PluginExecutionContext) async throws -> [NormalizedSignal] {
        let rawSignals = try await fetchRawSignals(context: context)
        var normalizedSignals: [NormalizedSignal] = []
        normalizedSignals.reserveCapacity(rawSignals.count)

        for rawSignal in rawSignals {
            let normalizedSignal = try await normalize(rawSignal: rawSignal, context: context)
            normalizedSignals.append(normalizedSignal)
        }

        return normalizedSignals
    }
}
