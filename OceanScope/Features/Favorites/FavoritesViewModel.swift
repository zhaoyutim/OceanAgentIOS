import Combine
import Foundation

@MainActor
final class FavoritesViewModel: ObservableObject {
    @Published private(set) var favorites: [FavoriteLocation] = []
    @Published private(set) var screenState: ScreenState = .idle

    private let repository: FavoritesRepository

    init(repository: FavoritesRepository) {
        self.repository = repository
    }

    func load() {
        do {
            favorites = try repository.fetchFavorites()
            screenState = favorites.isEmpty ? .empty : .ready
        } catch {
            screenState = .failed(AppErrorState.from(error))
        }
    }

    func delete(at offsets: IndexSet) {
        do {
            try repository.delete(at: offsets, from: favorites)
            load()
        } catch {
            screenState = .failed(AppErrorState.from(error))
        }
    }
}
