import Combine
import Foundation
import MapKit

// MARK: - View Model
@MainActor
final class MarineNavigationViewModel: ObservableObject {

    // MARK: Marine Weather
    @Published var selectedLayer: MarineLayerType {
        didSet { preferences.lastMarineLayer = selectedLayer }
    }
    @Published var selectedDate: Date {
        didSet { preferences.selectedDate = selectedDate.startOfDay }
    }
    @Published private(set) var snapshot: MarineSnapshot?
    @Published private(set) var storms: [StormSummary] = []
    @Published private(set) var alerts: [MarineAlert] = []
    @Published private(set) var marineScreenState: ScreenState = .idle
    @Published private(set) var favoriteKeys = Set<String>()
    @Published var selectedDetail: MarinePointDetail?

    // MARK: Route Planning
    @Published var departureTime: Date
    @Published var speedKnots: Double
    @Published var samplePoints: Int
    @Published var waypoints: [RouteWaypointDraft]
    @Published private(set) var isDrawingRoute = false
    @Published private(set) var drawingPreviewCoordinates: [RouteCoordinate] = []
    @Published private(set) var routeResult: RouteAnalysisResponse?
    @Published private(set) var routeScreenState: ScreenState = .idle

    // MARK: Shared
    @Published private(set) var infoBanner: String?

    // MARK: Dependencies
    private let provider: any MarineWeatherProviding
    private let alertsProvider: any AlertsProviding
    private let routeProvider: any RouteAnalysisProviding
    private let favoritesRepository: FavoritesRepository
    private let preferences: AppPreferencesStore

    init(
        provider: any MarineWeatherProviding,
        alertsProvider: any AlertsProviding,
        routeProvider: any RouteAnalysisProviding,
        favoritesRepository: FavoritesRepository,
        preferences: AppPreferencesStore
    ) {
        self.provider = provider
        self.alertsProvider = alertsProvider
        self.routeProvider = routeProvider
        self.favoritesRepository = favoritesRepository
        self.preferences = preferences
        _selectedLayer = Published(initialValue: preferences.lastMarineLayer)
        _selectedDate = Published(initialValue: preferences.selectedDate)
        departureTime = .defaultRouteDepartureTime
        speedKnots = 12
        samplePoints = 20
        waypoints = routeProvider.defaultRoute.map(RouteWaypointDraft.init)
    }

    // MARK: - Marine Weather Actions

    func load() async {
        marineScreenState = .loading

        do {
            async let snapshotTask = provider.fetchGrid(date: selectedDate, layer: selectedLayer)
            async let stormsTask = provider.fetchCurrentStorms()
            async let alertsTask = alertsProvider.fetchActiveAlerts()

            let (snapshot, storms, alerts) = try await (snapshotTask, stormsTask, alertsTask)
            self.snapshot = snapshot
            self.storms = storms
            self.alerts = alerts.sorted { $0.severity.riskWeight > $1.severity.riskWeight }
            infoBanner = (provider.isMock || alertsProvider.isMock)
                ? "Mock fallback active. Navigation layers, storms, and alerts are loaded from local sample data."
                : nil
            refreshFavorites()
            marineScreenState = snapshot.isEmpty ? .empty : .ready
        } catch {
            marineScreenState = .failed(AppErrorState.from(error))
        }
    }

    func select(_ point: OceanGridPoint) async {
        do {
            selectedDetail = try await provider.fetchPoint(
                latitude: point.latitude, longitude: point.longitude, date: selectedDate
            )
        } catch {
            marineScreenState = .failed(AppErrorState.from(error))
        }
    }

    func toggleFavorite(for detail: MarinePointDetail) {
        do {
            _ = try favoritesRepository.toggleFavorite(
                name: detail.point.label ?? "Navigation Cell",
                latitude: detail.point.latitude,
                longitude: detail.point.longitude,
                regionName: snapshot?.region.name ?? "Navigation Region",
                note: "Saved from Navigation layer \(selectedLayer.presentation.title)"
            )
            refreshFavorites()
        } catch {
            marineScreenState = .failed(AppErrorState.from(error))
        }
    }

    func isFavorite(_ point: OceanGridPoint) -> Bool {
        favoriteKeys.contains(pointKey(latitude: point.latitude, longitude: point.longitude))
    }

    // MARK: - Route Planning Actions

    func analyzeRoute() async {
        routeScreenState = .loading
        do {
            let request = try buildRouteRequest()
            let response = try await routeProvider.analyzeRoute(request)
            routeResult = response
            routeScreenState = response.samples.isEmpty ? .empty : .ready
            infoBanner = routeProvider.isMock
                ? "Mock fallback active — route optimization and VLM report synthesized locally."
                : "OceanAgent route optimizer and VLM report completed."
        } catch {
            routeScreenState = .failed(AppErrorState.from(error))
        }
    }

    func resetDemoRoute() {
        departureTime = .defaultRouteDepartureTime
        speedKnots = 12
        samplePoints = 20
        waypoints = routeProvider.defaultRoute.map(RouteWaypointDraft.init)
        drawingPreviewCoordinates = []
        isDrawingRoute = false
        routeResult = nil
        routeScreenState = .idle
        infoBanner = "Demo route restored. Tap Run Analysis to assess the route."
    }

    func clearCurrentRoute() {
        drawingPreviewCoordinates = []
        isDrawingRoute = false
        waypoints = []
        routeResult = nil
        routeScreenState = .idle
        infoBanner = "Route cleared. Draw a new line on the map before running analysis."
    }

    func startRouteDrawing() {
        isDrawingRoute = true
        drawingPreviewCoordinates = []
        infoBanner = "Draw mode enabled. Drag one finger on the map to sketch a route, then tap Finish Route."
    }

    func updateDrawingPreview(_ coordinates: [RouteCoordinate]) {
        guard isDrawingRoute else { return }
        drawingPreviewCoordinates = normalizedDrawingCoordinates(from: coordinates)
    }

    func finishDrawingRoute() {
        let normalized = normalizedDrawingCoordinates(from: drawingPreviewCoordinates)
        guard normalized.count >= 2 else {
            infoBanner = "The drawn route needs at least two points before it can be committed."
            return
        }
        waypoints = normalized.map(RouteWaypointDraft.init)
        drawingPreviewCoordinates = []
        isDrawingRoute = false
        routeResult = nil
        routeScreenState = .idle
        infoBanner = "Route committed. Tap Run Analysis to optimize and generate the VLM report."
    }

    func cancelDrawingRoute() {
        drawingPreviewCoordinates = []
        isDrawingRoute = false
    }

    // MARK: - Computed: Marine Weather

    var marineRiskSummary: RiskSummary {
        guard let snapshot else {
            return RiskSummary(
                score: 0, level: .low,
                headline: "Awaiting marine weather data.",
                factors: ["No marine conditions loaded yet."]
            )
        }
        let highestAlert = alerts.max { $0.severity.riskWeight < $1.severity.riskWeight }?.severity
        let stormNearby = storms.contains {
            GeoMath.nauticalMiles(
                fromLatitude: snapshot.region.centerLatitude, longitude: snapshot.region.centerLongitude,
                toLatitude: $0.latitude, longitude: $0.longitude
            ) < 280
        }
        return NavigationRiskEngine.evaluate(
            windSpeed: averageValue(for: .windSpeed),
            gust: averageValue(for: .gust),
            waveHeight: averageValue(for: .waveHeight),
            precipitation: averageValue(for: .precipitation),
            stormNearby: stormNearby,
            highestAlert: highestAlert
        )
    }

    var maxWindSpeed: Double { maxValue(for: .windSpeed) }
    var maxWaveHeight: Double { maxValue(for: .waveHeight) }
    var routeAdvisory: String { snapshot?.routeAdvisory ?? "No route advisory loaded." }

    // MARK: - Computed: Route Planning

    var routeCoordinates: [RouteCoordinate] { waypoints.map(\.routeCoordinate) }

    var displayedRouteCoordinates: [RouteCoordinate] {
        isDrawingRoute && !drawingPreviewCoordinates.isEmpty ? drawingPreviewCoordinates : routeCoordinates
    }

    var hasAnalyzableRoute: Bool { routeCoordinates.count >= 2 && !isDrawingRoute }
    var canCommitDrawingRoute: Bool { drawingPreviewCoordinates.count >= 2 }
    var optimizedRouteCoordinates: [RouteCoordinate] { routeResult?.optimizedRouteCoords ?? [] }
    var hotspotCount: Int { routeResult?.riskHotspots.count ?? 0 }

    var routeSummaryTitle: String {
        if isDrawingRoute { return drawingPreviewCoordinates.count >= 2 ? "Preview Route" : "Drawing Mode Armed" }
        return routeCoordinates.count >= 2 ? "Current Route" : "No Route Loaded"
    }

    var routeSummaryText: String {
        if isDrawingRoute {
            return drawingPreviewCoordinates.count >= 2
                ? "Previewing a route with \(drawingPreviewCoordinates.count) sampled points."
                : "Drag one finger on the map to sketch. Two-finger pinch still zooms."
        }
        guard routeCoordinates.count >= 2 else {
            return "Use Draw on Map to sketch a route, or restore the demo route."
        }
        return "Route has \(routeCoordinates.count) control points and is ready for analysis."
    }

    var routeStartLabel: String { displayedRouteCoordinates.first?.displayLabel ?? "Not set" }
    var routeEndLabel: String { displayedRouteCoordinates.last?.displayLabel ?? "Not set" }

    var routeStatusTitle: String {
        (routeResult?.optimizedRouteMeta.status ?? "awaiting_analysis")
            .replacingOccurrences(of: "_", with: " ")
            .capitalized
    }

    var distanceSavedKM: Double {
        guard let r = routeResult else { return 0 }
        return max(r.routeMeta.lengthKM - r.optimizedRouteMeta.lengthKM, 0)
    }

    var timeSavedHours: Double {
        guard let r = routeResult else { return 0 }
        return max(r.routeMeta.totalHours - r.optimizedRouteMeta.totalHours, 0)
    }

    var peakRiskScore: Int {
        Int(((routeResult?.samples.map(\.riskScore).max() ?? 0) * 100).rounded())
    }

    var routeRiskSummary: RiskSummary {
        guard let result = routeResult else {
            return RiskSummary(
                score: 0, level: .low,
                headline: "Route analysis is waiting for a valid route submission.",
                factors: ["Add waypoints, then tap Run Analysis."]
            )
        }
        let peakSample = result.samples.max(by: { $0.riskScore < $1.riskScore })
        let peakLevel = highestRiskLevel(
            sampleLevel: peakSample?.riskLevel ?? .low,
            hotspotLevel: result.riskHotspots.map(\.riskLevel).max(by: { $0.rank < $1.rank }) ?? .low
        )
        let factors = Array(
            Set(result.riskHotspots.flatMap(\.reasons) + (peakSample?.riskReasons ?? []))
        ).sorted()
        let headline: String
        switch peakLevel {
        case .low: headline = "The planned route is broadly operable under the current sampled conditions."
        case .moderate: headline = "Moderate exposure along the route. Maintain tighter watch thresholds."
        case .high: headline = "Elevated risk corridors require active route review and deck readiness."
        case .severe: headline = "Severe route exposure detected. Do not dispatch without mitigation."
        }
        return RiskSummary(
            score: peakRiskScore, level: peakLevel, headline: headline,
            factors: factors.isEmpty ? ["No elevated route factors returned."] : Array(factors.prefix(4))
        )
    }

    var topHotspots: [RouteRiskHotspot] {
        Array((routeResult?.riskHotspots ?? []).sorted { $0.riskScore > $1.riskScore }.prefix(3))
    }

    var topSamples: [RouteAnalysisSample] {
        Array((routeResult?.samples ?? []).sorted { $0.riskScore > $1.riskScore }.prefix(4))
    }

    var trendSeries: [TrendSeries] {
        guard let result = routeResult else { return [] }
        return [
            makeTrend("Wind Trend",        unit: .speed,       hex: "78B6FF", values: result.samples.map { ($0.timestamp, $0.windSpeedMPS) }),
            makeTrend("Wave Height Trend", unit: .depth,       hex: "4FD4A3", values: result.samples.map { ($0.timestamp, $0.waveHeightM) }),
            makeTrend("Current Trend",     unit: .speed,       hex: "F4C56A", values: result.samples.map { ($0.timestamp, $0.currentSpeedMPS) }),
            makeTrend("SST Trend",         unit: .temperature, hex: "FF8A65", values: result.samples.map { ($0.timestamp, $0.sstC) })
        ]
    }

    var routeMapRegion: MKCoordinateRegion {
        let coords = displayedRouteCoordinates.map(\.coordinate)
            + optimizedRouteCoordinates.map(\.coordinate)
            + (routeResult?.riskHotspots.map(\.coordinate) ?? [])
        guard !coords.isEmpty else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 11, longitude: 140),
                span: MKCoordinateSpan(latitudeDelta: 28, longitudeDelta: 50)
            )
        }
        let lats = coords.map(\.latitude);  let lons = coords.map(\.longitude)
        let minLat = lats.min()!; let maxLat = lats.max()!
        let minLon = lons.min()!; let maxLon = lons.max()!
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(
                latitudeDelta: min(max(maxLat - minLat + max((maxLat - minLat) * 0.45, 3.0), 6.0), 150),
                longitudeDelta: min(max(maxLon - minLon + max((maxLon - minLon) * 0.45, 4.0), 8.0), 320)
            )
        )
    }

    var isMock: Bool { routeProvider.isMock }

    // MARK: - Private Helpers

    private func averageValue(for layer: MarineLayerType) -> Double {
        guard let snapshot else { return 0 }
        let vals = snapshot.points.compactMap { $0.value(for: layer) }
        return vals.isEmpty ? 0 : vals.reduce(0, +) / Double(vals.count)
    }

    private func maxValue(for layer: MarineLayerType) -> Double {
        snapshot?.points.compactMap { $0.value(for: layer) }.max() ?? 0
    }

    private func refreshFavorites() {
        favoriteKeys = (try? Set(favoritesRepository.fetchFavorites().map {
            pointKey(latitude: $0.latitude, longitude: $0.longitude)
        })) ?? []
    }

    private func pointKey(latitude: Double, longitude: Double) -> String {
        String(format: "%.2f:%.2f", latitude, longitude)
    }

    private func buildRouteRequest() throws -> RouteAnalysisRequest {
        let coords = routeCoordinates
        guard coords.count >= 2 else {
            throw AppErrorState.emptyData("At least two waypoints are required before analysis can run.")
        }
        if let bad = coords.first(where: { !(-90...90).contains($0.latitude) || !(-180...180).contains($0.longitude) }) {
            throw AppErrorState.emptyData("Invalid coordinate: \(bad.latitude), \(bad.longitude)")
        }
        return RouteAnalysisRequest(lineCoords: coords, speedKnots: speedKnots, samplePoints: samplePoints, startTimeUTC: departureTime)
    }

    private func makeTrend(_ title: String, unit: LayerUnitKind, hex: String, values: [(Date, Double)]) -> TrendSeries {
        TrendSeries(title: title, unitKind: unit, colorHex: hex, precision: 1,
                    points: values.map { TrendPoint(timestamp: $0.0, value: $0.1) })
    }

    private func highestRiskLevel(sampleLevel: RiskLevel, hotspotLevel: RiskLevel) -> RiskLevel {
        sampleLevel.rank >= hotspotLevel.rank ? sampleLevel : hotspotLevel
    }

    private func normalizedDrawingCoordinates(from coordinates: [RouteCoordinate]) -> [RouteCoordinate] {
        guard !coordinates.isEmpty else { return [] }
        var dedup: [RouteCoordinate] = [coordinates[0]]
        for c in coordinates.dropFirst() {
            if let last = dedup.last,
               GeoMath.nauticalMiles(fromLatitude: last.latitude, longitude: last.longitude,
                                     toLatitude: c.latitude, longitude: c.longitude) >= 8 {
                dedup.append(c)
            }
        }
        if let last = coordinates.last, dedup.last != last { dedup.append(last) }
        guard dedup.count > 36 else { return dedup }
        let stride = Double(dedup.count - 1) / 35.0
        var result: [RouteCoordinate] = []
        for i in 0..<36 {
            let c = dedup[Int((Double(i) * stride).rounded())]
            if result.last != c { result.append(c) }
        }
        return result
    }
}

private extension RiskLevel {
    var rank: Int {
        switch self { case .low: 0; case .moderate: 1; case .high: 2; case .severe: 3 }
    }
}
