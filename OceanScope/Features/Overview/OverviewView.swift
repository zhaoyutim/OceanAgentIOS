import SwiftUI

struct OverviewView: View {
    @ObservedObject var container: AppContainer
    @Binding var selectedTab: AppTab
    @EnvironmentObject private var preferences: AppPreferencesStore
    @StateObject private var viewModel: OverviewViewModel

    init(container: AppContainer, selectedTab: Binding<AppTab>) {
        self.container = container
        _selectedTab = selectedTab
        _viewModel = StateObject(
            wrappedValue: OverviewViewModel(
                pfzProvider: container.pfzProvider,
                marineProvider: container.marineProvider,
                alertsProvider: container.alertsProvider,
                favoritesRepository: container.favoritesRepository,
                preferences: container.preferences
            )
        )
    }

    var body: some View {
        ZStack {
            ScreenBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let note = viewModel.dataSourceNote {
                        banner(note)
                    }

                    if case .loading = viewModel.screenState, viewModel.pfzSnapshot == nil, viewModel.marineSnapshot == nil {
                        ContentStateView(state: viewModel.screenState)
                    }

                    DashboardCard(title: "Operations Overview", subtitle: viewModel.selectedDateLabel) {
                        HStack(alignment: .center) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Top PFZ Signal")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.68))
                                Text("\(viewModel.demoPFZScore)")
                                    .font(.system(size: 38, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("Demo PFZ Score")
                                    .foregroundStyle(.white.opacity(0.72))
                                    .font(.subheadline)
                            }

                            Spacer()

                            RiskBadge(summary: viewModel.navigationRisk)
                        }

                        VStack(spacing: 12) {
                            HStack(spacing: 12) {
                                quickAction(title: "Open PFZ", symbol: "waveform.path.ecg.rectangle") {
                                    selectedTab = .pfz
                                }
                                quickAction(title: "Open Navigation", symbol: "ferry.fill") {
                                    selectedTab = .navigation
                                }
                            }

                            Button {
                                selectedTab = .navigation
                            } label: {
                                HStack {
                                    Label("Auto Route Analysis", systemImage: "arrow.trianglehead.branch")
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding()
                                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    DashboardCard(title: "Marine Safety Posture", subtitle: viewModel.navigationRisk.headline) {
                        ForEach(viewModel.navigationRisk.factors, id: \.self) { factor in
                            Text("• \(factor)")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.76))
                        }
                    }

                    if let pfzSnapshot = viewModel.pfzSnapshot {
                        DashboardCard(title: "PFZ Snapshot", subtitle: pfzSnapshot.headline) {
                            MetricRow(label: "Region", value: pfzSnapshot.region.name)
                            MetricRow(label: "Active Layer", value: preferences.lastPFZLayer.presentation.title)
                            MetricRow(label: "Cells Loaded", value: "\(pfzSnapshot.points.count)")
                            MetricRow(label: "Model Date", value: pfzSnapshot.date.dashboardDateString)
                        }
                    }

                    if let marineSnapshot = viewModel.marineSnapshot {
                        DashboardCard(title: "Navigation Snapshot", subtitle: marineSnapshot.routeAdvisory) {
                            MetricRow(label: "Region", value: marineSnapshot.region.name)
                            MetricRow(label: "Active Layer", value: preferences.lastMarineLayer.presentation.title)
                            MetricRow(label: "Active Alerts", value: "\(viewModel.alerts.count)")
                            MetricRow(label: "Tracked Storms", value: "\(viewModel.storms.count)")
                        }
                    }

                    DashboardCard(title: "Favorites", subtitle: viewModel.favoriteSummary) {
                        NavigationLink {
                            FavoritesView(container: container)
                        } label: {
                            HStack {
                                Image(systemName: "heart.text.square.fill")
                                Text("Review Favorite Locations")
                                Spacer()
                                Image(systemName: "chevron.right")
                            }
                            .foregroundStyle(.white)
                            .padding()
                            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    if !viewModel.alerts.isEmpty {
                        DashboardCard(title: "Priority Alerts", subtitle: "Highest-severity active notices") {
                            ForEach(viewModel.alerts.prefix(3)) { alert in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(alert.title)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        Text(alert.severity.title)
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(alert.severity == .severe ? AppTheme.danger : AppTheme.warning)
                                    }
                                    Text(alert.summary)
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.74))
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }

                    if case .failed = viewModel.screenState {
                        ContentStateView(state: viewModel.screenState)
                    }
                }
                .padding()
            }
            .refreshable {
                await viewModel.load()
            }
        }
        .navigationTitle("OceanScope")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    FavoritesView(container: container)
                } label: {
                    Image(systemName: "heart.text.square")
                }
            }
        }
        .task {
            await viewModel.load()
        }
        .onChange(of: preferences.selectedDate) {
            Task { await viewModel.load() }
        }
    }

    private func quickAction(title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .foregroundStyle(.white)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func banner(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.info.opacity(0.18), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(AppTheme.info.opacity(0.4), lineWidth: 1)
            )
    }
}

#Preview {
    PreviewScaffold {
        NavigationStack {
            OverviewView(container: AppContainer.makePreview(), selectedTab: .constant(.overview))
        }
    }
}
