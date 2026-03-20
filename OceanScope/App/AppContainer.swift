import Combine
import Foundation

@MainActor
final class AppContainer: ObservableObject {
    let configuration: AppConfiguration
    let persistence: PersistenceController
    let preferences: AppPreferencesStore
    let favoritesRepository: FavoritesRepository
    let pfzProvider: any PFZDataProviding
    let marineProvider: any MarineWeatherProviding
    let alertsProvider: any AlertsProviding
    let routeAnalysisProvider: any RouteAnalysisProviding

    init(
        configuration: AppConfiguration,
        persistence: PersistenceController,
        preferences: AppPreferencesStore,
        favoritesRepository: FavoritesRepository,
        pfzProvider: any PFZDataProviding,
        marineProvider: any MarineWeatherProviding,
        alertsProvider: any AlertsProviding,
        routeAnalysisProvider: any RouteAnalysisProviding
    ) {
        self.configuration = configuration
        self.persistence = persistence
        self.preferences = preferences
        self.favoritesRepository = favoritesRepository
        self.pfzProvider = pfzProvider
        self.marineProvider = marineProvider
        self.alertsProvider = alertsProvider
        self.routeAnalysisProvider = routeAnalysisProvider
    }

    static func makeDefault() -> AppContainer {
        makeContainer(inMemory: false, serviceBackend: .api)
    }

    static func makePreview() -> AppContainer {
        makeContainer(inMemory: true, serviceBackend: .mock)
    }

    private static func makeContainer(inMemory: Bool, serviceBackend: ServiceBackend) -> AppContainer {
        let configuration = AppConfiguration(
            serviceBackend: serviceBackend,
            api: AppConfiguration.default.api
        )
        let persistence = PersistenceController(inMemory: inMemory)
        let preferences = AppPreferencesStore(defaults: inMemory ? .previewSuite : .standard)
        let favoritesRepository = FavoritesRepository(modelContainer: persistence.modelContainer)
        let apiClient = APIClient(configuration: configuration.api)

        let pfzProvider: any PFZDataProviding
        let marineProvider: any MarineWeatherProviding
        let alertsProvider: any AlertsProviding
        let routeAnalysisProvider: any RouteAnalysisProviding

        switch configuration.serviceBackend {
        case .mock:
            pfzProvider = MockPFZDataService()
            marineProvider = MockMarineWeatherService()
            alertsProvider = MockAlertsService()
            routeAnalysisProvider = MockRouteAnalysisService()
        case .api:
            pfzProvider = APIPFZDataService(client: apiClient)
            marineProvider = APIMarineWeatherService(client: apiClient)
            alertsProvider = APIAlertsService(client: apiClient)
            routeAnalysisProvider = APIRouteAnalysisService(client: apiClient)
        }

        return AppContainer(
            configuration: configuration,
            persistence: persistence,
            preferences: preferences,
            favoritesRepository: favoritesRepository,
            pfzProvider: pfzProvider,
            marineProvider: marineProvider,
            alertsProvider: alertsProvider,
            routeAnalysisProvider: routeAnalysisProvider
        )
    }
}
