import Foundation

final class MockPFZDataService: PFZDataProviding {
    let providerName = "Bundled Mock Data"
    let isMock = true

    private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func fetchGrid(date: Date, layer _: PFZLayerType) async throws -> PFZSnapshot {
        try await Task.sleep(nanoseconds: 250_000_000)
        let snapshot = try bundle.decode(PFZSnapshot.self, resource: "pfz_snapshot")
        return enrich(snapshot, selectedDate: date)
    }

    func fetchPoint(latitude: Double, longitude: Double, date: Date) async throws -> PFZPointDetail {
        let snapshot = try await fetchGrid(date: date, layer: .sst)
        guard let point = snapshot.points.min(by: { $0.distanceSquared(to: latitude, longitude: longitude) < $1.distanceSquared(to: latitude, longitude: longitude) }) else {
            throw AppErrorState.emptyData("No PFZ grid cells are available for this inspection.")
        }

        let score = PFZScoringEngine.evaluate(point: point)
        return PFZPointDetail(
            point: point,
            demoScore: score.score,
            factors: score.factors,
            trendSeries: [
                DemoTrendFactory.series(title: "SST Trend", unitKind: .temperature, colorHex: "4BC6E6", baseValue: point.value(for: .sst) ?? 0, amplitude: 0.9, date: date, precision: 1),
                DemoTrendFactory.series(title: "Chlorophyll Trend", unitKind: .chlorophyll, colorHex: "6CCE59", baseValue: point.value(for: .chlorophyll) ?? 0, amplitude: 0.08, date: date, precision: 2),
                DemoTrendFactory.series(title: "Current Trend", unitKind: .speed, colorHex: "F7B267", baseValue: point.value(for: .surfaceCurrent) ?? 0, amplitude: 0.12, date: date, precision: 1)
            ]
        )
    }

    private func enrich(_ snapshot: PFZSnapshot, selectedDate: Date) -> PFZSnapshot {
        let points = snapshot.points.map { point -> OceanGridPoint in
            let evaluation = PFZScoringEngine.evaluate(point: point)
            return point.withValue(evaluation.score, for: PFZLayerType.pfzScore.rawValue)
        }

        return PFZSnapshot(
            date: selectedDate.startOfDay,
            region: snapshot.region,
            headline: snapshot.headline,
            notes: snapshot.notes,
            points: points
        )
    }
}
