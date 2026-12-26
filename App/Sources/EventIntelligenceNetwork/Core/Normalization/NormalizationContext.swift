import Foundation

public struct NormalizationContext: Codable, Hashable, Sendable {
    public var traceID: String
    public var runTimestamp: Date
    public var strictMode: Bool
    public var maximumPayloadSizeBytes: Int
    public var allowedSchemaVersions: [SourceSchemaVersion]
    public var sourceMetadata: SourceMetadata?
    public var deterministicMode: Bool

    public init(
        traceID: String = UUID().uuidString,
        runTimestamp: Date = Date(),
        strictMode: Bool = false,
        maximumPayloadSizeBytes: Int = 1_000_000,
        allowedSchemaVersions: [SourceSchemaVersion] = [],
        sourceMetadata: SourceMetadata? = nil,
        deterministicMode: Bool = false
    ) {
        self.traceID = traceID
        self.runTimestamp = runTimestamp
        self.strictMode = strictMode
        self.maximumPayloadSizeBytes = max(maximumPayloadSizeBytes, 0)
        self.allowedSchemaVersions = allowedSchemaVersions.sorted()
        self.sourceMetadata = sourceMetadata
        self.deterministicMode = deterministicMode
    }

    public func allows(schemaVersion: SourceSchemaVersion) -> Bool {
        allowedSchemaVersions.isEmpty || allowedSchemaVersions.contains(schemaVersion)
    }
}
