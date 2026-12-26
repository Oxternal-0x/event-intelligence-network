import Foundation

public enum EvidenceKind: String, CaseIterable, Codable, Hashable, Sendable {
    case source
    case quote
    case dataset
    case marketData = "market-data"
    case document
    case modelOutput = "model-output"
    case userReport = "user-report"
}

public struct EvidenceItem: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var kind: EvidenceKind
    public var title: String
    public var detail: String
    public var url: URL?
    public var source: String
    public var capturedAt: Date
    public var confidence: Double

    public init(
        id: UUID = UUID(),
        kind: EvidenceKind,
        title: String,
        detail: String,
        url: URL? = nil,
        source: String,
        capturedAt: Date = Date(),
        confidence: Double
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.detail = detail
        self.url = url
        self.source = source
        self.capturedAt = capturedAt
        self.confidence = min(max(confidence, 0), 1)
    }
}
