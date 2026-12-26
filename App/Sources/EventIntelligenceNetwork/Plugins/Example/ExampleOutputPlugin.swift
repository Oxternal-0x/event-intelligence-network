import Foundation

public struct ExampleOutputPlugin: OutputPlugin {
    public let metadata = PluginMetadata(
        id: "ein.example.output.opportunity-candidate",
        name: "Example Opportunity Candidate Output",
        description: "Turns analyzed intelligence signals into opportunity candidates.",
        version: "0.1.0",
        category: .output,
        permissions: [],
        defaultEnabled: true,
        author: "Event Intelligence Network"
    )

    public let outputKind: OutputPluginKind = .dashboardCard

    public init() {}

    public func generateOutput(
        from analyses: [AnalyzedSignal],
        context: PluginExecutionContext
    ) async throws -> [OpportunityCandidate] {
        analyses
            .filter { $0.score.overall >= 0.50 }
            .map { analysis in
                OpportunityCandidate(
                    title: "AI regulation intelligence brief",
                    thesis: "Rising prediction-market attention around AI regulation can support a paid monitoring brief for policy-sensitive operators, funds, and founders.",
                    category: analysis.signal.marketCategory,
                    estimatedValue: nil,
                    confidenceScore: analysis.score.overall,
                    evidence: analysis.evidence,
                    relatedSignalIDs: [analysis.signal.id],
                    monetizationAngle: "Premium event briefing and dashboard module for AI policy risk.",
                    urgency: analysis.score.overall >= 0.75 ? .high : .medium,
                    riskLevel: .medium,
                    createdAt: context.now
                )
            }
    }
}
