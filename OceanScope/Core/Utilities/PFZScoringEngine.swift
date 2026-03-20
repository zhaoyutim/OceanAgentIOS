import Foundation

struct PFZScoringResult: Hashable {
    let score: Double
    let factors: [ScoreFactor]
}

enum PFZScoringEngine {
    static func evaluate(point: OceanGridPoint) -> PFZScoringResult {
        let sst = triangularScore(value: point.values[PFZLayerType.sst.rawValue] ?? 0, lower: 20, peakLower: 24, peakUpper: 29, upper: 32)
        let chlorophyll = triangularScore(value: point.values[PFZLayerType.chlorophyll.rawValue] ?? 0, lower: 0.05, peakLower: 0.2, peakUpper: 0.8, upper: 1.6)
        let current = triangularScore(value: point.values[PFZLayerType.surfaceCurrent.rawValue] ?? 0, lower: 0.05, peakLower: 0.25, peakUpper: 0.9, upper: 1.6)
        let sla = normalize(value: point.values[PFZLayerType.seaLevelAnomaly.rawValue] ?? 0, range: -20 ... 30)
        let oxygen = normalize(value: point.values[PFZLayerType.oxygen.rawValue] ?? 0, range: 3.5 ... 7.0)

        let factors = [
            ScoreFactor(title: "SST", weight: 0.28, normalizedValue: sst, explanation: "Preferred tuna habitat generally sits in a warm but not extreme band."),
            ScoreFactor(title: "Chlorophyll-a", weight: 0.24, normalizedValue: chlorophyll, explanation: "Moderate productivity helps indicate forage-rich water."),
            ScoreFactor(title: "Surface Current", weight: 0.16, normalizedValue: current, explanation: "Convergent and moderately energetic flow supports habitat structure."),
            ScoreFactor(title: "SLA / ADT", weight: 0.14, normalizedValue: sla, explanation: "Sea level anomaly is used as a proxy for mesoscale feature quality."),
            ScoreFactor(title: "Dissolved Oxygen", weight: 0.18, normalizedValue: oxygen, explanation: "Oxygen availability constrains viable pelagic habitat.")
        ]

        let score = factors.reduce(0) { $0 + $1.contribution } * 100
        return PFZScoringResult(score: min(max(score, 0), 100), factors: factors)
    }

    static func guideFactors() -> [ScoreFactor] {
        [
            ScoreFactor(title: "SST", weight: 0.28, normalizedValue: 0.82, explanation: "Thermal suitability carries the largest influence in the demo score."),
            ScoreFactor(title: "Chlorophyll-a", weight: 0.24, normalizedValue: 0.76, explanation: "Productivity raises suitability when it is present but not excessive."),
            ScoreFactor(title: "Surface Current", weight: 0.16, normalizedValue: 0.66, explanation: "Moderate advection is rewarded more than stagnant or highly turbulent flow."),
            ScoreFactor(title: "SLA / ADT", weight: 0.14, normalizedValue: 0.61, explanation: "Dynamic height acts as an eddy-front proxy in this client-side demo."),
            ScoreFactor(title: "Dissolved Oxygen", weight: 0.18, normalizedValue: 0.80, explanation: "Well-oxygenated surface conditions support higher suitability.")
        ]
    }

    private static func normalize(value: Double, range: ClosedRange<Double>) -> Double {
        let normalized = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
        return min(max(normalized, 0), 1)
    }

    private static func triangularScore(
        value: Double,
        lower: Double,
        peakLower: Double,
        peakUpper: Double,
        upper: Double
    ) -> Double {
        switch value {
        case ..<lower, upper...:
            return 0
        case lower ..< peakLower:
            return (value - lower) / (peakLower - lower)
        case peakLower ... peakUpper:
            return 1
        default:
            return (upper - value) / (upper - peakUpper)
        }
    }
}
