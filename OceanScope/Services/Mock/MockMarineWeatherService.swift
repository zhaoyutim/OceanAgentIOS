import Foundation

final class MockMarineWeatherService: MarineWeatherProviding {
    let providerName = "Bundled Mock Data"
    let isMock = true

    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func fetchGrid(date: Date, layer _: MarineLayerType) async throws -> MarineSnapshot {
        try await Task.sleep(nanoseconds: 220_000_000)
        let snapshot = try bundle.decode(MarineSnapshot.self, resource: "marine_snapshot")
        let storms = try bundle.decode([StormSummary].self, resource: "storms")
        return enrich(snapshot, storms: storms, selectedDate: date)
    }

    func fetchPoint(latitude: Double, longitude: Double, date: Date) async throws -> MarinePointDetail {
        let snapshot = try await fetchGrid(date: date, layer: .windSpeed)
        let storms = try await fetchCurrentStorms()
        guard let point = snapshot.points.min(by: { $0.distanceSquared(to: latitude, longitude: longitude) < $1.distanceSquared(to: latitude, longitude: longitude) }) else {
            throw AppErrorState.emptyData("No marine weather cells are available for this inspection.")
        }

        let risk = riskSummary(for: point, storms: storms)
        return MarinePointDetail(
            point: point,
            riskSummary: risk,
            trendSeries: [
                DemoTrendFactory.series(title: "Wind Trend", unitKind: .speed, colorHex: "78B6FF", baseValue: point.value(for: .windSpeed) ?? 0, amplitude: 1.4, date: date, precision: 1),
                DemoTrendFactory.series(title: "Wave Height Trend", unitKind: .depth, colorHex: "62B6CB", baseValue: point.value(for: .waveHeight) ?? 0, amplitude: 0.32, date: date, precision: 1),
                DemoTrendFactory.series(title: "Pressure Trend", unitKind: .pressure, colorHex: "F4C56A", baseValue: point.value(for: .pressure) ?? 0, amplitude: 3.0, date: date, precision: 0)
            ]
        )
    }

    func fetchCurrentStorms() async throws -> [StormSummary] {
        try await Task.sleep(nanoseconds: 120_000_000)
        return try bundle.decode([StormSummary].self, resource: "storms")
    }

    private func enrich(_ snapshot: MarineSnapshot, storms: [StormSummary], selectedDate: Date) -> MarineSnapshot {
        let points = snapshot.points.map { point -> OceanGridPoint in
            let risk = riskSummary(for: point, storms: storms)
            return point.withValue(Double(risk.score), for: MarineLayerType.navigationRisk.rawValue)
        }

        return MarineSnapshot(
            date: selectedDate.startOfDay,
            region: snapshot.region,
            headline: snapshot.headline,
            routeAdvisory: snapshot.routeAdvisory,
            notes: snapshot.notes,
            points: points
        )
    }

    private func riskSummary(for point: OceanGridPoint, storms: [StormSummary]) -> RiskSummary {
        let isStormNearby = storms.contains { storm in
            GeoMath.nauticalMiles(
                fromLatitude: point.latitude,
                longitude: point.longitude,
                toLatitude: storm.latitude,
                longitude: storm.longitude
            ) < 220
        }

        return NavigationRiskEngine.evaluate(
            windSpeed: point.value(for: .windSpeed) ?? 0,
            gust: point.value(for: .gust) ?? 0,
            waveHeight: point.value(for: .waveHeight) ?? 0,
            precipitation: point.value(for: .precipitation) ?? 0,
            stormNearby: isStormNearby,
            highestAlert: nil
        )
    }
}
