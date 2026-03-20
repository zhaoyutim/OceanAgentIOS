import SwiftUI

enum AppTab: Hashable {
    case overview
    case pfz
    case navigation
    case settings
}

struct RootTabView: View {
    @ObservedObject var container: AppContainer
    @State private var selectedTab: AppTab = .overview

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                OverviewView(container: container, selectedTab: $selectedTab)
            }
            .tabItem {
                Label("Overview", systemImage: "square.grid.2x2.fill")
            }
            .tag(AppTab.overview)

            NavigationStack {
                PFZView(container: container)
            }
            .tabItem {
                Label("PFZ", systemImage: "waveform.path.ecg.rectangle")
            }
            .tag(AppTab.pfz)

            NavigationStack {
                MarineNavigationView(container: container)
            }
            .tabItem {
                Label("Navigation", systemImage: "ferry.fill")
            }
            .tag(AppTab.navigation)

            NavigationStack {
                SettingsView(container: container)
            }
            .tabItem {
                Label("Settings", systemImage: "gearshape.fill")
            }
            .tag(AppTab.settings)
        }
        .tint(AppTheme.accent)
    }
}

#Preview {
    PreviewScaffold {
        RootTabView(container: AppContainer.makePreview())
    }
}
