import Foundation

public struct SourcePayloadEnvelope: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID { payloadID }
    public let payloadID: UUID
    public var sourceID: String
    public var contentType: String
    public var schemaVersion: SourceSchemaVersion
    public var fetchedAt: Date
    public var payloadHash: String?
    public var rawSizeBytes: Int
    public var sourceURL: URL?
    public var metadata: [String: String]

    public init(
        payloadID: UUID,
        sourceID: String,
        contentType: String,
        schemaVersion: SourceSchemaVersion,
        fetchedAt: Date,
        payloadHash: String? = nil,
        rawSizeBytes: Int,
        sourceURL: URL? = nil,
        metadata: [String: String] = [:]
    ) {
        self.payloadID = payloadID
        self.sourceID = sourceID
        self.contentType = contentType
        self.schemaVersion = schemaVersion
        self.fetchedAt = fetchedAt
        self.payloadHash = payloadHash
        self.rawSizeBytes = max(rawSizeBytes, 0)
        self.sourceURL = sourceURL
        self.metadata = metadata
    }

    public static func payloadHash(for data: Data) -> String {
        var hash: UInt64 = 14_695_981_039_346_656_037
        let prime: UInt64 = 1_099_511_628_211

        for byte in data {
            hash ^= UInt64(byte)
            hash &*= prime
        }

        return String(format: "%016llx", hash)
    }
}

extension SourcePayloadEnvelope: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String {
        "SourcePayloadEnvelope(payloadID: \(payloadID), sourceID: \(sourceID), contentType: \(contentType), schemaVersion: \(schemaVersion.rawLabel), fetchedAt: \(fetchedAt), payloadHash: \(payloadHash ?? "none"), rawSizeBytes: \(rawSizeBytes), sourceURL: \(sourceURL?.absoluteString ?? "none"), metadataKeys: \(metadata.keys.sorted()))"
    }

    public var debugDescription: String {
        description
    }
}
