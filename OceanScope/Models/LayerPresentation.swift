import SwiftUI
import UIKit

struct MapLegendConfiguration: Hashable {
    let lowLabel: String
    let highLabel: String
    let items: [LayerLegendItem]

    var colors: [Color] {
        items.map { Color(hex: $0.colorHex) }
    }
}

struct LayerPresentation: Hashable {
    let id: String
    let title: String
    let subtitle: String
    let symbol: String
    let unit: LayerUnitKind
    let minimum: Double
    let maximum: Double
    let precision: Int
    let legend: MapLegendConfiguration

    func normalizedValue(_ value: Double) -> Double {
        let normalized = (value - minimum) / (maximum - minimum)
        return min(max(normalized, 0), 1)
    }

    func color(for value: Double) -> Color {
        let stops = legend.items.sorted { $0.value < $1.value }
        guard
            let lower = stops.last(where: { value >= $0.value }),
            let upper = stops.first(where: { value <= $0.value })
        else {
            return Color(hex: stops.first?.colorHex ?? "4BC6E6")
        }

        if lower.id == upper.id {
            return Color(hex: lower.colorHex)
        }

        let denominator = upper.value - lower.value
        guard denominator != 0 else {
            return Color(hex: lower.colorHex)
        }

        let progress = (value - lower.value) / denominator
        let lowerColor = UIColor(Color(hex: lower.colorHex))
        let upperColor = UIColor(Color(hex: upper.colorHex))

        var lowerRed: CGFloat = 0
        var lowerGreen: CGFloat = 0
        var lowerBlue: CGFloat = 0
        var lowerAlpha: CGFloat = 0
        lowerColor.getRed(&lowerRed, green: &lowerGreen, blue: &lowerBlue, alpha: &lowerAlpha)

        var upperRed: CGFloat = 0
        var upperGreen: CGFloat = 0
        var upperBlue: CGFloat = 0
        var upperAlpha: CGFloat = 0
        upperColor.getRed(&upperRed, green: &upperGreen, blue: &upperBlue, alpha: &upperAlpha)

        return Color(
            .sRGB,
            red: lowerRed + (upperRed - lowerRed) * progress,
            green: lowerGreen + (upperGreen - lowerGreen) * progress,
            blue: lowerBlue + (upperBlue - lowerBlue) * progress,
            opacity: lowerAlpha + (upperAlpha - lowerAlpha) * progress
        )
    }
}
