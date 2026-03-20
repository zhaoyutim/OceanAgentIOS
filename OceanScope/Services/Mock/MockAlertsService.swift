import Foundation

final class MockAlertsService: AlertsProviding {
    let providerName = "Bundled Mock Data"
    let isMock = true

    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func fetchActiveAlerts() async throws -> [MarineAlert] {
        try await Task.sleep(nanoseconds: 100_000_000)
        return try bundle.decode([MarineAlert].self, resource: "alerts")
    }
}
