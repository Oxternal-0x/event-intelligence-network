import Foundation

public struct RawSignal: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var sourceType: SignalSourceType
    public var sourceName: String
    public var sourceURL: URL?
    public var receivedAt: Date
    public var content: String
    public var payloadReference: String?
    public var metadata: [String: String]

    public init(
        id: UUID = UUID(),
        sourceType: SignalSourceType,
        sourceName: String,
        sourceURL: URL? = nil,
        receivedAt: Date = Date(),
        content: String,
        payloadReference: String? = nil,
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.sourceType = sourceType
        self.sourceName = sourceName
        self.sourceURL = sourceURL
        self.receivedAt = receivedAt
        self.content = content
        self.payloadReference = payloadReference
        self.metadata = metadata
    }
}
