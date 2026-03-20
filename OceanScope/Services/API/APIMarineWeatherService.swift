import Foundation

final class APIMarineWeatherService: MarineWeatherProviding {
    let providerName = "OceanScope API"
    let isMock = false

    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func fetchGrid(date: Date, layer: MarineLayerType) async throws -> MarineSnapshot {
        let snapshot: MarineSnapshot = try await client.get(
            "/api/v1/nav/grid",
            queryItems: [
                URLQueryItem(name: "date", value: date.apiDateString),
                URLQueryItem(name: "layer", value: layer.rawValue)
            ]
        )

        let storms = (try? await fetchCurrentStorms()) ?? []
        return enrich(snapshot, storms: storms)
    }

    func fetchPoint(latitude: Double, longitude: Double, date: Date) async throws -> MarinePointDetail {
        do {
            return try await client.get(
                "/api/v1/nav/point",
                queryItems: [
                    URLQueryItem(name: "lat", value: String(latitude)),
                    URLQueryItem(name: "lon", value: String(longitude)),
                    URLQueryItem(name: "date", value: date.apiDateString)
                ]
            )
        } catch {
            let snapshot = try await fetchGrid(date: date, layer: .windSpeed)
            let storms = (try? await fetchCurrentStorms()) ?? []
            guard let point = snapshot.points.min(by: { $0.distanceSquared(to: latitude, longitude: longitude) < $1.distanceSquared(to: latitude, longitude: longitude) }) else {
                throw error
            }
            let risk = riskSummary(for: point, storms: storms)
            return MarinePointDetail(
                point: point,
                riskSummary: risk,
                trendSeries: [
                    DemoTrendFactory.series(title: "Wind Trend", unitKind: .speed, colorHex: "78B6FF", baseValue: point.value(for: .windSpeed) ?? 0, amplitude: 1.3, date: date, precision: 1),
                    DemoTrendFactory.series(title: "Wave Height Trend", unitKind: .depth, colorHex: "62B6CB", baseValue: point.value(for: .waveHeight) ?? 0, amplitude: 0.24, date: date, precision: 1)
                ]
            )
        }
    }

    func fetchCurrentStorms() async throws -> [StormSummary] {
        try await client.get("/api/v1/storms/current")
    }

    private func enrich(_ snapshot: MarineSnapshot, storms: [StormSummary]) -> MarineSnapshot {
        let points = snapshot.points.map { point in
            point.withValue(Double(riskSummary(for: point, storms: storms).score), for: MarineLayerType.navigationRisk.rawValue)
        }

        return MarineSnapshot(
            date: snapshot.date,
            region: snapshot.region,
            headline: snapshot.headline,
            routeAdvisory: snapshot.routeAdvisory,
            notes: snapshot.notes,
            points: points
        )
    }

    private func riskSummary(for point: OceanGridPoint, storms: [StormSummary]) -> RiskSummary {
        let stormNearby = storms.contains {
            GeoMath.nauticalMiles(
                fromLatitude: point.latitude,
                longitude: point.longitude,
                toLatitude: $0.latitude,
                longitude: $0.longitude
            ) < 220
        }

        return NavigationRiskEngine.evaluate(
            windSpeed: point.value(for: .windSpeed) ?? 0,
            gust: point.value(for: .gust) ?? 0,
            waveHeight: point.value(for: .waveHeight) ?? 0,
            precipitation: point.value(for: .precipitation) ?? 0,
            stormNearby: stormNearby,
            highestAlert: nil
        )
    }
}
