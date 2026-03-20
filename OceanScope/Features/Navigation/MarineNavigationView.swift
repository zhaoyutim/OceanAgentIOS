import MapKit
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

private enum NavigationMapFocus: String, Hashable {
    case marineWeather
    case routePlanner
}

struct MarineNavigationView: View {
    private let navScaleFactor = 1.05
    @ObservedObject var container: AppContainer
    @EnvironmentObject private var preferences: AppPreferencesStore
    @StateObject private var viewModel: MarineNavigationViewModel
    @State private var mapFocus: NavigationMapFocus = .marineWeather

    // Marine weather map camera
    @State private var cameraPosition: MapCameraPosition = .automatic
    // Route planning map region (passed as @Binding to RouteAnalysisMapView)
    @State private var routeMapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 11, longitude: 140),
        span: MKCoordinateSpan(latitudeDelta: 28, longitudeDelta: 50)
    )

    @State private var showingLegend = false

    // Marine Weather collapse states
    @State private var controlsCollapsed = false
    @State private var metricsCollapsed = false
    @State private var panelsCollapsed = false
    @State private var routeWorkspaceCollapsed = false

    // Route analysis collapse states
    @State private var routeSetupCollapsed = false
    @State private var routeKPIsCollapsed = false
    @State private var routeReportCollapsed = false
    @State private var routeChartsCollapsed = false
    @State private var routeHotspotsCollapsed = false

    init(container: AppContainer) {
        self.container = container
        _viewModel = StateObject(
            wrappedValue: MarineNavigationViewModel(
                provider: container.marineProvider,
                alertsProvider: container.alertsProvider,
                routeProvider: container.routeAnalysisProvider,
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
        .navigationTitle("Navigation")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await viewModel.load() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .sheet(item: $viewModel.selectedDetail) { detail in
            MarinePointDetailSheet(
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
                title: mapFocus == .marineWeather ? "Navigation Legend" : "Route Legend",
                presentation: viewModel.selectedLayer.presentation,
                note: mapFocus == .marineWeather
                    ? "The navigation map uses colored point cells, ready for future raster and route-aware overlays."
                    : "Route layers: solid = planned path, dashed = optimized path, circles = risk hotspot corridors."
            )
        }
        .task { await viewModel.load() }
        .onChange(of: viewModel.selectedLayer) { Task { await viewModel.load() } }
        .onChange(of: viewModel.selectedDate)  { Task { await viewModel.load() } }
        .onChange(of: viewModel.snapshot?.region.id) {
            if let region = viewModel.snapshot?.region {
                cameraPosition = .region(region.coordinateRegion)
            }
        }
        .onChange(of: viewModel.routeResult?.optimizedRouteCoords.count) {
            if viewModel.routeResult != nil {
                routeMapRegion = viewModel.routeMapRegion
            }
        }
    }

    // MARK: - Map

    @ViewBuilder
    private var mapSection: some View {
        switch mapFocus {
        case .marineWeather:
            if let snapshot = viewModel.snapshot {
                OceanPointMapView(
                    points: snapshot.points,
                    selectedPointID: viewModel.selectedDetail?.id,
                    presentation: viewModel.selectedLayer.presentation,
                    valueKey: viewModel.selectedLayer.rawValue,
                    valueScaleFactor: navScaleFactor,
                    defaultRegion: snapshot.region.coordinateRegion,
                    cameraPosition: $cameraPosition
                ) { point in
                    Task { await viewModel.select(point) }
                }
            } else {
                mapPlaceholder
            }
        case .routePlanner:
            RouteAnalysisMapView(
                routeCoordinates: viewModel.routeCoordinates,
                drawingPreviewCoordinates: viewModel.drawingPreviewCoordinates,
                optimizedRouteCoordinates: viewModel.optimizedRouteCoordinates,
                hotspots: viewModel.routeResult?.riskHotspots ?? [],
                isDrawingRoute: viewModel.isDrawingRoute,
                region: $routeMapRegion,
                onDrawingPreviewChanged: { viewModel.updateDrawingPreview($0) }
            )
        }
    }

    private var mapPlaceholder: some View {
        ZStack {
            AppTheme.screenGradient
            AppTheme.haloGradient
            Image(systemName: "sailboat.circle.fill")
                .font(.system(size: 54, weight: .semibold))
                .foregroundStyle(.white.opacity(0.16))
        }
    }

    // MARK: - Bottom Content

    @ViewBuilder
    private var bottomContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let banner = viewModel.infoBanner {
                bannerCard(banner)
            }

            mapFocusSection
            marineWeatherContent
            autoRouteContent
        }
    }

    // MARK: - Map Focus

    private var mapFocusSection: some View {
        CollapsibleDashboardSection(
            title: "Workspace",
            subtitle: mapFocus == .marineWeather ? "Marine conditions map" : "Route planning map",
            collapsedSummary: "Workspace controls are minimized.",
            isCollapsed: routeWorkspaceCollapsed
        ) {
            routeWorkspaceCollapsed.toggle()
        } content: {
            Text("Navigation conditions and route analysis now live in one dashboard. Switch the map focus as needed, then run analysis to append the generated report below.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.76))

            HStack(spacing: 0) {
                mapFocusTab(
                    title: "Marine Map",
                    icon: "point.topleft.down.curvedto.point.bottomright.up",
                    active: mapFocus == .marineWeather
                ) {
                    mapFocus = .marineWeather
                }
                mapFocusTab(
                    title: "Route Map",
                    icon: "arrow.trianglehead.branch",
                    active: mapFocus == .routePlanner
                ) {
                    mapFocus = .routePlanner
                    routeMapRegion = viewModel.routeMapRegion
                }
            }
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(.white.opacity(0.1), lineWidth: 1)
            )
        }
    }

    private func mapFocusTab(title: String, icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .foregroundStyle(active ? .black.opacity(0.85) : .white.opacity(0.65))
                .background(
                    active ? AppTheme.accent : Color.clear,
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
                .padding(3)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.18), value: active)
    }

    // MARK: - Marine Weather Content

    @ViewBuilder
    private var marineWeatherContent: some View {
        if let snapshot = viewModel.snapshot {
            marineControlsSection(snapshot)
            marineMetricsSection
            marinePanelsSection(snapshot)
        } else {
            ContentStateView(state: viewModel.marineScreenState)
        }

        if case .failed = viewModel.marineScreenState, viewModel.snapshot != nil {
            ContentStateView(state: viewModel.marineScreenState)
        }
    }

    private func marineControlsSection(_ snapshot: MarineSnapshot) -> some View {
        CollapsibleDashboardSection(
            title: "Navigation Controls",
            subtitle: "\(viewModel.selectedLayer.presentation.title) • \(snapshot.region.name)",
            collapsedSummary: "Controls minimized. Expand to adjust the active layer and date.",
            isCollapsed: controlsCollapsed
        ) {
            controlsCollapsed.toggle()
        } content: {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Navigation Layer")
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
                VStack(alignment: .trailing, spacing: 10) {
                    RiskBadge(summary: viewModel.marineRiskSummary)
                    HStack(spacing: 8) {
                        Button { showingLegend = true } label: {
                            FloatingActionChip(title: "Legend", systemImage: "swatchpalette")
                        }
                        .buttonStyle(.plain)
                        NavigationLink {
                            FavoritesView(container: container)
                        } label: {
                            FloatingActionChip(title: "Fav", systemImage: "heart.text.square")
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            ViewThatFits {
                HStack(spacing: 12) { layerMenu; Spacer(); dateControl }
                VStack(alignment: .leading, spacing: 12) { layerMenu; dateControl }
            }
            GradientLegendBar(configuration: viewModel.selectedLayer.presentation.legend)
        }
    }

    private var marineMetricsSection: some View {
        CollapsibleDashboardSection(
            title: "Navigation Metrics",
            subtitle: "Regional peaks and alert counts",
            collapsedSummary: "Four navigation metric widgets are minimized.",
            isCollapsed: metricsCollapsed
        ) {
            metricsCollapsed.toggle()
        } content: {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    FloatingMetricWidget(title: "Max Wind",
                        value: MarineLayerType.windSpeed.formattedValue(viewModel.maxWindSpeed, style: preferences.measurementSystem),
                        caption: "Regional peak")
                    FloatingMetricWidget(title: "Max Wave",
                        value: MarineLayerType.waveHeight.formattedValue(viewModel.maxWaveHeight, style: preferences.measurementSystem),
                        caption: "Sea-state peak")
                    FloatingMetricWidget(title: "Alerts", value: "\(viewModel.alerts.count)", caption: "Active warnings")
                    FloatingMetricWidget(title: "Storms", value: "\(viewModel.storms.count)", caption: "Tracked systems")
                }
            }
        }
    }

    private func marinePanelsSection(_ snapshot: MarineSnapshot) -> some View {
        CollapsibleDashboardSection(
            title: "Navigation Panels",
            subtitle: "Safety dashboard, storms, alerts, and route outlook",
            collapsedSummary: "Navigation analysis panels are minimized.",
            isCollapsed: panelsCollapsed
        ) {
            panelsCollapsed.toggle()
        } content: {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    FloatingMapPanel(title: "Safety Dashboard", subtitle: snapshot.headline) {
                        MetricRow(label: "Peak Wind",
                            value: MarineLayerType.windSpeed.formattedValue(viewModel.maxWindSpeed, style: preferences.measurementSystem),
                            emphasized: true)
                        MetricRow(label: "Peak Wave Height",
                            value: MarineLayerType.waveHeight.formattedValue(viewModel.maxWaveHeight, style: preferences.measurementSystem))
                        MetricRow(label: "Active Alerts", value: "\(viewModel.alerts.count)")
                        MetricRow(label: "Favorite Locations", value: "\(viewModel.favoriteKeys.count)")
                    }
                    .frame(width: 300, alignment: .leading)

                    FloatingMapPanel(title: "Storm Tracker", subtitle: "Current tropical systems") {
                        if viewModel.storms.isEmpty {
                            Text("No active tropical systems are currently tracked.")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.74))
                        } else {
                            ForEach(viewModel.storms) { storm in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(storm.name).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                        Spacer()
                                        Text(storm.category.title).font(.caption.weight(.bold)).foregroundStyle(AppTheme.warning)
                                    }
                                    MetricRow(label: "Max Wind", value: "\(Int(storm.maxWindKnots)) kt")
                                    MetricRow(label: "Movement", value: storm.movement)
                                    MetricRow(label: "Distance", value: "\(Int(storm.distanceFromFocusNM)) NM")
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    .frame(width: 320, alignment: .leading)

                    FloatingMapPanel(title: "Active Alerts", subtitle: "Operational warning stream") {
                        if viewModel.alerts.isEmpty {
                            Text("No active alerts in the current snapshot.")
                                .font(.subheadline).foregroundStyle(.white.opacity(0.74))
                        } else {
                            ForEach(viewModel.alerts.prefix(3)) { alert in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(alert.title).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                        Spacer()
                                        Text(alert.severity.title)
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(alert.severity == .severe ? AppTheme.danger : AppTheme.warning)
                                    }
                                    Text(alert.summary).font(.caption).foregroundStyle(.white.opacity(0.74))
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    .frame(width: 320, alignment: .leading)

                    FloatingMapPanel(title: "Route Outlook", subtitle: "OceanAgent route advisory") {
                        Text(viewModel.routeAdvisory)
                            .font(.subheadline).foregroundStyle(.white.opacity(0.76))
                        Button {
                            mapFocus = .routePlanner
                            routeMapRegion = viewModel.routeMapRegion
                        } label: {
                            Label("Open Route Map", systemImage: "arrow.trianglehead.branch")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppTheme.accent)
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)
                    }
                    .frame(width: 300, alignment: .leading)
                }
            }
        }
    }

    // MARK: - Auto Route Content

    @ViewBuilder
    private var autoRouteContent: some View {
        // Loading spinner while no result yet
        if case .loading = viewModel.routeScreenState, viewModel.routeResult == nil {
            ContentStateView(state: viewModel.routeScreenState)
        }

        routeSetupSection

        // Results appear here after analysis
        if let result = viewModel.routeResult {
            routeKPIsSection(result)
            routeReportSection(result)
            routeChartsSection
            routeHotspotsSection
        }

        if case .failed = viewModel.routeScreenState {
            ContentStateView(state: viewModel.routeScreenState)
        }
    }

    private var routeSetupSection: some View {
        CollapsibleDashboardSection(
            title: "Route Setup",
            subtitle: (viewModel.isMock ? "Preview Mode" : "Live Backend") + " • " + viewModel.routeStatusTitle,
            collapsedSummary: "Route inputs minimized. Expand to adjust waypoints and run analysis.",
            isCollapsed: routeSetupCollapsed
        ) {
            routeSetupCollapsed.toggle()
        } content: {
            // Header
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Auto Route Analysis")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text("Use the route map to sketch a path, then tap Run Analysis. Generated reports appear directly underneath this section.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.70))
                }
                Spacer()
                RiskBadge(summary: viewModel.routeRiskSummary)
            }

            // Route summary card
            DashboardCard(title: viewModel.routeSummaryTitle, subtitle: viewModel.routeSummaryText) {
                MetricRow(label: "Start",          value: viewModel.routeStartLabel, emphasized: true)
                MetricRow(label: "End",            value: viewModel.routeEndLabel)
                MetricRow(label: "Control Points", value: "\(viewModel.displayedRouteCoordinates.count)")
                MetricRow(label: "State",          value: viewModel.isDrawingRoute ? "Drawing" : "Ready")
            }

            // Departure time
            VStack(alignment: .leading, spacing: 8) {
                Text("Departure Time (UTC)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.7))
                DatePicker("", selection: $viewModel.departureTime, displayedComponents: [.date, .hourAndMinute])
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .tint(AppTheme.accent)
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            // Speed slider
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Transit Speed")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    Text(String(format: "%.1f kt", viewModel.speedKnots))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                }
                Slider(value: $viewModel.speedKnots, in: 6...24, step: 0.5).tint(AppTheme.accent)
            }

            // Sample density
            Stepper(value: $viewModel.samplePoints, in: 8...120, step: 4) {
                HStack {
                    Text("Sample Density")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    Text("\(viewModel.samplePoints) pts")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                }
            }
            .tint(AppTheme.accent)

            secondaryBtn("Focus Route Map", "scope") {
                mapFocus = .routePlanner
                routeMapRegion = viewModel.routeMapRegion
            }

            // Drawing mode buttons
            if viewModel.isDrawingRoute {
                ViewThatFits {
                    HStack(spacing: 10) {
                        primaryBtn("Finish Route", "checkmark.circle.fill", enabled: viewModel.canCommitDrawingRoute) { viewModel.finishDrawingRoute() }
                        secondaryBtn("Cancel", "xmark.circle") { viewModel.cancelDrawingRoute() }
                        secondaryBtn("Clear Sketch", "trash") { viewModel.updateDrawingPreview([]) }
                    }
                    VStack(spacing: 10) {
                        primaryBtn("Finish Route", "checkmark.circle.fill", enabled: viewModel.canCommitDrawingRoute) { viewModel.finishDrawingRoute() }
                        HStack(spacing: 10) {
                            secondaryBtn("Cancel", "xmark.circle") { viewModel.cancelDrawingRoute() }
                            secondaryBtn("Clear Sketch", "trash") { viewModel.updateDrawingPreview([]) }
                        }
                    }
                }
            } else {
                ViewThatFits {
                    HStack(spacing: 10) {
                        secondaryBtn("Draw on Map", "pencil.and.scribble") {
                            mapFocus = .routePlanner
                            viewModel.startRouteDrawing()
                        }
                        secondaryBtn("Demo Route", "arrow.uturn.backward") {
                            mapFocus = .routePlanner
                            viewModel.resetDemoRoute()
                            routeMapRegion = viewModel.routeMapRegion
                        }
                        secondaryBtn("Clear Route", "trash") {
                            mapFocus = .routePlanner
                            viewModel.clearCurrentRoute()
                        }
                    }
                    VStack(spacing: 10) {
                        secondaryBtn("Draw on Map", "pencil.and.scribble") {
                            mapFocus = .routePlanner
                            viewModel.startRouteDrawing()
                        }
                        HStack(spacing: 10) {
                            secondaryBtn("Demo Route", "arrow.uturn.backward") {
                                mapFocus = .routePlanner
                                viewModel.resetDemoRoute()
                                routeMapRegion = viewModel.routeMapRegion
                            }
                            secondaryBtn("Clear Route", "trash") {
                                mapFocus = .routePlanner
                                viewModel.clearCurrentRoute()
                            }
                        }
                    }
                }
            }

            // Run Analysis — primary CTA
            primaryBtn(
                "Run Analysis",
                "sparkles",
                enabled: viewModel.hasAnalyzableRoute && !(viewModel.routeScreenState == .loading)
            ) {
                Task { await runRouteAnalysis() }
            }
        }
    }

    // MARK: Route results sections (appear after Run Analysis)

    private func routeKPIsSection(_ result: RouteAnalysisResponse) -> some View {
        CollapsibleDashboardSection(
            title: "Optimization KPIs",
            subtitle: "\(viewModel.routeStatusTitle) • \(result.routeMeta.departureTimeUTC.dashboardDateTimeString)",
            collapsedSummary: "Route KPIs are minimized.",
            isCollapsed: routeKPIsCollapsed
        ) {
            routeKPIsCollapsed.toggle()
        } content: {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    FloatingMetricWidget(title: "Original",
                        value: kmText(result.routeMeta.lengthKM), caption: hrText(result.routeMeta.totalHours))
                    FloatingMetricWidget(title: "Optimized",
                        value: kmText(result.optimizedRouteMeta.lengthKM), caption: hrText(result.optimizedRouteMeta.totalHours))
                    FloatingMetricWidget(title: "Time Saved",
                        value: hrText(viewModel.timeSavedHours), caption: kmText(viewModel.distanceSavedKM))
                    FloatingMetricWidget(title: "Peak Risk",
                        value: "\(viewModel.peakRiskScore)/100", caption: viewModel.routeRiskSummary.level.title)
                    FloatingMetricWidget(title: "Hotspots",
                        value: "\(viewModel.hotspotCount)", caption: "\(result.optimizedRouteMeta.waypointCount) opt. pts")
                }
            }
            HStack(spacing: 12) {
                FloatingActionChip(title: viewModel.routeStatusTitle, systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                FloatingActionChip(title: String(format: "%.1f kt", result.routeMeta.speedKnots), systemImage: "speedometer")
            }
        }
    }

    private func routeReportSection(_ result: RouteAnalysisResponse) -> some View {
        CollapsibleDashboardSection(
            title: "VLM Route Report",
            subtitle: "Backend-generated narrative and environment plot",
            collapsedSummary: "The VLM report is minimized.",
            isCollapsed: routeReportCollapsed
        ) {
            routeReportCollapsed.toggle()
        } content: {
            Text(renderedMarkdown(result.analysis))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.82))
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)

            if let img = envPlotImage(from: result) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Environment Timeline")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.72))
                    img
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(.white.opacity(0.08), lineWidth: 1)
                        )
                }
            }
        }
    }

    private var routeChartsSection: some View {
        CollapsibleDashboardSection(
            title: "Timeline Charts",
            subtitle: "Along-track wind, wave, current, and SST samples",
            collapsedSummary: "Route timeline charts are minimized.",
            isCollapsed: routeChartsCollapsed
        ) {
            routeChartsCollapsed.toggle()
        } content: {
            ForEach(viewModel.trendSeries) { series in
                TimeSeriesChartCard(series: series, measurementSystem: preferences.measurementSystem)
            }
        }
    }

    private var routeHotspotsSection: some View {
        CollapsibleDashboardSection(
            title: "Hotspots and Sample Peaks",
            subtitle: "Highest-risk segments returned by the analyzer",
            collapsedSummary: "Hotspot and sample detail is minimized.",
            isCollapsed: routeHotspotsCollapsed
        ) {
            routeHotspotsCollapsed.toggle()
        } content: {
            if viewModel.topHotspots.isEmpty {
                Text("No elevated hotspots returned for the current route.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.74))
            } else {
                ForEach(viewModel.topHotspots) { hotspot in
                    FloatingMapPanel(title: "\(hotspot.riskLevel.title) Corridor",
                                     subtitle: hotspot.timeStartUTC.dashboardDateTimeString) {
                        MetricRow(label: "Center",
                            value: String(format: "%.2f°, %.2f°", hotspot.latitude, hotspot.longitude),
                            emphasized: true)
                        MetricRow(label: "Radius", value: kmText(hotspot.radiusKM))
                        MetricRow(label: "Risk", value: "\(Int((hotspot.riskScore * 100).rounded()))/100")
                        Text(hotspot.reasons.joined(separator: " "))
                            .font(.caption).foregroundStyle(.white.opacity(0.70))
                    }
                }
            }

            if !viewModel.topSamples.isEmpty {
                DashboardCard(title: "Peak Sample Rows", subtitle: "Highest along-track risk points") {
                    ForEach(viewModel.topSamples) { sample in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(sample.timestamp.dashboardDateTimeString)
                                    .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                Spacer()
                                RiskBadge(summary: RiskSummary(score: Int((sample.riskScore * 100).rounded()),
                                    level: sample.riskLevel, headline: "", factors: []))
                            }
                            MetricRow(label: "Wind",    value: UnitFormatter.string(for: sample.windSpeedMPS,   unit: .speed,       style: preferences.measurementSystem, precision: 1))
                            MetricRow(label: "Wave",    value: UnitFormatter.string(for: sample.waveHeightM,    unit: .depth,       style: preferences.measurementSystem, precision: 1))
                            MetricRow(label: "Current", value: UnitFormatter.string(for: sample.currentSpeedMPS, unit: .speed,      style: preferences.measurementSystem, precision: 1))
                            MetricRow(label: "SST",     value: UnitFormatter.string(for: sample.sstC,           unit: .temperature, style: preferences.measurementSystem, precision: 1))
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }

    // MARK: - Shared Controls

    private var layerMenu: some View {
        Menu {
            Picker("Navigation Layer", selection: $viewModel.selectedLayer) {
                ForEach(MarineLayerType.allCases) { layer in
                    Label(layer.presentation.title, systemImage: layer.presentation.symbol).tag(layer)
                }
            }
        } label: {
            Label(viewModel.selectedLayer.presentation.title, systemImage: viewModel.selectedLayer.presentation.symbol)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 14).padding(.vertical, 12)
                .foregroundStyle(.white)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private var dateControl: some View {
        DatePicker("", selection: $viewModel.selectedDate, displayedComponents: .date)
            .labelsHidden()
            .tint(AppTheme.accent)
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func bannerCard(_ text: String) -> some View {
        DashboardCard(title: "Status", subtitle: "Navigation workspace") {
            Text(text).font(.subheadline.weight(.medium)).foregroundStyle(.white.opacity(0.84))
        }
    }

    // MARK: - Button Helpers

    private func primaryBtn(_ title: String, _ icon: String, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(.black.opacity(0.82))
                .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
    }

    private func secondaryBtn(_ title: String, _ icon: String, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(.white)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
    }

    // MARK: - Utilities

    private func runRouteAnalysis() async {
        mapFocus = .routePlanner
        await viewModel.analyzeRoute()
        routeMapRegion = viewModel.routeMapRegion
    }

    private func kmText(_ km: Double) -> String {
        preferences.measurementSystem == .nautical
            ? String(format: "%.1f NM", km * 0.539957)
            : String(format: "%.1f km", km)
    }

    private func hrText(_ h: Double) -> String { String(format: "%.1f h", h) }

    private func renderedMarkdown(_ md: String) -> AttributedString {
        (try? AttributedString(markdown: md)) ?? AttributedString(md)
    }

    #if canImport(UIKit)
    private func envPlotImage(from result: RouteAnalysisResponse) -> Image? {
        guard let data = result.environmentPlotData, let ui = UIImage(data: data) else { return nil }
        return Image(uiImage: ui)
    }
    #else
    private func envPlotImage(from result: RouteAnalysisResponse) -> Image? { nil }
    #endif
}

#Preview {
    PreviewScaffold {
        NavigationStack {
            MarineNavigationView(container: AppContainer.makePreview())
        }
    }
}
