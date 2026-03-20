import Combine
import Foundation

@MainActor
final class OverviewViewModel: ObservableObject {
    @Published private(set) var screenState: ScreenState = .idle
    @Published private(set) var pfzSnapshot: PFZSnapshot?
    @Published private(set) var marineSnapshot: MarineSnapshot?
    @Published private(set) var storms: [StormSummary] = []
    @Published private(set) var alerts: [MarineAlert] = []
    @Published private(set) var favoriteCount = 0
    @Published private(set) var dataSourceNote: String?

    private let pfzProvider: any PFZDataProviding
    private let marineProvider: any MarineWeatherProviding
    private let alertsProvider: any AlertsProviding
    private let favoritesRepository: FavoritesRepository
    private let preferences: AppPreferencesStore

    init(
        pfzProvider: any PFZDataProviding,
        marineProvider: any MarineWeatherProviding,
        alertsProvider: any AlertsProviding,
        favoritesRepository: FavoritesRepository,
        preferences: AppPreferencesStore
    ) {
        self.pfzProvider = pfzProvider
        self.marineProvider = marineProvider
        self.alertsProvider = alertsProvider
        self.favoritesRepository = favoritesRepository
        self.preferences = preferences
    }

    func load() async {
        screenState = .loading

        do {
            async let pfzSnapshotTask = pfzProvider.fetchGrid(date: preferences.selectedDate, layer: preferences.lastPFZLayer)
            async let marineSnapshotTask = marineProvider.fetchGrid(date: preferences.selectedDate, layer: preferences.lastMarineLayer)
            async let stormsTask = marineProvider.fetchCurrentStorms()
            async let alertsTask = alertsProvider.fetchActiveAlerts()

            let (pfzSnapshot, marineSnapshot, storms, alerts) = try await (
                pfzSnapshotTask,
                marineSnapshotTask,
                stormsTask,
                alertsTask
            )

            self.pfzSnapshot = pfzSnapshot
            self.marineSnapshot = marineSnapshot
            self.storms = storms
            self.alerts = alerts.sorted { $0.severity.riskWeight > $1.severity.riskWeight }
            favoriteCount = try favoritesRepository.favoriteCount()
            dataSourceNote = usesMockData ? "Mock fallback active. OceanScope is currently running from bundled demo data." : nil
            screenState = (pfzSnapshot.isEmpty && marineSnapshot.isEmpty) ? .empty : .ready
        } catch {
            screenState = .failed(AppErrorState.from(error))
        }
    }

    var demoPFZScore: Int {
        Int((pfzSnapshot?.points.compactMap { $0.value(for: .pfzScore) }.max() ?? 0).rounded())
    }

    var navigationRisk: RiskSummary {
        guard let marineSnapshot else {
            return RiskSummary(score: 0, level: .low, headline: "Awaiting marine weather data.", factors: ["No current navigation snapshot has been loaded yet."])
        }

        let averageWind = averageValue(for: .windSpeed, points: marineSnapshot.points)
        let averageGust = averageValue(for: .gust, points: marineSnapshot.points)
        let averageWave = averageValue(for: .waveHeight, points: marineSnapshot.points)
        let averagePrecipitation = averageValue(for: .precipitation, points: marineSnapshot.points)
        let regionStormNearby = storms.contains {
            GeoMath.nauticalMiles(
                fromLatitude: marineSnapshot.region.centerLatitude,
                longitude: marineSnapshot.region.centerLongitude,
                toLatitude: $0.latitude,
                longitude: $0.longitude
            ) < 280
        }
        let highestSeverity = alerts.max { $0.severity.riskWeight < $1.severity.riskWeight }?.severity

        return NavigationRiskEngine.evaluate(
            windSpeed: averageWind,
            gust: averageGust,
            waveHeight: averageWave,
            precipitation: averagePrecipitation,
            stormNearby: regionStormNearby,
            highestAlert: highestSeverity
        )
    }

    var favoriteSummary: String {
        favoriteCount == 0 ? "No favorite locations saved yet." : "\(favoriteCount) saved favorite location\(favoriteCount == 1 ? "" : "s")."
    }

    var selectedDateLabel: String {
        preferences.selectedDate.dashboardDateString
    }

    private var usesMockData: Bool {
        pfzProvider.isMock || marineProvider.isMock || alertsProvider.isMock
    }

    private func averageValue(for layer: MarineLayerType, points: [OceanGridPoint]) -> Double {
        let values = points.compactMap { $0.value(for: layer) }
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Double(values.count)
    }
}
