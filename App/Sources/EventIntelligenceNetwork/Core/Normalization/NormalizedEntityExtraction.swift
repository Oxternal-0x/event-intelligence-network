import Foundation

public struct NormalizedEntityExtraction: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var entity: EntityNode
    public var sourceField: String?
    public var confidence: Double
    public var evidenceIDs: [UUID]
    public var metadata: [String: String]

    public init(
        id: String,
        entity: EntityNode,
        sourceField: String? = nil,
        confidence: Double,
        evidenceIDs: [UUID] = [],
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.entity = entity
        self.sourceField = sourceField
        self.confidence = min(max(confidence, 0), 1)
        self.evidenceIDs = evidenceIDs
        self.metadata = metadata
    }
}
