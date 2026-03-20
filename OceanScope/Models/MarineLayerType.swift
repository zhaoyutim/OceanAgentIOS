import Foundation

enum MarineLayerType: String, CaseIterable, Codable, Identifiable {
    case windSpeed
    case windDirection
    case gust
    case waveHeight
    case waveDirection
    case wavePeriod
    case seaCurrent
    case pressure
    case precipitation
    case navigationRisk

    var id: String { rawValue }

    var presentation: LayerPresentation {
        switch self {
        case .windSpeed:
            return LayerPresentation(
                id: rawValue,
                title: "Wind Speed",
                subtitle: "Sustained surface wind",
                symbol: "wind",
                unit: .speed,
                minimum: 0,
                maximum: 22,
                precision: 1,
                legend: .wind
            )
        case .windDirection:
            return LayerPresentation(
                id: rawValue,
                title: "Wind Direction",
                subtitle: "Surface wind bearing",
                symbol: "location.north.line.fill",
                unit: .angle,
                minimum: 0,
                maximum: 360,
                precision: 0,
                legend: .bearing
            )
        case .gust:
            return LayerPresentation(
                id: rawValue,
                title: "Wind Gust",
                subtitle: "Peak gust forcing",
                symbol: "wind.snow",
                unit: .speed,
                minimum: 0,
                maximum: 28,
                precision: 1,
                legend: .gust
            )
        case .waveHeight:
            return LayerPresentation(
                id: rawValue,
                title: "Wave Height",
                subtitle: "Significant wave height",
                symbol: "water.waves",
                unit: .depth,
                minimum: 0,
                maximum: 6,
                precision: 1,
                legend: .waveHeight
            )
        case .waveDirection:
            return LayerPresentation(
                id: rawValue,
                title: "Wave Direction",
                subtitle: "Dominant swell bearing",
                symbol: "arrow.triangle.branch",
                unit: .angle,
                minimum: 0,
                maximum: 360,
                precision: 0,
                legend: .bearing
            )
        case .wavePeriod:
            return LayerPresentation(
                id: rawValue,
                title: "Wave Period",
                subtitle: "Dominant wave period",
                symbol: "timer",
                unit: .period,
                minimum: 4,
                maximum: 16,
                precision: 1,
                legend: .wavePeriod
            )
        case .seaCurrent:
            return LayerPresentation(
                id: rawValue,
                title: "Sea Current",
                subtitle: "Surface current for transit planning",
                symbol: "arrow.right",
                unit: .speed,
                minimum: 0,
                maximum: 1.8,
                precision: 1,
                legend: .currentSpeed
            )
        case .pressure:
            return LayerPresentation(
                id: rawValue,
                title: "Pressure",
                subtitle: "Sea-level pressure field",
                symbol: "gauge.with.needle",
                unit: .pressure,
                minimum: 990,
                maximum: 1024,
                precision: 0,
                legend: .pressure
            )
        case .precipitation:
            return LayerPresentation(
                id: rawValue,
                title: "Precipitation",
                subtitle: "Operational visibility burden",
                symbol: "cloud.rain.fill",
                unit: .precipitation,
                minimum: 0,
                maximum: 35,
                precision: 0,
                legend: .precipitation
            )
        case .navigationRisk:
            return LayerPresentation(
                id: rawValue,
                title: "Demo Navigation Risk",
                subtitle: "Client-side marine safety score",
                symbol: "exclamationmark.triangle.fill",
                unit: .score,
                minimum: 0,
                maximum: 100,
                precision: 0,
                legend: .riskScore
            )
        }
    }

    func formattedValue(_ value: Double, style: MeasurementSystem) -> String {
        UnitFormatter.string(for: value, unit: presentation.unit, style: style, precision: presentation.precision)
    }
}

extension MapLegendConfiguration {
    static let pfzThermal = MapLegendConfiguration(
        lowLabel: "Cool",
        highLabel: "Warm optimum",
        items: [
            LayerLegendItem(label: "20", value: 20, colorHex: "1D5FA2"),
            LayerLegendItem(label: "24", value: 24, colorHex: "2EC4B6"),
            LayerLegendItem(label: "28", value: 28, colorHex: "F4C56A"),
            LayerLegendItem(label: "32", value: 32, colorHex: "FF6B6B")
        ]
    )

    static let chlorophyll = MapLegendConfiguration(
        lowLabel: "Oligotrophic",
        highLabel: "Productive",
        items: [
            LayerLegendItem(label: "0.0", value: 0, colorHex: "183A6B"),
            LayerLegendItem(label: "0.4", value: 0.4, colorHex: "1FA187"),
            LayerLegendItem(label: "0.9", value: 0.9, colorHex: "6CCE59"),
            LayerLegendItem(label: "1.8", value: 1.8, colorHex: "D9EF8B")
        ]
    )

    static let seaLevel = MapLegendConfiguration(
        lowLabel: "Negative",
        highLabel: "Positive",
        items: [
            LayerLegendItem(label: "-20", value: -20, colorHex: "21409A"),
            LayerLegendItem(label: "0", value: 0, colorHex: "2EC4B6"),
            LayerLegendItem(label: "15", value: 15, colorHex: "F4C56A"),
            LayerLegendItem(label: "30", value: 30, colorHex: "E4572E")
        ]
    )

    static let currentSpeed = MapLegendConfiguration(
        lowLabel: "Slack",
        highLabel: "Fast",
        items: [
            LayerLegendItem(label: "0.0", value: 0, colorHex: "16324F"),
            LayerLegendItem(label: "0.5", value: 0.5, colorHex: "1E88E5"),
            LayerLegendItem(label: "1.0", value: 1.0, colorHex: "53C1DE"),
            LayerLegendItem(label: "1.8", value: 1.8, colorHex: "F7B267")
        ]
    )

    static let salinity = MapLegendConfiguration(
        lowLabel: "Freshened",
        highLabel: "Saline",
        items: [
            LayerLegendItem(label: "32", value: 32, colorHex: "205072"),
            LayerLegendItem(label: "33.5", value: 33.5, colorHex: "329D9C"),
            LayerLegendItem(label: "34.5", value: 34.5, colorHex: "56C596"),
            LayerLegendItem(label: "36", value: 36, colorHex: "7BE495")
        ]
    )

    static let depth = MapLegendConfiguration(
        lowLabel: "Shallow",
        highLabel: "Deep",
        items: [
            LayerLegendItem(label: "10", value: 10, colorHex: "2D6A9F"),
            LayerLegendItem(label: "40", value: 40, colorHex: "3AAFA9"),
            LayerLegendItem(label: "80", value: 80, colorHex: "70C1B3"),
            LayerLegendItem(label: "130", value: 130, colorHex: "D9ED92")
        ]
    )

    static let oxygen = MapLegendConfiguration(
        lowLabel: "Hypoxic",
        highLabel: "Well oxygenated",
        items: [
            LayerLegendItem(label: "3.0", value: 3.0, colorHex: "6A4C93"),
            LayerLegendItem(label: "4.5", value: 4.5, colorHex: "1982C4"),
            LayerLegendItem(label: "5.8", value: 5.8, colorHex: "8AC926"),
            LayerLegendItem(label: "7.0", value: 7.0, colorHex: "C5F9B8")
        ]
    )

    static let pfzScore = MapLegendConfiguration(
        lowLabel: "Weak",
        highLabel: "Strong",
        items: [
            LayerLegendItem(label: "0", value: 0, colorHex: "19324D"),
            LayerLegendItem(label: "35", value: 35, colorHex: "2A6F97"),
            LayerLegendItem(label: "65", value: 65, colorHex: "4CC9F0"),
            LayerLegendItem(label: "100", value: 100, colorHex: "A9DEF9")
        ]
    )

    static let wind = MapLegendConfiguration(
        lowLabel: "Light",
        highLabel: "Strong",
        items: [
            LayerLegendItem(label: "0", value: 0, colorHex: "0B3C5D"),
            LayerLegendItem(label: "8", value: 8, colorHex: "328CC1"),
            LayerLegendItem(label: "16", value: 16, colorHex: "D9B310"),
            LayerLegendItem(label: "22", value: 22, colorHex: "D64933")
        ]
    )

    static let gust = MapLegendConfiguration(
        lowLabel: "Stable",
        highLabel: "Squally",
        items: [
            LayerLegendItem(label: "0", value: 0, colorHex: "1D3557"),
            LayerLegendItem(label: "10", value: 10, colorHex: "457B9D"),
            LayerLegendItem(label: "20", value: 20, colorHex: "E9C46A"),
            LayerLegendItem(label: "28", value: 28, colorHex: "E76F51")
        ]
    )

    static let waveHeight = MapLegendConfiguration(
        lowLabel: "Calm",
        highLabel: "Heavy sea",
        items: [
            LayerLegendItem(label: "0", value: 0, colorHex: "1B4965"),
            LayerLegendItem(label: "1.5", value: 1.5, colorHex: "62B6CB"),
            LayerLegendItem(label: "3.5", value: 3.5, colorHex: "F4D35E"),
            LayerLegendItem(label: "6.0", value: 6.0, colorHex: "EE964B")
        ]
    )

    static let pressure = MapLegendConfiguration(
        lowLabel: "Low",
        highLabel: "High",
        items: [
            LayerLegendItem(label: "990", value: 990, colorHex: "461220"),
            LayerLegendItem(label: "1000", value: 1000, colorHex: "8E3B46"),
            LayerLegendItem(label: "1012", value: 1012, colorHex: "B23A48"),
            LayerLegendItem(label: "1024", value: 1024, colorHex: "F46036")
        ]
    )

    static let precipitation = MapLegendConfiguration(
        lowLabel: "Dry",
        highLabel: "Heavy rain",
        items: [
            LayerLegendItem(label: "0", value: 0, colorHex: "1B1F3B"),
            LayerLegendItem(label: "8", value: 8, colorHex: "3D5A80"),
            LayerLegendItem(label: "18", value: 18, colorHex: "98C1D9"),
            LayerLegendItem(label: "35", value: 35, colorHex: "EE6C4D")
        ]
    )

    static let wavePeriod = MapLegendConfiguration(
        lowLabel: "Short",
        highLabel: "Long-period",
        items: [
            LayerLegendItem(label: "4", value: 4, colorHex: "1D3557"),
            LayerLegendItem(label: "8", value: 8, colorHex: "457B9D"),
            LayerLegendItem(label: "12", value: 12, colorHex: "A8DADC"),
            LayerLegendItem(label: "16", value: 16, colorHex: "F1FAEE")
        ]
    )

    static let bearing = MapLegendConfiguration(
        lowLabel: "0°",
        highLabel: "360°",
        items: [
            LayerLegendItem(label: "0", value: 0, colorHex: "277DA1"),
            LayerLegendItem(label: "120", value: 120, colorHex: "90BE6D"),
            LayerLegendItem(label: "240", value: 240, colorHex: "F9C74F"),
            LayerLegendItem(label: "360", value: 360, colorHex: "F94144")
        ]
    )

    static let riskScore = MapLegendConfiguration(
        lowLabel: "Low",
        highLabel: "Severe",
        items: [
            LayerLegendItem(label: "0", value: 0, colorHex: "1E5128"),
            LayerLegendItem(label: "35", value: 35, colorHex: "4E9F3D"),
            LayerLegendItem(label: "65", value: 65, colorHex: "D8A31A"),
            LayerLegendItem(label: "100", value: 100, colorHex: "B22727")
        ]
    )
}
