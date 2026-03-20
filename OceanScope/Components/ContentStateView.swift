import SwiftUI

struct ContentStateView: View {
    let state: ScreenState

    var body: some View {
        switch state {
        case .idle, .ready:
            EmptyView()
        case .loading:
            DashboardCard(title: "Loading", subtitle: "Fetching the latest ocean layers") {
                HStack(spacing: 12) {
                    ProgressView()
                        .tint(.white)
                    Text("Pulling the latest grid and summary data.")
                        .foregroundStyle(.white.opacity(0.78))
                        .font(.subheadline)
                }
            }
        case .empty:
            DashboardCard(title: "No Data", subtitle: "No layers matched the current selection") {
                Text("Try another date or switch back to bundled mock mode.")
                    .foregroundStyle(.white.opacity(0.78))
                    .font(.subheadline)
            }
        case let .failed(error):
            DashboardCard(title: error.title, subtitle: "The screen could not be refreshed") {
                Text(error.localizedDescription)
                    .foregroundStyle(.white.opacity(0.78))
                    .font(.subheadline)
            }
        }
    }
}
