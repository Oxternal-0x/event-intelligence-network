import Combine
import Foundation

public typealias DashboardHackerNewsRefresh = () async throws -> [HackerNewsOpportunityEvaluation]

@MainActor
public final class DashboardViewModel: ObservableObject {
    @Published public private(set) var opportunities: [DashboardOpportunityViewModel]
    @Published public private(set) var isLoading: Bool
    @Published public private(set) var errorMessage: String?

    private let loadHackerNews: DashboardHackerNewsRefresh

    public init(
        opportunities: [DashboardOpportunityViewModel] = [],
        refreshHackerNews: @escaping DashboardHackerNewsRefresh = {
            try await HackerNewsLiveEvaluationRunner().run()
        }
    ) {
        self.opportunities = opportunities
        self.isLoading = false
        self.errorMessage = nil
        self.loadHackerNews = refreshHackerNews
    }

    public static func demo(
        now: Date = Date(),
        refreshHackerNews: @escaping DashboardHackerNewsRefresh = {
            try await HackerNewsLiveEvaluationRunner().run()
        }
    ) -> DashboardViewModel {
        DashboardViewModel(
            opportunities: DashboardOpportunityViewModel.demo(now: now),
            refreshHackerNews: refreshHackerNews
        )
    }

    public var isEmpty: Bool {
        opportunities.isEmpty
    }

    public func refreshHackerNews() async {
        guard !isLoading else {
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let evaluations = try await loadHackerNews()
            opportunities = evaluations.map(DashboardOpportunityViewModel.init(evaluation:))
        } catch {
            errorMessage = userReadableErrorMessage(for: error)
        }
    }

    private func userReadableErrorMessage(for error: Error) -> String {
        if let urlError = error as? URLError, urlError.code == .notConnectedToInternet {
            return "Could not refresh Hacker News opportunities. The Internet connection appears to be offline."
        }
        return "Could not refresh Hacker News opportunities. \(error.localizedDescription)"
    }
}
