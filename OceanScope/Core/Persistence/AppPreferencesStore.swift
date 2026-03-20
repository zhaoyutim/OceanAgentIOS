import Combine
import Foundation

@MainActor
final class AppPreferencesStore: ObservableObject {
    private enum Keys {
        static let measurementSystem = "measurement_system"
        static let lastPFZLayer = "last_pfz_layer"
        static let lastMarineLayer = "last_marine_layer"
        static let selectedDate = "selected_date"
    }

    private let defaults: UserDefaults

    @Published var measurementSystem: MeasurementSystem {
        didSet {
            defaults.set(measurementSystem.rawValue, forKey: Keys.measurementSystem)
        }
    }

    @Published var lastPFZLayer: PFZLayerType {
        didSet {
            defaults.set(lastPFZLayer.rawValue, forKey: Keys.lastPFZLayer)
        }
    }

    @Published var lastMarineLayer: MarineLayerType {
        didSet {
            defaults.set(lastMarineLayer.rawValue, forKey: Keys.lastMarineLayer)
        }
    }

    @Published var selectedDate: Date {
        didSet {
            defaults.set(selectedDate.startOfDay, forKey: Keys.selectedDate)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        measurementSystem = MeasurementSystem(rawValue: defaults.string(forKey: Keys.measurementSystem) ?? "") ?? .metric
        lastPFZLayer = PFZLayerType(rawValue: defaults.string(forKey: Keys.lastPFZLayer) ?? "") ?? .pfzScore
        lastMarineLayer = MarineLayerType(rawValue: defaults.string(forKey: Keys.lastMarineLayer) ?? "") ?? .windSpeed
        selectedDate = (defaults.object(forKey: Keys.selectedDate) as? Date ?? Date.defaultPFZVisualizationDate).startOfDay
    }

    func resetRecents() {
        lastPFZLayer = .pfzScore
        lastMarineLayer = .windSpeed
        selectedDate = Date.defaultPFZVisualizationDate.startOfDay
    }
}
