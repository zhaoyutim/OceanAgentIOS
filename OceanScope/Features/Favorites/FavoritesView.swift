import SwiftUI

struct FavoritesView: View {
    @ObservedObject var container: AppContainer
    @StateObject private var viewModel: FavoritesViewModel

    init(container: AppContainer) {
        self.container = container
        _viewModel = StateObject(wrappedValue: FavoritesViewModel(repository: container.favoritesRepository))
    }

    var body: some View {
        ZStack {
            ScreenBackground()

            Group {
                if viewModel.favorites.isEmpty {
                    ScrollView {
                        VStack {
                            ContentStateView(state: viewModel.screenState)
                                .padding()
                        }
                    }
                } else {
                    List {
                        ForEach(viewModel.favorites) { favorite in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(favorite.name)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Text(favorite.regionName)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.72))
                                Text(favorite.coordinateLabel)
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.64))
                                if let note = favorite.note {
                                    Text(note)
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.68))
                                }
                            }
                            .padding(.vertical, 8)
                            .listRowBackground(Color.clear)
                        }
                        .onDelete(perform: viewModel.delete)
                    }
                    .scrollContentBackground(.hidden)
                    .listStyle(.plain)
                }
            }
        }
        .navigationTitle("Favorites")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                EditButton()
                    .foregroundStyle(.white)
            }
        }
        .onAppear {
            viewModel.load()
        }
    }
}

#Preview {
    PreviewScaffold {
        NavigationStack {
            FavoritesView(container: AppContainer.makePreview())
        }
    }
}
