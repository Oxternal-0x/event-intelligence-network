import Foundation

public enum MarketCategory: String, CaseIterable, Codable, Hashable, Sendable {
    case predictionMarkets = "prediction-markets"
    case finance
    case startups
    case enterpriseSoftware = "enterprise-software"
    case customerComplaints = "customer-complaints"
    case marketDislocations = "market-dislocations"
    case news
    case productDemand = "product-demand"
    case regulation
    case unknown

    public var displayName: String {
        switch self {
        case .predictionMarkets:
            "Prediction Markets"
        case .finance:
            "Finance"
        case .startups:
            "Startups"
        case .enterpriseSoftware:
            "Enterprise Software"
        case .customerComplaints:
            "Customer Complaints"
        case .marketDislocations:
            "Market Dislocations"
        case .news:
            "News"
        case .productDemand:
            "Product Demand"
        case .regulation:
            "Regulation"
        case .unknown:
            "Unknown"
        }
    }
}

public enum SignalSentiment: String, CaseIterable, Codable, Hashable, Sendable {
    case positive
    case neutral
    case negative
    case mixed
    case unknown
}

public struct NormalizedSignal: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var rawSignalID: UUID?
    public var title: String
    public var summary: String
    public var source: String
    public var sourceURL: URL?
    public var timestamp: Date
    public var entities: [String]
    public var marketCategory: MarketCategory
    public var sentiment: SignalSentiment
    public var confidenceScore: Double
    public var evidence: [EvidenceItem]
    public var tags: [String]
    public var rawPayloadReference: String?

    public init(
        id: UUID = UUID(),
        rawSignalID: UUID? = nil,
        title: String,
        summary: String,
        source: String,
        sourceURL: URL? = nil,
        timestamp: Date = Date(),
        entities: [String] = [],
        marketCategory: MarketCategory,
        sentiment: SignalSentiment = .unknown,
        confidenceScore: Double,
        evidence: [EvidenceItem] = [],
        tags: [String] = [],
        rawPayloadReference: String? = nil
    ) {
        self.id = id
        self.rawSignalID = rawSignalID
        self.title = title
        self.summary = summary
        self.source = source
        self.sourceURL = sourceURL
        self.timestamp = timestamp
        self.entities = entities
        self.marketCategory = marketCategory
        self.sentiment = sentiment
        self.confidenceScore = min(max(confidenceScore, 0), 1)
        self.evidence = evidence
        self.tags = tags
        self.rawPayloadReference = rawPayloadReference
    }
}
