import SwiftUI

public struct DashboardView: View {
    @StateObject private var viewModel: DashboardViewModel

    @MainActor
    public init(viewModel: DashboardViewModel = DashboardViewModel.demo()) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    @MainActor
    public init(opportunities: [OpportunityCandidate]) {
        _viewModel = StateObject(wrappedValue: DashboardViewModel(
            opportunities: opportunities.map(DashboardOpportunityViewModel.init(candidate:))
        ))
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                if let errorMessage = viewModel.errorMessage {
                    errorBanner(errorMessage)
                }

                if viewModel.isLoading {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Refreshing Hacker News opportunities...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if viewModel.opportunities.isEmpty {
                    ContentUnavailableView(
                        "No Opportunities Yet",
                        systemImage: "chart.line.uptrend.xyaxis",
                        description: Text("Use Refresh HN to fetch the latest top stories and score opportunity candidates.")
                    )
                    .frame(maxWidth: .infinity, minHeight: 220)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.opportunities) { opportunity in
                            OpportunityCardView(opportunity: opportunity)
                        }
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 980, alignment: .leading)
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Opportunity Dashboard")
                    .font(.title2)
                    .fontWeight(.semibold)
                Text("Inspect Hacker News signals as commercial opportunity candidates. Refresh is manual and user-triggered.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            Button {
                Task {
                    await viewModel.refreshHackerNews()
                }
            } label: {
                Label(viewModel.isLoading ? "Refreshing" : "Refresh HN", systemImage: "arrow.clockwise")
            }
            .disabled(viewModel.isLoading)
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("dashboard.refreshHackerNewsButton")
        }
    }

    private func errorBanner(_ message: String) -> some View {
        Text(message)
            .font(.subheadline)
            .foregroundStyle(.red)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
    }
}
