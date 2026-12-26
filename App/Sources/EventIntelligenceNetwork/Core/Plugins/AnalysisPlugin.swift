import Foundation

public struct AnalyzedSignal: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public let signal: NormalizedSignal
    public let score: SignalScore
    public let evidence: [EvidenceItem]
    public let notes: [String]
    public let analyzedAt: Date

    public init(
        id: UUID = UUID(),
        signal: NormalizedSignal,
        score: SignalScore,
        evidence: [EvidenceItem] = [],
        notes: [String] = [],
        analyzedAt: Date = Date()
    ) {
        self.id = id
        self.signal = signal
        self.score = score
        self.evidence = evidence
        self.notes = notes
        self.analyzedAt = analyzedAt
    }
}

public protocol AnalysisPlugin: EINPlugin {
    func analyze(
        signals: [NormalizedSignal],
        context: PluginExecutionContext
    ) async throws -> [AnalyzedSignal]
}
