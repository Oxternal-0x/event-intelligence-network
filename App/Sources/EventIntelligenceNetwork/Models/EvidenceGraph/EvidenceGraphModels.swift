import Foundation

public enum EntityKind: String, Codable, Hashable, Sendable {
    case person
    case organization
    case product
    case market
    case location
    case regulation
    case technology
    case unknown
}

public struct EntityNode: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var kind: EntityKind
    public var aliases: [String]
    public var metadata: [String: String]

    public init(
        id: String,
        name: String,
        kind: EntityKind,
        aliases: [String] = [],
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.aliases = aliases
        self.metadata = metadata
    }
}

public struct EventNode: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var title: String
    public var category: MarketCategory
    public var timestamp: Date
    public var summary: String
    public var metadata: [String: String]

    public init(
        id: String,
        title: String,
        category: MarketCategory,
        timestamp: Date,
        summary: String,
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.timestamp = timestamp
        self.summary = summary
        self.metadata = metadata
    }
}

public struct SourceNode: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var sourceType: SignalSourceType
    public var url: URL?
    public var reliabilityScore: Double
    public var metadata: [String: String]

    public init(
        id: String,
        name: String,
        sourceType: SignalSourceType,
        url: URL? = nil,
        reliabilityScore: Double,
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.name = name
        self.sourceType = sourceType
        self.url = url
        self.reliabilityScore = min(max(reliabilityScore, 0), 1)
        self.metadata = metadata
    }
}

public enum EvidenceEdgeKind: String, Codable, Hashable, Sendable {
    case mentionedIn = "mentioned-in"
    case supports
    case contradicts
    case derivedFrom = "derived-from"
    case relatedTo = "related-to"
}

public struct EvidenceEdge: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var fromNodeID: String
    public var toNodeID: String
    public var kind: EvidenceEdgeKind
    public var evidenceItemID: UUID?
    public var confidence: Double
    public var metadata: [String: String]

    public init(
        id: String,
        fromNodeID: String,
        toNodeID: String,
        kind: EvidenceEdgeKind,
        evidenceItemID: UUID? = nil,
        confidence: Double,
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.fromNodeID = fromNodeID
        self.toNodeID = toNodeID
        self.kind = kind
        self.evidenceItemID = evidenceItemID
        self.confidence = min(max(confidence, 0), 1)
        self.metadata = metadata
    }
}

public enum SignalRelationshipKind: String, Codable, Hashable, Sendable {
    case duplicate
    case supports
    case contradicts
    case leads
    case lags
    case correlated
    case sameEntity = "same-entity"
    case sameEvent = "same-event"
}

public struct SignalRelationship: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var sourceSignalID: UUID
    public var targetSignalID: UUID
    public var kind: SignalRelationshipKind
    public var confidence: Double
    public var evidenceIDs: [UUID]
    public var metadata: [String: String]

    public init(
        id: String,
        sourceSignalID: UUID,
        targetSignalID: UUID,
        kind: SignalRelationshipKind,
        confidence: Double,
        evidenceIDs: [UUID] = [],
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.sourceSignalID = sourceSignalID
        self.targetSignalID = targetSignalID
        self.kind = kind
        self.confidence = min(max(confidence, 0), 1)
        self.evidenceIDs = evidenceIDs
        self.metadata = metadata
    }
}
