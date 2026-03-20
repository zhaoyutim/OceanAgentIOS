import Foundation

final class APIAlertsService: AlertsProviding {
    let providerName = "OceanScope API"
    let isMock = false

    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchActiveAlerts() async throws -> [MarineAlert] {
        try await client.get("/api/v1/alerts/active")
    }
}
