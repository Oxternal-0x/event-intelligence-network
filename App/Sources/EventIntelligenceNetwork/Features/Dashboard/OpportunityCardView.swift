import SwiftUI

public struct OpportunityCardView: View {
    public let opportunity: DashboardOpportunityViewModel

    public init(opportunity: DashboardOpportunityViewModel) {
        self.opportunity = opportunity
    }

    public init(candidate: OpportunityCandidate) {
        self.opportunity = DashboardOpportunityViewModel(candidate: candidate)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            section("Commercial Read") {
                HStack(spacing: 8) {
                    metric("Category", opportunity.commercialCategoryLabel)
                    metric("Buyer Intent", opportunity.buyerIntentLabel)
                    metric("Monetization", opportunity.monetizationAngleLabel)
                }
            }

            section("Thesis") {
                Text(opportunity.thesis)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            section("Evidence") {
                VStack(alignment: .leading, spacing: 8) {
                    sourceRow
                    HStack(spacing: 8) {
                        metric("Evidence", "\(opportunity.evidenceCount)")
                        metric("Cap", opportunity.confidenceCapLabel)
                    }
                    termsRow(label: "Matched relevance", terms: opportunity.matchedRelevanceTermsLabel)
                    termsRow(label: "Matched pain", terms: opportunity.matchedPainTermsLabel)

                    if !opportunity.shortQualityNotes.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(opportunity.shortQualityNotes, id: \.self) { note in
                                Text(note)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(.quaternary, lineWidth: 1)
        )
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(opportunity.title)
                    .font(.headline)
                    .lineLimit(3)

                Text(opportunity.sourceTitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 12)

            VStack(alignment: .trailing, spacing: 6) {
                Text(opportunity.confidenceLabel)
                    .font(.subheadline.monospacedDigit())
                    .fontWeight(.semibold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 6))
                    .accessibilityLabel("Confidence \(opportunity.confidenceLabel)")

                HStack(spacing: 6) {
                    badge(opportunity.urgency.rawValue.capitalized)
                    badge("Risk \(opportunity.risk.rawValue.capitalized)")
                }
            }
        }
    }

    @ViewBuilder
    private var sourceRow: some View {
        if let sourceURL = opportunity.sourceURL {
            Link(destination: sourceURL) {
                Label(opportunity.sourceTitle, systemImage: "link")
                    .font(.caption)
                    .lineLimit(2)
            }
        } else {
            Text(opportunity.sourceTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            content()
        }
    }

    private func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func termsRow(label: String, terms: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(width: 112, alignment: .leading)
            Text(terms)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func badge(_ value: String) -> some View {
        Text(value)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))
    }
}
