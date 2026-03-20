import Foundation

struct ScoreFactor: Codable, Identifiable, Hashable {
    let id: UUID
    let title: String
    let weight: Double
    let normalizedValue: Double
    let explanation: String

    init(id: UUID = UUID(), title: String, weight: Double, normalizedValue: Double, explanation: String) {
        self.id = id
        self.title = title
        self.weight = weight
        self.normalizedValue = normalizedValue
        self.explanation = explanation
    }

    var contribution: Double {
        weight * normalizedValue
    }
}
