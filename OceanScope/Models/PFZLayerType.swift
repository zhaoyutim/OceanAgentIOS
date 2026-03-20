import Foundation

enum PFZLayerType: String, CaseIterable, Codable, Identifiable {
    case sst
    case chlorophyll
    case seaLevelAnomaly
    case surfaceCurrent
    case salinity
    case mixedLayerDepth
    case oxygen
    case pfzScore

    var id: String { rawValue }

    var presentation: LayerPresentation {
        switch self {
        case .sst:
            return LayerPresentation(
                id: rawValue,
                title: "Sea Surface Temperature",
                subtitle: "Warm-water habitat envelope",
                symbol: "thermometer.medium",
                unit: .temperature,
                minimum: 20,
                maximum: 32,
                precision: 1,
                legend: .pfzThermal
            )
        case .chlorophyll:
            return LayerPresentation(
                id: rawValue,
                title: "Chlorophyll-a",
                subtitle: "Surface productivity proxy",
                symbol: "leaf.fill",
                unit: .chlorophyll,
                minimum: 0,
                maximum: 1.8,
                precision: 2,
                legend: .chlorophyll
            )
        case .seaLevelAnomaly:
            return LayerPresentation(
                id: rawValue,
                title: "Sea Level Anomaly / ADT",
                subtitle: "Mesoscale feature indicator",
                symbol: "water.waves",
                unit: .seaLevel,
                minimum: -20,
                maximum: 30,
                precision: 0,
                legend: .seaLevel
            )
        case .surfaceCurrent:
            return LayerPresentation(
                id: rawValue,
                title: "Surface Current",
                subtitle: "Upper ocean flow speed",
                symbol: "point.topleft.down.curvedto.point.bottomright.up.fill",
                unit: .speed,
                minimum: 0,
                maximum: 1.8,
                precision: 1,
                legend: .currentSpeed
            )
        case .salinity:
            return LayerPresentation(
                id: rawValue,
                title: "Salinity",
                subtitle: "Surface salinity structure",
                symbol: "drop.fill",
                unit: .salinity,
                minimum: 32,
                maximum: 36,
                precision: 1,
                legend: .salinity
            )
        case .mixedLayerDepth:
            return LayerPresentation(
                id: rawValue,
                title: "Mixed Layer Depth",
                subtitle: "Upper ocean layer thickness",
                symbol: "arrow.down.to.line.compact",
                unit: .depth,
                minimum: 10,
                maximum: 130,
                precision: 0,
                legend: .depth
            )
        case .oxygen:
            return LayerPresentation(
                id: rawValue,
                title: "Dissolved Oxygen",
                subtitle: "Surface oxygen availability",
                symbol: "lungs.fill",
                unit: .oxygen,
                minimum: 3,
                maximum: 7,
                precision: 1,
                legend: .oxygen
            )
        case .pfzScore:
            return LayerPresentation(
                id: rawValue,
                title: "Demo PFZ Score",
                subtitle: "Client-side suitability estimate",
                symbol: "scope",
                unit: .score,
                minimum: 0,
                maximum: 100,
                precision: 0,
                legend: .pfzScore
            )
        }
    }

    func formattedValue(_ value: Double, style: MeasurementSystem) -> String {
        UnitFormatter.string(for: value, unit: presentation.unit, style: style, precision: presentation.precision)
    }
}
