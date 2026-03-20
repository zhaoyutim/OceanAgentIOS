import Combine
import Foundation
import MapKit

@MainActor
final class PFZViewModel: ObservableObject {
    @Published var selectedLayer: PFZLayerType {
        didSet { preferences.lastPFZLayer = selectedLayer }
    }
    @Published var selectedDate: Date {
        didSet { preferences.selectedDate = selectedDate.startOfDay }
    }
    @Published private(set) var snapshot: PFZSnapshot?
    @Published private(set) var screenState: ScreenState = .idle
    @Published private(set) var infoBanner: String?
    @Published private(set) var favoriteKeys = Set<String>()
    @Published var selectedDetail: PFZPointDetail?

    private let provider: any PFZDataProviding
    private let favoritesRepository: FavoritesRepository
    private let preferences: AppPreferencesStore

    init(
        provider: any PFZDataProviding,
        favoritesRepository: FavoritesRepository,
        preferences: AppPreferencesStore
    ) {
        self.provider = provider
        self.favoritesRepository = favoritesRepository
        self.preferences = preferences
        _selectedLayer = Published(initialValue: preferences.lastPFZLayer)
        _selectedDate = Published(initialValue: preferences.selectedDate)
        applyPreferredVisualizationContextIfNeeded()
    }

    func load() async {
        screenState = .loading

        do {
            let snapshot = try await provider.fetchGrid(date: selectedDate, layer: selectedLayer)
            self.snapshot = snapshot
            infoBanner = provider.isMock ? "Mock fallback active. These PFZ layers are coming from bundled sample JSON." : nil
            refreshFavorites()
            screenState = snapshot.isEmpty ? .empty : .ready
        } catch {
            screenState = .failed(AppErrorState.from(error))
        }
    }

    func select(_ point: OceanGridPoint) async {
        do {
            selectedDetail = try await provider.fetchPoint(latitude: point.latitude, longitude: point.longitude, date: selectedDate)
        } catch {
            screenState = .failed(AppErrorState.from(error))
        }
    }

    func toggleFavorite(for detail: PFZPointDetail) {
        do {
            _ = try favoritesRepository.toggleFavorite(
                name: detail.point.label ?? "PFZ Cell",
                latitude: detail.point.latitude,
                longitude: detail.point.longitude,
                regionName: snapshot?.region.name ?? "PFZ Region",
                note: "Saved from PFZ layer \(selectedLayer.presentation.title)"
            )
            refreshFavorites()
        } catch {
            screenState = .failed(AppErrorState.from(error))
        }
    }

    func isFavorite(_ point: OceanGridPoint) -> Bool {
        favoriteKeys.contains(pointKey(latitude: point.latitude, longitude: point.longitude))
    }

    var explanationFactors: [ScoreFactor] {
        selectedDetail?.factors ?? PFZScoringEngine.guideFactors()
    }

    var averageSST: Double {
        averageValue(for: .sst)
    }

    var averageChlorophyll: Double {
        averageValue(for: .chlorophyll)
    }

    var bestPFZScore: Double {
        snapshot?.points.compactMap { $0.value(for: .pfzScore) }.max() ?? 0
    }

    var hotspotFocusRegion: MKCoordinateRegion? {
        guard let snapshot else { return nil }

        let scoredPoints = snapshot.points.compactMap { point -> (OceanGridPoint, Double)? in
            guard let score = point.value(for: .pfzScore) else { return nil }
            return (point, score)
        }
        guard !scoredPoints.isEmpty else {
            return snapshot.region.coordinateRegion
        }

        let bestScore = scoredPoints.map { $0.1 }.max() ?? 0
        let sortedScores = scoredPoints.map { $0.1 }.sorted()
        let thresholdIndex = max(0, Int(Double(sortedScores.count - 1) * 0.78))
        let threshold = max(bestScore - 10, sortedScores[thresholdIndex])
        let hotspotPoints = scoredPoints
            .filter { $0.1 >= threshold }
            .map { $0.0 }

        guard !hotspotPoints.isEmpty else {
            return snapshot.region.coordinateRegion
        }

        let latitudes = hotspotPoints.map(\.latitude)
        let longitudes = hotspotPoints.map(\.longitude)
        let minimumLatitude = latitudes.min() ?? snapshot.region.centerLatitude
        let maximumLatitude = latitudes.max() ?? snapshot.region.centerLatitude
        let minimumLongitude = longitudes.min() ?? snapshot.region.centerLongitude
        let maximumLongitude = longitudes.max() ?? snapshot.region.centerLongitude
        let latitudeSpan = max(maximumLatitude - minimumLatitude, 3.8)
        let longitudeSpan = max(maximumLongitude - minimumLongitude, 5.6)

        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: (minimumLatitude + maximumLatitude) / 2,
                longitude: (minimumLongitude + maximumLongitude) / 2
            ),
            span: MKCoordinateSpan(
                latitudeDelta: min(latitudeSpan * 1.35, snapshot.region.latitudeDelta * 0.84),
                longitudeDelta: min(longitudeSpan * 1.35, snapshot.region.longitudeDelta * 0.84)
            )
        )
    }

    private func averageValue(for layer: PFZLayerType) -> Double {
        guard let snapshot else { return 0 }
        let values = snapshot.points.compactMap { $0.value(for: layer) }
        guard !values.isEmpty else { return 0 }
        return values.reduce(0, +) / Double(values.count)
    }

    private func refreshFavorites() {
        do {
            favoriteKeys = Set(try favoritesRepository.fetchFavorites().map {
                pointKey(latitude: $0.latitude, longitude: $0.longitude)
            })
        } catch {
            favoriteKeys = []
        }
    }

    private func pointKey(latitude: Double, longitude: Double) -> String {
        String(format: "%.2f:%.2f", latitude, longitude)
    }

    private func applyPreferredVisualizationContextIfNeeded() {
        guard !provider.isMock else { return }

        let preferredStart = Date.defaultPFZVisualizationDate.startOfDay
        let preferredEnd = Calendar.current.date(byAdding: .day, value: 5, to: preferredStart) ?? preferredStart

        if selectedDate < preferredStart || selectedDate > preferredEnd {
            selectedDate = preferredStart
            selectedLayer = .pfzScore
        }
    }
}
