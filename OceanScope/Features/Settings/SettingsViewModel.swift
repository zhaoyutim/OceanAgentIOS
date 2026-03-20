import Combine
import Foundation

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var measurementSystem: MeasurementSystem {
        didSet { preferences.measurementSystem = measurementSystem }
    }

    private let preferences: AppPreferencesStore
    let configuration: AppConfiguration

    init(preferences: AppPreferencesStore, configuration: AppConfiguration) {
        self.preferences = preferences
        self.configuration = configuration
        measurementSystem = preferences.measurementSystem
    }

    var selectedDateLabel: String {
        preferences.selectedDate.dashboardDateString
    }

    var lastPFZLayerTitle: String {
        preferences.lastPFZLayer.presentation.title
    }

    var lastMarineLayerTitle: String {
        preferences.lastMarineLayer.presentation.title
    }

    func resetRecents() {
        preferences.resetRecents()
    }
}
