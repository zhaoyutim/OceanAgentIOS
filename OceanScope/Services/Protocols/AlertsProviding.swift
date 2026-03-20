import Foundation

protocol AlertsProviding {
    var providerName: String { get }
    var isMock: Bool { get }

    func fetchActiveAlerts() async throws -> [MarineAlert]
}
