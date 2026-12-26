import Foundation

public struct NormalizationOutput: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID { requestID }
    public let sourceID: String
    public let requestID: UUID
    public let traceID: String
    public var rawSignals: [RawSignal]
    public var normalizedSignals: [NormalizedSignal]
    public var evidenceItems: [EvidenceItem]
    public var entityExtractions: [NormalizedEntityExtraction]
    public var eventExtractions: [NormalizedEventExtraction]
    public var qualityReport: NormalizationQualityReport
    public var warnings: [String]
    public var errors: [NormalizationError]

    public var isSuccess: Bool {
        errors.isEmpty && qualityReport.parseSuccess
    }

    public init(
        sourceID: String,
        requestID: UUID,
        traceID: String,
        rawSignals: [RawSignal] = [],
        normalizedSignals: [NormalizedSignal] = [],
        evidenceItems: [EvidenceItem] = [],
        entityExtractions: [NormalizedEntityExtraction] = [],
        eventExtractions: [NormalizedEventExtraction] = [],
        qualityReport: NormalizationQualityReport,
        warnings: [String] = [],
        errors: [NormalizationError] = []
    ) {
        self.sourceID = sourceID
        self.requestID = requestID
        self.traceID = traceID
        self.rawSignals = rawSignals
        self.normalizedSignals = normalizedSignals
        self.evidenceItems = evidenceItems
        self.entityExtractions = entityExtractions
        self.eventExtractions = eventExtractions
        self.qualityReport = qualityReport
        self.warnings = warnings
        self.errors = errors
    }

    public static func failure(
        input: NormalizationInput,
        qualityReport: NormalizationQualityReport = .failed,
        warnings: [String] = [],
        errors: [NormalizationError]
    ) -> NormalizationOutput {
        NormalizationOutput(
            sourceID: input.sourceID,
            requestID: input.requestID,
            traceID: input.traceID,
            qualityReport: qualityReport,
            warnings: warnings,
            errors: errors
        )
    }
}
