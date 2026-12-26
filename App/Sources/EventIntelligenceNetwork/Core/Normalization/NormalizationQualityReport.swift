import Foundation

public struct NormalizationQualityReport: Codable, Hashable, Sendable {
    public var parseSuccess: Bool
    public var schemaMatchConfidence: Double
    public var missingFieldCount: Int
    public var malformedFieldCount: Int
    public var evidenceCompleteness: Double
    public var entityExtractionConfidence: Double
    public var eventExtractionConfidence: Double
    public var overallConfidence: Double

    public init(
        parseSuccess: Bool,
        schemaMatchConfidence: Double,
        missingFieldCount: Int,
        malformedFieldCount: Int,
        evidenceCompleteness: Double,
        entityExtractionConfidence: Double,
        eventExtractionConfidence: Double,
        overallConfidence: Double? = nil
    ) {
        self.parseSuccess = parseSuccess
        self.schemaMatchConfidence = Self.clamp(schemaMatchConfidence)
        self.missingFieldCount = max(missingFieldCount, 0)
        self.malformedFieldCount = max(malformedFieldCount, 0)
        self.evidenceCompleteness = Self.clamp(evidenceCompleteness)
        self.entityExtractionConfidence = Self.clamp(entityExtractionConfidence)
        self.eventExtractionConfidence = Self.clamp(eventExtractionConfidence)

        if let overallConfidence {
            self.overallConfidence = Self.clamp(overallConfidence)
        } else {
            let base = (
                self.schemaMatchConfidence
                + self.evidenceCompleteness
                + self.entityExtractionConfidence
                + self.eventExtractionConfidence
            ) / 4
            let parseFactor = parseSuccess ? 1.0 : 0.0
            let fieldPenalty = max(0, 1 - (Double(self.missingFieldCount + self.malformedFieldCount) * 0.1))
            self.overallConfidence = Self.clamp(base * parseFactor * fieldPenalty)
        }
    }

    public static let failed = NormalizationQualityReport(
        parseSuccess: false,
        schemaMatchConfidence: 0,
        missingFieldCount: 0,
        malformedFieldCount: 0,
        evidenceCompleteness: 0,
        entityExtractionConfidence: 0,
        eventExtractionConfidence: 0,
        overallConfidence: 0
    )

    private static func clamp(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}
