import Foundation

enum AlertSeverity: String, Codable, CaseIterable, Hashable {
    case information
    case caution
    case warning
    case severe

    var title: String {
        rawValue.capitalized
    }

    var riskWeight: Double {
        switch self {
        case .information:
            0.12
        case .caution:
            0.35
        case .warning:
            0.7
        case .severe:
            1.0
        }
    }
}

struct MarineAlert: Codable, Identifiable, Hashable {
    let id: UUID
    let title: String
    let summary: String
    let region: String
    let severity: AlertSeverity
    let issuedAt: Date
    let expiresAt: Date
}
