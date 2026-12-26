import SwiftUI

public struct PluginSettingsView: View {
    private let registry: PluginRegistry
    @State private var plugins: [PluginRegistry.PluginState] = []
    @State private var errorMessage: String?

    public init(registry: PluginRegistry) {
        self.registry = registry
    }

    public var body: some View {
        NavigationStack {
            PluginListView(
                plugins: plugins,
                errorMessage: errorMessage,
                onToggle: { plugin, isEnabled in
                    Task {
                        await setEnabled(pluginID: plugin.id, isEnabled: isEnabled)
                    }
                }
            )
            .navigationTitle("Plugins")
            .toolbar {
                Button {
                    Task {
                        await loadPlugins()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .help("Refresh")
            }
            .navigationDestination(for: PluginRegistry.PluginState.self) { plugin in
                PluginDetailView(plugin: plugin)
            }
        }
        .task {
            await loadPlugins()
        }
    }

    @MainActor
    private func loadPlugins() async {
        plugins = await registry.listPlugins()
        errorMessage = nil
    }

    @MainActor
    private func setEnabled(pluginID: String, isEnabled: Bool) async {
        do {
            try await registry.setPluginEnabled(id: pluginID, isEnabled: isEnabled)
            plugins = await registry.listPlugins()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
