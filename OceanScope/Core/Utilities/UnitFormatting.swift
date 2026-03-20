import Foundation

enum MeasurementSystem: String, CaseIterable, Codable, Identifiable {
    case metric
    case nautical

    var id: String { rawValue }
    var title: String { self == .metric ? "Metric" : "Nautical" }
}

enum LayerUnitKind: String, Codable, Hashable {
    case temperature
    case chlorophyll
    case seaLevel
    case speed
    case salinity
    case depth
    case oxygen
    case score
    case pressure
    case precipitation
    case angle
    case period
    case none
}

enum UnitFormatter {
    static func string(
        for value: Double,
        unit: LayerUnitKind,
        style: MeasurementSystem,
        precision: Int
    ) -> String {
        switch unit {
        case .temperature:
            return format(value, suffix: "°C", precision: precision)
        case .chlorophyll:
            return format(value, suffix: "mg/m³", precision: precision)
        case .seaLevel:
            return format(value, suffix: "cm", precision: precision)
        case .speed:
            if style == .nautical {
                return format(value * 1.94384, suffix: "kt", precision: precision)
            }
            return format(value, suffix: "m/s", precision: precision)
        case .salinity:
            return format(value, suffix: "PSU", precision: precision)
        case .depth:
            if style == .nautical {
                return format(value * 3.28084, suffix: "ft", precision: precision)
            }
            return format(value, suffix: "m", precision: precision)
        case .oxygen:
            return format(value, suffix: "mg/L", precision: precision)
        case .score:
            return format(value, suffix: "/100", precision: 0)
        case .pressure:
            return format(value, suffix: "hPa", precision: 0)
        case .precipitation:
            if style == .nautical {
                return format(value / 25.4, suffix: "in", precision: precision)
            }
            return format(value, suffix: "mm", precision: precision)
        case .angle:
            return format(value, suffix: "°", precision: 0)
        case .period:
            return format(value, suffix: "s", precision: precision)
        case .none:
            return format(value, suffix: "", precision: precision)
        }
    }

    private static func format(_ value: Double, suffix: String, precision: Int) -> String {
        String(format: "%.\(precision)f%@", value, suffix.isEmpty ? "" : " \(suffix)")
    }
}
