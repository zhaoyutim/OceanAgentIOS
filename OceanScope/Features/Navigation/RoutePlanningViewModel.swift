import Combine
import Foundation
import MapKit

struct RouteWaypointDraft: Identifiable, Hashable {
    let id: UUID
    var latitude: Double
    var longitude: Double

    init(id: UUID = UUID(), latitude: Double, longitude: Double) {
        self.id = id
        self.latitude = latitude
        self.longitude = longitude
    }

    init(coordinate: RouteCoordinate) {
        self.init(id: coordinate.id, latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    var routeCoordinate: RouteCoordinate {
        RouteCoordinate(id: id, longitude: longitude, latitude: latitude)
    }
}

@MainActor
final class RoutePlanningViewModel: ObservableObject {
    @Published var departureTime: Date
    @Published var speedKnots: Double
    @Published var samplePoints: Int
    @Published var waypoints: [RouteWaypointDraft]
    @Published private(set) var isDrawingRoute = false
    @Published private(set) var drawingPreviewCoordinates: [RouteCoordinate] = []
    @Published private(set) var result: RouteAnalysisResponse?
    @Published private(set) var screenState: ScreenState = .idle
    @Published private(set) var infoBanner: String?

    private let provider: any RouteAnalysisProviding
    private var hasLoaded = false

    init(provider: any RouteAnalysisProviding) {
        self.provider = provider
        departureTime = .defaultRouteDepartureTime
        speedKnots = 12
        samplePoints = 20
        waypoints = provider.defaultRoute.map(RouteWaypointDraft.init)
        infoBanner = provider.isMock ? "Mock fallback active. Route optimization and VLM reporting are synthesized locally for the demo." : "Connected to OceanAgent route optimization and backend VLM reporting."
    }

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        hasLoaded = true
        await analyze()
    }

    func analyze() async {
        screenState = .loading

        do {
            let request = try buildRequest()
            let response = try await provider.analyzeRoute(request)
            result = response
            screenState = response.samples.isEmpty ? .empty : .ready
            infoBanner = provider.isMock ? "Mock fallback active. Route optimization and VLM reporting are synthesized locally for the demo." : "OceanAgent route optimizer and VLM report completed through the local backend."
        } catch {
            screenState = .failed(AppErrorState.from(error))
        }
    }

    func resetDemoRoute() {
        departureTime = .defaultRouteDepartureTime
        speedKnots = 12
        samplePoints = 20
        waypoints = provider.defaultRoute.map(RouteWaypointDraft.init)
        drawingPreviewCoordinates = []
        isDrawingRoute = false
        invalidateAnalysis(message: "Demo route restored. Run the analyzer to refresh the route assessment.")
    }

    func addWaypoint() {
        let seed = waypoints.last ?? RouteWaypointDraft(latitude: 19, longitude: 160)
        waypoints.append(
            RouteWaypointDraft(
                latitude: min(seed.latitude + 2.4, 85),
                longitude: min(seed.longitude + 3.2, 179)
            )
        )
    }

    func removeWaypoint(at index: Int) {
        guard waypoints.count > 2, waypoints.indices.contains(index) else { return }
        waypoints.remove(at: index)
    }

    func moveWaypoint(at index: Int, by offset: Int) {
        let destination = index + offset
        guard waypoints.indices.contains(index), waypoints.indices.contains(destination) else { return }
        let waypoint = waypoints.remove(at: index)
        waypoints.insert(waypoint, at: destination)
    }

    var setupSubtitle: String {
        "\(provider.providerName) • \(provider.isMock ? "Preview Mode" : "Live Backend")"
    }

    var routeCoordinates: [RouteCoordinate] {
        waypoints.map(\.routeCoordinate)
    }

    var displayedRouteCoordinates: [RouteCoordinate] {
        if isDrawingRoute, !drawingPreviewCoordinates.isEmpty {
            return drawingPreviewCoordinates
        }
        return routeCoordinates
    }

    var hasAnalyzableRoute: Bool {
        routeCoordinates.count >= 2 && !isDrawingRoute
    }

    var canCommitDrawingRoute: Bool {
        drawingPreviewCoordinates.count >= 2
    }

    var routeSummaryTitle: String {
        if isDrawingRoute {
            return drawingPreviewCoordinates.count >= 2 ? "Preview Route" : "Drawing Mode Armed"
        }
        return routeCoordinates.count >= 2 ? "Current Route" : "No Route Loaded"
    }

    var routeSummaryText: String {
        if isDrawingRoute {
            if drawingPreviewCoordinates.count >= 2 {
                return "Previewing a newly drawn route with \(drawingPreviewCoordinates.count) sampled points."
            }
            return "Drag one finger directly on the map to sketch the route. Two-finger pinch still zooms the map."
        }

        guard routeCoordinates.count >= 2 else {
            return "Use Draw on Map to sketch a route, or restore the demo route as a starting point."
        }

        return "The current route contains \(routeCoordinates.count) control points and is ready for backend analysis."
    }

    var routeStartLabel: String {
        displayedRouteCoordinates.first?.displayLabel ?? "Not set"
    }

    var routeEndLabel: String {
        displayedRouteCoordinates.last?.displayLabel ?? "Not set"
    }

    var routePointCountLabel: String {
        "\(displayedRouteCoordinates.count)"
    }

    var routePreviewBadge: String {
        isDrawingRoute ? "Drawing" : "Ready"
    }

    var optimizedRouteCoordinates: [RouteCoordinate] {
        result?.optimizedRouteCoords ?? []
    }

    var hotspotCount: Int {
        result?.riskHotspots.count ?? 0
    }

    var routeStatusTitle: String {
        let rawValue = result?.optimizedRouteMeta.status ?? "awaiting_analysis"
        return rawValue
            .replacingOccurrences(of: "_", with: " ")
            .capitalized
    }

    var distanceSavedKM: Double {
        guard let result else { return 0 }
        return max(result.routeMeta.lengthKM - result.optimizedRouteMeta.lengthKM, 0)
    }

    var timeSavedHours: Double {
        guard let result else { return 0 }
        return max(result.routeMeta.totalHours - result.optimizedRouteMeta.totalHours, 0)
    }

    var peakRiskScore: Int {
        Int(((result?.samples.map(\.riskScore).max() ?? 0) * 100).rounded())
    }

    var riskSummary: RiskSummary {
        guard let result else {
            return RiskSummary(
                score: 0,
                level: .low,
                headline: "Route analysis is waiting for a valid route submission.",
                factors: ["Add or adjust waypoints, then run the route optimizer."]
            )
        }

        let peakSample = result.samples.max(by: { $0.riskScore < $1.riskScore })
        let peakLevel = highestRiskLevel(
            sampleLevel: peakSample?.riskLevel ?? .low,
            hotspotLevel: result.riskHotspots.map(\.riskLevel).max(by: { $0.rank < $1.rank }) ?? .low
        )
        let factors = Array(
            Set(
                result.riskHotspots.flatMap(\.reasons) +
                (peakSample?.riskReasons ?? [])
            )
        )
        .sorted()

        let headline: String
        switch peakLevel {
        case .low:
            headline = "The planned route is broadly operable under the current sampled conditions."
        case .moderate:
            headline = "Moderate exposure appears along the route. Maintain tighter watch thresholds."
        case .high:
            headline = "Elevated risk corridors require active route review and deck readiness."
        case .severe:
            headline = "Severe route exposure was detected. Do not dispatch without mitigation."
        }

        return RiskSummary(
            score: peakRiskScore,
            level: peakLevel,
            headline: headline,
            factors: Array(factors.prefix(4)).isEmpty ? ["No elevated route factors were returned by the analyzer."] : Array(factors.prefix(4))
        )
    }

    var trendSeries: [TrendSeries] {
        guard let result else { return [] }

        return [
            makeTrendSeries(title: "Wind Trend", unitKind: .speed, colorHex: "78B6FF", precision: 1, values: result.samples.map { ($0.timestamp, $0.windSpeedMPS) }),
            makeTrendSeries(title: "Wave Height Trend", unitKind: .depth, colorHex: "4FD4A3", precision: 1, values: result.samples.map { ($0.timestamp, $0.waveHeightM) }),
            makeTrendSeries(title: "Current Trend", unitKind: .speed, colorHex: "F4C56A", precision: 1, values: result.samples.map { ($0.timestamp, $0.currentSpeedMPS) }),
            makeTrendSeries(title: "SST Trend", unitKind: .temperature, colorHex: "FF8A65", precision: 1, values: result.samples.map { ($0.timestamp, $0.sstC) })
        ]
    }

    var topHotspots: [RouteRiskHotspot] {
        Array((result?.riskHotspots ?? []).sorted { $0.riskScore > $1.riskScore }.prefix(3))
    }

    var topSamples: [RouteAnalysisSample] {
        Array((result?.samples ?? []).sorted { $0.riskScore > $1.riskScore }.prefix(4))
    }

    var mapRegion: MKCoordinateRegion {
        let coordinates = (
            displayedRouteCoordinates.map(\.coordinate) +
            optimizedRouteCoordinates.map(\.coordinate) +
            (result?.riskHotspots.map(\.coordinate) ?? [])
        )

        guard !coordinates.isEmpty else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 11, longitude: 140),
                span: MKCoordinateSpan(latitudeDelta: 28, longitudeDelta: 50)
            )
        }

        let latitudes = coordinates.map(\.latitude)
        let longitudes = coordinates.map(\.longitude)

        let minLatitude = latitudes.min() ?? 0
        let maxLatitude = latitudes.max() ?? 0
        let minLongitude = longitudes.min() ?? 0
        let maxLongitude = longitudes.max() ?? 0

        let latitudePadding = max((maxLatitude - minLatitude) * 0.45, 3.0)
        let longitudePadding = max((maxLongitude - minLongitude) * 0.45, 4.0)

        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: (minLatitude + maxLatitude) / 2,
                longitude: (minLongitude + maxLongitude) / 2
            ),
            span: MKCoordinateSpan(
                latitudeDelta: min(max(maxLatitude - minLatitude + latitudePadding, 6.0), 150),
                longitudeDelta: min(max(maxLongitude - minLongitude + longitudePadding, 8.0), 320)
            )
        )
    }

    private func buildRequest() throws -> RouteAnalysisRequest {
        let coordinates = routeCoordinates
        guard coordinates.count >= 2 else {
            throw AppErrorState.emptyData("At least two route waypoints are required before analysis can run.")
        }

        let invalidWaypoint = coordinates.first {
            !(-90 ... 90).contains($0.latitude) || !(-180 ... 180).contains($0.longitude)
        }

        if invalidWaypoint != nil {
            throw AppErrorState.emptyData("Waypoint latitude must stay within -90 to 90 and longitude within -180 to 180.")
        }

        return RouteAnalysisRequest(
            lineCoords: coordinates,
            speedKnots: speedKnots,
            samplePoints: samplePoints,
            startTimeUTC: departureTime
        )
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
        let normalizedCoordinates = normalizedDrawingCoordinates(from: drawingPreviewCoordinates)
        guard normalizedCoordinates.count >= 2 else {
            infoBanner = "The drawn route needs at least a departure and destination segment before it can be used."
            return
        }

        waypoints = normalizedCoordinates.map(RouteWaypointDraft.init)
        drawingPreviewCoordinates = []
        isDrawingRoute = false
        invalidateAnalysis(message: "Route geometry updated from the map sketch. Run analysis to refresh optimization and VLM reporting.")
    }

    func cancelDrawingRoute() {
        drawingPreviewCoordinates = []
        isDrawingRoute = false
        restoreInfoBanner()
    }

    func clearCurrentRoute() {
        drawingPreviewCoordinates = []
        isDrawingRoute = false
        waypoints = []
        invalidateAnalysis(message: "Route cleared. Draw a new line on the map before running analysis.")
    }

    private func makeTrendSeries(
        title: String,
        unitKind: LayerUnitKind,
        colorHex: String,
        precision: Int,
        values: [(Date, Double)]
    ) -> TrendSeries {
        TrendSeries(
            title: title,
            unitKind: unitKind,
            colorHex: colorHex,
            precision: precision,
            points: values.map { TrendPoint(timestamp: $0.0, value: $0.1) }
        )
    }

    private func highestRiskLevel(sampleLevel: RiskLevel, hotspotLevel: RiskLevel) -> RiskLevel {
        sampleLevel.rank >= hotspotLevel.rank ? sampleLevel : hotspotLevel
    }

    private func invalidateAnalysis(message: String) {
        result = nil
        screenState = .idle
        infoBanner = message
    }

    private func restoreInfoBanner() {
        if let result {
            infoBanner = provider.isMock ? "Mock route analysis is loaded. Draw a new line and rerun analysis whenever the route changes." : "OceanAgent route optimization and VLM report are loaded. Draw a new line and rerun analysis to refresh."
            screenState = result.samples.isEmpty ? .empty : .ready
        } else {
            infoBanner = provider.isMock ? "Mock fallback active. Route optimization and VLM reporting are synthesized locally for the demo." : "Connected to OceanAgent route optimization and backend VLM reporting."
            if case .failed = screenState {
                return
            }
            screenState = waypoints.count >= 2 ? .idle : .empty
        }
    }

    private func normalizedDrawingCoordinates(from coordinates: [RouteCoordinate]) -> [RouteCoordinate] {
        guard !coordinates.isEmpty else { return [] }

        var deduplicated: [RouteCoordinate] = [coordinates[0]]
        for coordinate in coordinates.dropFirst() {
            guard let last = deduplicated.last else { continue }
            let separation = GeoMath.nauticalMiles(
                fromLatitude: last.latitude,
                longitude: last.longitude,
                toLatitude: coordinate.latitude,
                longitude: coordinate.longitude
            )

            if separation >= 8 {
                deduplicated.append(coordinate)
            }
        }

        if let last = coordinates.last, deduplicated.last != last {
            deduplicated.append(last)
        }

        let maximumPointCount = 36
        guard deduplicated.count > maximumPointCount else { return deduplicated }

        let stride = Double(deduplicated.count - 1) / Double(maximumPointCount - 1)
        let reduced = (0 ..< maximumPointCount).map { index in
            deduplicated[Int((Double(index) * stride).rounded())]
        }

        var uniqueCoordinates: [RouteCoordinate] = []
        for coordinate in reduced {
            if uniqueCoordinates.last != coordinate {
                uniqueCoordinates.append(coordinate)
            }
        }
        return uniqueCoordinates
    }
}

private extension RiskLevel {
    var rank: Int {
        switch self {
        case .low:
            0
        case .moderate:
            1
        case .high:
            2
        case .severe:
            3
        }
    }
}
