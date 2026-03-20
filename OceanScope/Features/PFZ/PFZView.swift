import MapKit
import SwiftUI

struct PFZView: View {
    private let hotspotVisualScaleFactor = 1.45
    @ObservedObject var container: AppContainer
    @EnvironmentObject private var preferences: AppPreferencesStore
    @StateObject private var viewModel: PFZViewModel
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var showingLegend = false
    @State private var controlsCollapsed = false
    @State private var metricsCollapsed = false
    @State private var panelsCollapsed = false

    init(container: AppContainer) {
        self.container = container
        _viewModel = StateObject(
            wrappedValue: PFZViewModel(
                provider: container.pfzProvider,
                favoritesRepository: container.favoritesRepository,
                preferences: container.preferences
            )
        )
    }

    var body: some View {
        MapSplitDashboardLayout {
            mapSection
        } bottomContent: {
            bottomContent
        }
        .navigationTitle("PFZ")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .sheet(item: $viewModel.selectedDetail) { detail in
            PFZPointDetailSheet(
                detail: detail,
                measurementSystem: preferences.measurementSystem,
                isFavorite: viewModel.isFavorite(detail.point)
            ) {
                viewModel.toggleFavorite(for: detail)
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingLegend) {
            LayerLegendScreen(
                title: "PFZ Legend",
                presentation: viewModel.selectedLayer.presentation,
                note: "The first release uses colored point cells as a lightweight overlay so real raster tiles, WMS, or server-rendered layers can be swapped in later."
            )
        }
        .task {
            await viewModel.load()
        }
        .onChange(of: viewModel.selectedLayer) {
            Task { await viewModel.load() }
        }
        .onChange(of: viewModel.selectedDate) {
            Task { await viewModel.load() }
        }
        .onChange(of: viewModel.snapshot?.region.id) {
            if let region = viewModel.hotspotFocusRegion {
                cameraPosition = .region(region)
            } else if let region = viewModel.snapshot?.region {
                cameraPosition = .region(region.coordinateRegion)
            }
        }
    }

    @ViewBuilder
    private var mapSection: some View {
        Group {
            if let snapshot = viewModel.snapshot {
                OceanPointMapView(
                    points: snapshot.points,
                    selectedPointID: viewModel.selectedDetail?.id,
                    presentation: viewModel.selectedLayer.presentation,
                    valueKey: viewModel.selectedLayer.rawValue,
                    valueScaleFactor: hotspotVisualScaleFactor,
                    defaultRegion: viewModel.hotspotFocusRegion ?? snapshot.region.coordinateRegion,
                    cameraPosition: $cameraPosition
                ) { point in
                    Task { await viewModel.select(point) }
                }
            } else {
                ZStack {
                    AppTheme.screenGradient
                    AppTheme.haloGradient
                    Image(systemName: "globe.europe.africa.fill")
                        .font(.system(size: 52, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.16))
                }
            }
        }
    }

    @ViewBuilder
    private var bottomContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let infoBanner = viewModel.infoBanner {
                bannerCard(infoBanner)
            }

            if let snapshot = viewModel.snapshot {
                controlsSection(snapshot)
                metricsSection
                panelsSection(snapshot)
            } else {
                ContentStateView(state: viewModel.screenState)
            }

            if case .failed = viewModel.screenState, viewModel.snapshot != nil {
                ContentStateView(state: viewModel.screenState)
            }
        }
    }

    private func controlsSection(_ snapshot: PFZSnapshot) -> some View {
        CollapsibleDashboardSection(
            title: "PFZ Controls",
            subtitle: "\(viewModel.selectedLayer.presentation.title) • \(snapshot.region.name)",
            collapsedSummary: "Controls minimized. Expand to adjust layer, date, or hotspot focus.",
            isCollapsed: controlsCollapsed
        ) {
            controlsCollapsed.toggle()
        } content: {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("PFZ Layer")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.66))
                    Text(viewModel.selectedLayer.presentation.title)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(snapshot.region.name)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.74))
                }

                Spacer()

                HStack(spacing: 8) {
                    Button {
                        showingLegend = true
                    } label: {
                        FloatingActionChip(title: "Legend", systemImage: "swatchpalette")
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        FavoritesView(container: container)
                    } label: {
                        FloatingActionChip(title: "Fav", systemImage: "heart.text.square")
                    }
                    .buttonStyle(.plain)

                    Button {
                        if let region = viewModel.hotspotFocusRegion {
                            cameraPosition = .region(region)
                        }
                    } label: {
                        FloatingActionChip(title: "Hot", systemImage: "scope")
                    }
                    .buttonStyle(.plain)
                }
            }

            ViewThatFits {
                HStack(spacing: 12) {
                    layerMenu
                    Spacer()
                    dateControl
                }

                VStack(alignment: .leading, spacing: 12) {
                    layerMenu
                    dateControl
                }
            }

            GradientLegendBar(configuration: viewModel.selectedLayer.presentation.legend)
        }
    }

    private var metricsSection: some View {
        CollapsibleDashboardSection(
            title: "PFZ Metrics",
            subtitle: "Hotspot score and habitat averages",
            collapsedSummary: "Four PFZ metric widgets are minimized.",
            isCollapsed: metricsCollapsed
        ) {
            metricsCollapsed.toggle()
        } content: {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    FloatingMetricWidget(
                        title: "Best PFZ",
                        value: UnitFormatter.string(for: viewModel.bestPFZScore, unit: .score, style: preferences.measurementSystem, precision: 0),
                        caption: "Demo score"
                    )
                    FloatingMetricWidget(
                        title: "Avg SST",
                        value: PFZLayerType.sst.formattedValue(viewModel.averageSST, style: preferences.measurementSystem),
                        caption: "Thermal envelope"
                    )
                    FloatingMetricWidget(
                        title: "Avg Chl-a",
                        value: PFZLayerType.chlorophyll.formattedValue(viewModel.averageChlorophyll, style: preferences.measurementSystem),
                        caption: "Productivity"
                    )
                    FloatingMetricWidget(
                        title: "Favorites",
                        value: "\(viewModel.favoriteKeys.count)",
                        caption: "Saved cells"
                    )
                }
            }
        }
    }

    private func panelsSection(_ snapshot: PFZSnapshot) -> some View {
        CollapsibleDashboardSection(
            title: "PFZ Panels",
            subtitle: "Layer summary, score logic, and operational notes",
            collapsedSummary: "PFZ analysis panels are minimized.",
            isCollapsed: panelsCollapsed
        ) {
            panelsCollapsed.toggle()
        } content: {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    FloatingMapPanel(title: "Layer Summary", subtitle: snapshot.headline) {
                        MetricRow(
                            label: "Best Demo PFZ Score",
                            value: UnitFormatter.string(for: viewModel.bestPFZScore, unit: .score, style: preferences.measurementSystem, precision: 0),
                            emphasized: true
                        )
                        MetricRow(
                            label: "Average SST",
                            value: PFZLayerType.sst.formattedValue(viewModel.averageSST, style: preferences.measurementSystem)
                        )
                        MetricRow(
                            label: "Average Chlorophyll",
                            value: PFZLayerType.chlorophyll.formattedValue(viewModel.averageChlorophyll, style: preferences.measurementSystem)
                        )
                        MetricRow(
                            label: "Favorite Locations",
                            value: "\(viewModel.favoriteKeys.count)"
                        )
                    }
                    .frame(width: 310, alignment: .leading)

                    FloatingMapPanel(title: "Demo PFZ Score", subtitle: "Transparent weighted formula") {
                        ForEach(viewModel.explanationFactors) { factor in
                            HStack(alignment: .top) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(factor.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.white)
                                    Text(factor.explanation)
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.7))
                                }

                                Spacer()

                                Text("\(Int((factor.weight * 100).rounded()))%")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(AppTheme.accent)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                    .frame(width: 320, alignment: .leading)

                    FloatingMapPanel(title: "Operational Notes", subtitle: "Context for tuna habitat interpretation") {
                        ForEach(snapshot.notes, id: \.self) { note in
                            Text("• \(note)")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.76))
                        }
                    }
                    .frame(width: 300, alignment: .leading)
                }
            }
        }
    }

    private var layerMenu: some View {
        Menu {
            Picker("PFZ Layer", selection: $viewModel.selectedLayer) {
                ForEach(PFZLayerType.allCases) { layer in
                    Label(layer.presentation.title, systemImage: layer.presentation.symbol).tag(layer)
                }
            }
        } label: {
            Label(viewModel.selectedLayer.presentation.title, systemImage: viewModel.selectedLayer.presentation.symbol)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .foregroundStyle(.white)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private var dateControl: some View {
        DatePicker("", selection: $viewModel.selectedDate, displayedComponents: .date)
            .labelsHidden()
            .tint(AppTheme.accent)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func bannerCard(_ text: String) -> some View {
        DashboardCard(title: "Feed Status", subtitle: "Current PFZ source") {
            Text(text)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.84))
        }
    }
}

#Preview {
    PreviewScaffold {
        NavigationStack {
            PFZView(container: AppContainer.makePreview())
        }
    }
}
