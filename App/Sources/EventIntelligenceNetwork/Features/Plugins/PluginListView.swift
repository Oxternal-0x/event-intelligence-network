import SwiftUI

public struct PluginListView: View {
    public let plugins: [PluginRegistry.PluginState]
    public let errorMessage: String?
    public let onToggle: @MainActor (PluginRegistry.PluginState, Bool) -> Void

    public init(
        plugins: [PluginRegistry.PluginState],
        errorMessage: String? = nil,
        onToggle: @escaping @MainActor (PluginRegistry.PluginState, Bool) -> Void
    ) {
        self.plugins = plugins
        self.errorMessage = errorMessage
        self.onToggle = onToggle
    }

    public var body: some View {
        List {
            if let errorMessage {
                Text(errorMessage)
                    .foregroundStyle(.red)
            }

            ForEach(plugins) { plugin in
                NavigationLink(value: plugin) {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(plugin.metadata.name)
                                .font(.headline)
                            Text(plugin.metadata.description)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            HStack(spacing: 8) {
                                Text(plugin.metadata.category.displayName)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(plugin.metadata.version)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(plugin.lastRunStatus.state.displayName)
                                    .font(.caption)
                                    .foregroundStyle(statusColor(for: plugin.lastRunStatus.state))
                            }
                        }

                        Spacer(minLength: 12)

                        Toggle(
                            "Enabled",
                            isOn: Binding(
                                get: { plugin.configuration.isEnabled },
                                set: { isEnabled in
                                    onToggle(plugin, isEnabled)
                                }
                            )
                        )
                        .labelsHidden()
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func statusColor(for state: PluginRunState) -> Color {
        switch state {
        case .succeeded:
            .green
        case .failed:
            .red
        case .running:
            .orange
        case .skipped, .never:
            .secondary
        }
    }
}
