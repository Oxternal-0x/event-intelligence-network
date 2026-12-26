import Foundation

public enum OutputPluginKind: String, CaseIterable, Codable, Hashable, Sendable {
    case dashboardCard = "dashboard-card"
    case report
    case alert
    case premiumBrief = "premium-brief"
    case opportunityExport = "opportunity-export"
    case apiResponse = "api-response"

    public var displayName: String {
        switch self {
        case .dashboardCard:
            "Dashboard Card"
        case .report:
            "Report"
        case .alert:
            "Alert"
        case .premiumBrief:
            "Premium Brief"
        case .opportunityExport:
            "Opportunity Export"
        case .apiResponse:
            "API Response"
        }
    }
}

public protocol OutputPlugin: EINPlugin {
    var outputKind: OutputPluginKind { get }

    func generateOutput(
        from analyses: [AnalyzedSignal],
        context: PluginExecutionContext
    ) async throws -> [OpportunityCandidate]
}
