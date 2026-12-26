import SwiftUI

public struct PluginDetailView: View {
    public let plugin: PluginRegistry.PluginState

    public init(plugin: PluginRegistry.PluginState) {
        self.plugin = plugin
    }

    public var body: some View {
        Form {
            Section("Overview") {
                LabeledContent("Name", value: plugin.metadata.name)
                LabeledContent("Description", value: plugin.metadata.description)
                LabeledContent("Version", value: plugin.metadata.version)
                LabeledContent("Category", value: plugin.metadata.category.displayName)
                LabeledContent("Status", value: plugin.configuration.isEnabled ? "Enabled" : "Disabled")
            }

            Section("Permissions") {
                if plugin.metadata.permissions.isEmpty {
                    Text("None")
                        .foregroundStyle(.secondary)
                } else {
                    FlowLayout(spacing: 8) {
                        ForEach(plugin.metadata.permissions.sorted { $0.rawValue < $1.rawValue }, id: \.self) { permission in
                            Text(permission.displayName)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 6))
                        }
                    }
                }
            }

            Section("Last Run") {
                LabeledContent("State", value: plugin.lastRunStatus.state.displayName)
                if let message = plugin.lastRunStatus.message {
                    LabeledContent("Message", value: message)
                }
                if let startedAt = plugin.lastRunStatus.startedAt {
                    LabeledContent("Started", value: startedAt.formatted(date: .abbreviated, time: .standard))
                }
                if let completedAt = plugin.lastRunStatus.completedAt {
                    LabeledContent("Completed", value: completedAt.formatted(date: .abbreviated, time: .standard))
                }
            }
        }
        .navigationTitle(plugin.metadata.name)
    }
}

private struct FlowLayout<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: Content

    init(spacing: CGFloat, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        HStack(spacing: spacing) {
            content
        }
    }
}
