import Foundation

enum NavigationRiskEngine {
    static func evaluate(
        windSpeed: Double,
        gust: Double,
        waveHeight: Double,
        precipitation: Double,
        stormNearby: Bool,
        highestAlert: AlertSeverity?
    ) -> RiskSummary {
        let windScore = normalize(windSpeed, range: 4 ... 22)
        let gustScore = normalize(gust, range: 7 ... 28)
        let waveScore = normalize(waveHeight, range: 0.5 ... 6.0)
        let precipitationScore = normalize(precipitation, range: 0 ... 30)
        let stormScore = stormNearby ? 1.0 : 0.0
        let alertScore = highestAlert?.riskWeight ?? 0

        let weighted = [
            0.26 * windScore,
            0.18 * gustScore,
            0.26 * waveScore,
            0.12 * precipitationScore,
            0.10 * stormScore,
            0.08 * alertScore
        ].reduce(0, +)

        let score = Int((weighted * 100).rounded())
        let level: RiskLevel
        switch score {
        case ..<25:
            level = .low
        case ..<50:
            level = .moderate
        case ..<75:
            level = .high
        default:
            level = .severe
        }

        let headline = switch level {
        case .low:
            "Routine operating conditions."
        case .moderate:
            "Caution advised for exposed transit."
        case .high:
            "Elevated hazard. Tighten operating limits."
        case .severe:
            "Severe marine risk. Avoid exposed operations."
        }

        var factors = [String]()
        if windScore > 0.55 { factors.append("Wind forcing is above comfort threshold.") }
        if waveScore > 0.55 { factors.append("Wave energy is materially increasing vessel motion.") }
        if precipitationScore > 0.45 { factors.append("Precipitation is degrading visibility and deck conditions.") }
        if stormNearby { factors.append("A nearby tropical system is increasing operational uncertainty.") }
        if let highestAlert, highestAlert.riskWeight > 0.45 { factors.append("Active alerts are raising the risk floor.") }
        if factors.isEmpty { factors.append("No dominant hazard is currently driving the score.") }

        return RiskSummary(score: score, level: level, headline: headline, factors: factors)
    }

    private static func normalize(_ value: Double, range: ClosedRange<Double>) -> Double {
        let normalized = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
        return min(max(normalized, 0), 1)
    }
}
