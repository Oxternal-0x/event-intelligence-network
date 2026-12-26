import Foundation

public struct PipelineRunResult: Codable, Hashable, Sendable {
    public let runID: UUID
    public let startedAt: Date
    public let completedAt: Date
    public let normalizedSignals: [NormalizedSignal]
    public let analyzedSignals: [AnalyzedSignal]
    public let opportunities: [OpportunityCandidate]
    public let stageResults: [PipelineStageResult]

    public var errors: [PipelineError] {
        stageResults.compactMap(\.error)
    }

    public var didSucceedWithoutPluginFailures: Bool {
        errors.isEmpty
    }

    public init(
        runID: UUID,
        startedAt: Date,
        completedAt: Date,
        normalizedSignals: [NormalizedSignal],
        analyzedSignals: [AnalyzedSignal],
        opportunities: [OpportunityCandidate],
        stageResults: [PipelineStageResult]
    ) {
        self.runID = runID
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.normalizedSignals = normalizedSignals
        self.analyzedSignals = analyzedSignals
        self.opportunities = opportunities
        self.stageResults = stageResults
    }
}
