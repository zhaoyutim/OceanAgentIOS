import Foundation

enum StormCategory: String, Codable, CaseIterable, Hashable {
    case tropicalDepression
    case tropicalStorm
    case severeTropicalStorm
    case typhoon

    var title: String {
        switch self {
        case .tropicalDepression:
            "Tropical Depression"
        case .tropicalStorm:
            "Tropical Storm"
        case .severeTropicalStorm:
            "Severe Tropical Storm"
        case .typhoon:
            "Typhoon"
        }
    }
}

struct StormSummary: Codable, Identifiable, Hashable {
    let id: UUID
    let name: String
    let category: StormCategory
    let latitude: Double
    let longitude: Double
    let maxWindKnots: Double
    let movement: String
    let distanceFromFocusNM: Double

    var coordinateLabel: String {
        String(format: "%.1f°, %.1f°", latitude, longitude)
    }
}
