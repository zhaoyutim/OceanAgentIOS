import SwiftUI

struct FavoriteActionButton: View {
    let isFavorite: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(isFavorite ? "Saved" : "Save Location", systemImage: isFavorite ? "heart.fill" : "heart")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .foregroundStyle(isFavorite ? AppTheme.danger : .white)
                .background(.white.opacity(0.08), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}
