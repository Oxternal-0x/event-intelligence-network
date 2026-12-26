import Foundation

public struct ExampleAnalysisPlugin: AnalysisPlugin {
    public let metadata = PluginMetadata(
        id: "ein.example.analysis.signal-quality",
        name: "Example Signal Quality Analysis",
        description: "Scores normalized signals by reliability, recency, relevance, evidence strength, and novelty.",
        version: "0.1.0",
        category: .analysis,
        permissions: [],
        defaultEnabled: true,
        author: "Event Intelligence Network"
    )

    public init() {}

    public func analyze(
        signals: [NormalizedSignal],
        context: PluginExecutionContext
    ) async throws -> [AnalyzedSignal] {
        signals.map { signal in
            let qualityScore = SignalQualityScore(
                sourceReliability: signal.source.lowercased().contains("synthetic") ? 0.62 : 0.80,
                recency: recencyScore(for: signal.timestamp, now: context.now),
                marketRelevance: MarketRelevanceScore(value: signal.marketCategory == .regulation ? 0.82 : 0.65),
                evidenceStrength: EvidenceStrengthScore.score(evidence: signal.evidence),
                novelty: NoveltyScore(value: signal.tags.contains("ai-policy") ? 0.78 : 0.55)
            )
            let score = qualityScore.legacySignalScore

            let evidence = EvidenceItem(
                kind: .modelOutput,
                title: "Heuristic signal quality score",
                detail: "Overall score \(String(format: "%.2f", score.overall)) from rule-based local scoring.",
                source: metadata.name,
                capturedAt: context.now,
                confidence: score.overall
            )

            return AnalyzedSignal(
                signal: signal,
                score: score,
                evidence: signal.evidence + [evidence],
                notes: [
                    "Local heuristic analysis only.",
                    "No network, API key, or external model required."
                ],
                analyzedAt: context.now
            )
        }
    }

    private func recencyScore(for timestamp: Date, now: Date) -> Double {
        let age = max(now.timeIntervalSince(timestamp), 0)
        let day: TimeInterval = 60 * 60 * 24

        switch age {
        case 0..<day:
            return 0.95
        case day..<(day * 7):
            return 0.75
        case (day * 7)..<(day * 30):
            return 0.45
        default:
            return 0.20
        }
    }
}
