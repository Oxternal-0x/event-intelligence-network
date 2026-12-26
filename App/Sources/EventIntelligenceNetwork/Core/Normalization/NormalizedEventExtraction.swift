import Foundation

public struct NormalizedEventExtraction: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var event: EventNode
    public var sourceField: String?
    public var confidence: Double
    public var evidenceIDs: [UUID]
    public var metadata: [String: String]

    public init(
        id: String,
        event: EventNode,
        sourceField: String? = nil,
        confidence: Double,
        evidenceIDs: [UUID] = [],
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.event = event
        self.sourceField = sourceField
        self.confidence = min(max(confidence, 0), 1)
        self.evidenceIDs = evidenceIDs
        self.metadata = metadata
    }
}
