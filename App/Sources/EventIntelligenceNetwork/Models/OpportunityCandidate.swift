import Foundation

public enum OpportunityUrgency: String, CaseIterable, Codable, Hashable, Sendable {
    case low
    case medium
    case high
    case immediate
}

public enum OpportunityRiskLevel: String, CaseIterable, Codable, Hashable, Sendable {
    case low
    case medium
    case high
    case unknown
}

public struct OpportunityCandidate: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var title: String
    public var thesis: String
    public var category: MarketCategory
    public var estimatedValue: Double?
    public var confidenceScore: Double
    public var evidence: [EvidenceItem]
    public var relatedSignalIDs: [UUID]
    public var monetizationAngle: String
    public var urgency: OpportunityUrgency
    public var riskLevel: OpportunityRiskLevel
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        title: String,
        thesis: String,
        category: MarketCategory,
        estimatedValue: Double? = nil,
        confidenceScore: Double,
        evidence: [EvidenceItem] = [],
        relatedSignalIDs: [UUID] = [],
        monetizationAngle: String,
        urgency: OpportunityUrgency,
        riskLevel: OpportunityRiskLevel,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.thesis = thesis
        self.category = category
        self.estimatedValue = estimatedValue
        self.confidenceScore = min(max(confidenceScore, 0), 1)
        self.evidence = evidence
        self.relatedSignalIDs = relatedSignalIDs
        self.monetizationAngle = monetizationAngle
        self.urgency = urgency
        self.riskLevel = riskLevel
        self.createdAt = createdAt
    }
}
