import SwiftUI

enum RiskLevel: String, Codable, CaseIterable, Hashable {
    case low
    case moderate
    case high
    case severe

    var title: String {
        rawValue.capitalized
    }

    var color: Color {
        switch self {
        case .low:
            AppTheme.success
        case .moderate:
            AppTheme.warning
        case .high:
            Color(hex: "F18F01")
        case .severe:
            AppTheme.danger
        }
    }

    var systemImage: String {
        switch self {
        case .low:
            "checkmark.seal.fill"
        case .moderate:
            "exclamationmark.circle.fill"
        case .high:
            "exclamationmark.triangle.fill"
        case .severe:
            "flame.fill"
        }
    }
}

struct RiskSummary: Codable, Hashable {
    let score: Int
    let level: RiskLevel
    let headline: String
    let factors: [String]
}
