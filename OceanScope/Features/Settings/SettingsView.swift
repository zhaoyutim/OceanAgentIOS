import SwiftUI

struct SettingsView: View {
    @ObservedObject var container: AppContainer
    @StateObject private var viewModel: SettingsViewModel

    init(container: AppContainer) {
        self.container = container
        _viewModel = StateObject(
            wrappedValue: SettingsViewModel(
                preferences: container.preferences,
                configuration: container.configuration
            )
        )
    }

    var body: some View {
        ZStack {
            ScreenBackground()

            Form {
                Section("Units") {
                    Picker("Display Style", selection: $viewModel.measurementSystem) {
                        ForEach(MeasurementSystem.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Data Mode") {
                    LabeledContent("Backend", value: viewModel.configuration.serviceBackend.rawValue.uppercased())
                    LabeledContent("API Base URL", value: viewModel.configuration.api.baseURL.absoluteString)
                    Text("OceanScope is configured for the local OceanAgent FastAPI server by default. Preview builds still use bundled mock providers.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Recent Context") {
                    LabeledContent("Selected Date", value: viewModel.selectedDateLabel)
                    LabeledContent("PFZ Layer", value: viewModel.lastPFZLayerTitle)
                    LabeledContent("Navigation Layer", value: viewModel.lastMarineLayerTitle)

                    Button("Reset Recent Selections") {
                        viewModel.resetRecents()
                    }
                }

                Section("Screens") {
                    NavigationLink("Favorites") {
                        FavoritesView(container: container)
                    }
                    NavigationLink("About & Data Sources") {
                        AboutView()
                    }
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Settings")
    }
}

#Preview {
    PreviewScaffold {
        NavigationStack {
            SettingsView(container: AppContainer.makePreview())
        }
    }
}
