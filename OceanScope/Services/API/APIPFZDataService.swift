import Foundation

final class APIPFZDataService: PFZDataProviding {
    let providerName = "OceanScope API"
    let isMock = false

    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchGrid(date: Date, layer: PFZLayerType) async throws -> PFZSnapshot {
        let snapshot: PFZSnapshot = try await client.get(
            "/api/v1/pfz/grid",
            queryItems: [
                URLQueryItem(name: "date", value: date.apiDateString),
                URLQueryItem(name: "layer", value: layer.rawValue)
            ]
        )
        return enrich(snapshot)
    }

    func fetchPoint(latitude: Double, longitude: Double, date: Date) async throws -> PFZPointDetail {
        do {
            return try await client.get(
                "/api/v1/pfz/point",
                queryItems: [
                    URLQueryItem(name: "lat", value: String(latitude)),
                    URLQueryItem(name: "lon", value: String(longitude)),
                    URLQueryItem(name: "date", value: date.apiDateString)
                ]
            )
        } catch {
            let snapshot = try await fetchGrid(date: date, layer: .sst)
            guard let point = snapshot.points.min(by: { $0.distanceSquared(to: latitude, longitude: longitude) < $1.distanceSquared(to: latitude, longitude: longitude) }) else {
                throw error
            }
            let score = PFZScoringEngine.evaluate(point: point)
            return PFZPointDetail(
                point: point,
                demoScore: score.score,
                factors: score.factors,
                trendSeries: [
                    DemoTrendFactory.series(title: "SST Trend", unitKind: .temperature, colorHex: "4BC6E6", baseValue: point.value(for: .sst) ?? 0, amplitude: 0.8, date: date, precision: 1),
                    DemoTrendFactory.series(title: "Chlorophyll Trend", unitKind: .chlorophyll, colorHex: "6CCE59", baseValue: point.value(for: .chlorophyll) ?? 0, amplitude: 0.06, date: date, precision: 2)
                ]
            )
        }
    }

    private func enrich(_ snapshot: PFZSnapshot) -> PFZSnapshot {
        let points = snapshot.points.map { point in
            point.withValue(PFZScoringEngine.evaluate(point: point).score, for: PFZLayerType.pfzScore.rawValue)
        }

        return PFZSnapshot(
            date: snapshot.date,
            region: snapshot.region,
            headline: snapshot.headline,
            notes: snapshot.notes,
            points: points
        )
    }
}
