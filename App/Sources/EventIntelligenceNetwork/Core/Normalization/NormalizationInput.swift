import Foundation

public struct NormalizationInput: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID { requestID }
    public let sourceID: String
    public let fetchResultReference: String?
    public let rawPayloadString: String?
    public let rawPayloadData: Data?
    public let contentType: String
    public let sourceSchemaVersion: SourceSchemaVersion
    public let fetchedAt: Date
    public let sourceMetadata: SourceMetadata?
    public let requestID: UUID
    public let traceID: String
    public let warnings: [String]
    public let payloadEnvelope: SourcePayloadEnvelope

    public init(
        sourceID: String,
        fetchResultReference: String? = nil,
        rawPayloadString: String? = nil,
        rawPayloadData: Data? = nil,
        contentType: String,
        sourceSchemaVersion: SourceSchemaVersion,
        fetchedAt: Date,
        sourceMetadata: SourceMetadata? = nil,
        requestID: UUID,
        traceID: String,
        warnings: [String] = [],
        payloadEnvelope: SourcePayloadEnvelope? = nil
    ) {
        let data = rawPayloadData ?? rawPayloadString.map { Data($0.utf8) }
        let size = data?.count ?? 0
        self.sourceID = sourceID
        self.fetchResultReference = fetchResultReference
        self.rawPayloadString = rawPayloadString
        self.rawPayloadData = rawPayloadData
        self.contentType = contentType
        self.sourceSchemaVersion = sourceSchemaVersion
        self.fetchedAt = fetchedAt
        self.sourceMetadata = sourceMetadata
        self.requestID = requestID
        self.traceID = traceID
        self.warnings = warnings
        self.payloadEnvelope = payloadEnvelope ?? SourcePayloadEnvelope(
            payloadID: requestID,
            sourceID: sourceID,
            contentType: contentType,
            schemaVersion: sourceSchemaVersion,
            fetchedAt: fetchedAt,
            payloadHash: data.map { SourcePayloadEnvelope.payloadHash(for: $0) },
            rawSizeBytes: size,
            sourceURL: sourceMetadata?.homepageURL,
            metadata: [:]
        )
    }

    public init(
        fetchResult: SourceFetchResult,
        sourceMetadata: SourceMetadata?,
        schemaVersion: SourceSchemaVersion,
        traceID: String
    ) {
        let contentType = fetchResult.responseHeaders.first { key, _ in
            key.lowercased() == "content-type"
        }?.value ?? "application/octet-stream"
        let rawData = fetchResult.rawPayload.map { Data($0.utf8) }

        self.init(
            sourceID: fetchResult.sourceID,
            fetchResultReference: fetchResult.dataReference,
            rawPayloadString: fetchResult.rawPayload,
            rawPayloadData: rawData,
            contentType: contentType,
            sourceSchemaVersion: schemaVersion,
            fetchedAt: fetchResult.fetchedAt,
            sourceMetadata: sourceMetadata,
            requestID: fetchResult.requestID,
            traceID: traceID,
            warnings: fetchResult.warnings,
            payloadEnvelope: SourcePayloadEnvelope(
                payloadID: fetchResult.requestID,
                sourceID: fetchResult.sourceID,
                contentType: contentType,
                schemaVersion: schemaVersion,
                fetchedAt: fetchResult.fetchedAt,
                payloadHash: rawData.map { SourcePayloadEnvelope.payloadHash(for: $0) },
                rawSizeBytes: rawData?.count ?? 0,
                sourceURL: sourceMetadata?.homepageURL,
                metadata: fetchResult.metadata
            )
        )
    }

    public var payloadDataForParsing: Data? {
        rawPayloadData ?? rawPayloadString.map { Data($0.utf8) }
    }
}
