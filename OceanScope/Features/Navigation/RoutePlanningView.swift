import MapKit
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct RoutePlanningView: View {
    @ObservedObject var container: AppContainer
    @EnvironmentObject private var preferences: AppPreferencesStore
    @StateObject private var viewModel: RoutePlanningViewModel
    @State private var mapRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 11, longitude: 140),
        span: MKCoordinateSpan(latitudeDelta: 28, longitudeDelta: 50)
    )
    @State private var setupCollapsed = false
    @State private var kpisCollapsed = false
    @State private var reportCollapsed = false
    @State private var chartsCollapsed = false
    @State private var hotspotsCollapsed = false

    init(container: AppContainer) {
        self.container = container
        _viewModel = StateObject(
            wrappedValue: RoutePlanningViewModel(provider: container.routeAnalysisProvider)
        )
    }

    var body: some View {
        MapSplitDashboardLayout {
            RouteAnalysisMapView(
                routeCoordinates: viewModel.routeCoordinates,
                drawingPreviewCoordinates: viewModel.drawingPreviewCoordinates,
                optimizedRouteCoordinates: viewModel.optimizedRouteCoordinates,
                hotspots: viewModel.result?.riskHotspots ?? [],
                isDrawingRoute: viewModel.isDrawingRoute,
                region: $mapRegion,
                onDrawingPreviewChanged: { coordinates in
                    viewModel.updateDrawingPreview(coordinates)
                }
            )
        } bottomContent: {
            VStack(alignment: .leading, spacing: 14) {
                if let infoBanner = viewModel.infoBanner {
                    bannerCard(infoBanner)
                }

                if case .loading = viewModel.screenState, viewModel.result == nil {
                    ContentStateView(state: viewModel.screenState)
                }

                setupSection

                if let result = viewModel.result {
                    kpisSection(result)
                    reportSection(result)
                    chartsSection
                    hotspotsSection
                }

                if case .failed = viewModel.screenState, viewModel.result != nil {
                    ContentStateView(state: viewModel.screenState)
                }
            }
        }
        .navigationTitle("Auto Route")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await runAnalysisAndFit() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task {
            await viewModel.loadIfNeeded()
            fitMap()
        }
    }

    private var setupSection: some View {
        CollapsibleDashboardSection(
            title: "Route Setup",
            subtitle: viewModel.setupSubtitle,
            collapsedSummary: "Route inputs are minimized. Expand to edit waypoints and rerun the optimizer.",
            isCollapsed: setupCollapsed
        ) {
            setupCollapsed.toggle()
        } content: {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Automatic Navigation")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text("Mirror the OceanAgent route optimizer and backend-generated VLM report inside the iOS dashboard.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.72))
                }

                Spacer()

                RiskBadge(summary: viewModel.riskSummary)
            }

            VStack(alignment: .leading, spacing: 14) {
                DashboardCard(title: viewModel.routeSummaryTitle, subtitle: viewModel.routeSummaryText) {
                    MetricRow(label: "Start", value: viewModel.routeStartLabel, emphasized: true)
                    MetricRow(label: "End", value: viewModel.routeEndLabel)
                    MetricRow(label: "Control Points", value: viewModel.routePointCountLabel)
                    MetricRow(label: "State", value: viewModel.routePreviewBadge)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Departure Time (UTC)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.7))

                    DatePicker(
                        "",
                        selection: $viewModel.departureTime,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .labelsHidden()
                    .datePickerStyle(.compact)
                    .tint(AppTheme.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Transit Speed")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.7))
                        Spacer()
                        Text("\(viewModel.speedKnots, specifier: "%.1f") kt")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                    }

                    Slider(value: $viewModel.speedKnots, in: 6 ... 24, step: 0.5)
                        .tint(AppTheme.accent)
                }

                Stepper(value: $viewModel.samplePoints, in: 8 ... 120, step: 4) {
                    HStack {
                        Text("Sample Density")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.7))
                        Spacer()
                        Text("\(viewModel.samplePoints) points")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                    }
                }
                .tint(AppTheme.accent)
            }

            if viewModel.isDrawingRoute {
                ViewThatFits {
                    HStack(spacing: 10) {
                        primaryActionButton(
                            title: "Finish Route",
                            systemImage: "checkmark.circle.fill",
                            isEnabled: viewModel.canCommitDrawingRoute
                        ) {
                            viewModel.finishDrawingRoute()
                        }
                        secondaryActionButton(title: "Cancel", systemImage: "xmark.circle") {
                            viewModel.cancelDrawingRoute()
                        }
                        secondaryActionButton(title: "Clear Sketch", systemImage: "trash") {
                            viewModel.updateDrawingPreview([])
                        }
                    }

                    VStack(spacing: 10) {
                        primaryActionButton(
                            title: "Finish Route",
                            systemImage: "checkmark.circle.fill",
                            isEnabled: viewModel.canCommitDrawingRoute
                        ) {
                            viewModel.finishDrawingRoute()
                        }
                        HStack(spacing: 10) {
                            secondaryActionButton(title: "Cancel", systemImage: "xmark.circle") {
                                viewModel.cancelDrawingRoute()
                            }
                            secondaryActionButton(title: "Clear Sketch", systemImage: "trash") {
                                viewModel.updateDrawingPreview([])
                            }
                        }
                    }
                }
            } else {
                ViewThatFits {
                    HStack(spacing: 10) {
                        primaryActionButton(title: "Draw on Map", systemImage: "pencil.and.scribble") {
                            viewModel.startRouteDrawing()
                        }
                        secondaryActionButton(title: "Demo Route", systemImage: "arrow.uturn.backward") {
                            viewModel.resetDemoRoute()
                            fitMap()
                        }
                        secondaryActionButton(title: "Clear Route", systemImage: "trash") {
                            viewModel.clearCurrentRoute()
                            fitMap()
                        }
                    }

                    VStack(spacing: 10) {
                        primaryActionButton(title: "Draw on Map", systemImage: "pencil.and.scribble") {
                            viewModel.startRouteDrawing()
                        }
                        HStack(spacing: 10) {
                            secondaryActionButton(title: "Demo Route", systemImage: "arrow.uturn.backward") {
                                viewModel.resetDemoRoute()
                                fitMap()
                            }
                            secondaryActionButton(title: "Clear Route", systemImage: "trash") {
                                viewModel.clearCurrentRoute()
                                fitMap()
                            }
                        }
                    }
                }
            }

            ViewThatFits {
                HStack(spacing: 10) {
                    primaryActionButton(
                        title: "Run Analysis",
                        systemImage: "sparkles",
                        isEnabled: viewModel.hasAnalyzableRoute
                    ) {
                        Task { await runAnalysisAndFit() }
                    }
                    secondaryActionButton(title: "Fit Map", systemImage: "scope") {
                        fitMap()
                    }
                }

                VStack(spacing: 10) {
                    primaryActionButton(
                        title: "Run Analysis",
                        systemImage: "sparkles",
                        isEnabled: viewModel.hasAnalyzableRoute
                    ) {
                        Task { await runAnalysisAndFit() }
                    }
                    secondaryActionButton(title: "Fit Map", systemImage: "scope") {
                        fitMap()
                    }
                }
            }
        }
    }

    private func kpisSection(_ result: RouteAnalysisResponse) -> some View {
        CollapsibleDashboardSection(
            title: "Optimization KPIs",
            subtitle: "\(viewModel.routeStatusTitle) • \(result.routeMeta.departureTimeUTC.dashboardDateTimeString)",
            collapsedSummary: "Route KPIs are minimized.",
            isCollapsed: kpisCollapsed
        ) {
            kpisCollapsed.toggle()
        } content: {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    FloatingMetricWidget(
                        title: "Original",
                        value: distanceText(result.routeMeta.lengthKM),
                        caption: durationText(result.routeMeta.totalHours)
                    )
                    FloatingMetricWidget(
                        title: "Optimized",
                        value: distanceText(result.optimizedRouteMeta.lengthKM),
                        caption: durationText(result.optimizedRouteMeta.totalHours)
                    )
                    FloatingMetricWidget(
                        title: "Time Saved",
                        value: durationText(viewModel.timeSavedHours),
                        caption: distanceText(viewModel.distanceSavedKM)
                    )
                    FloatingMetricWidget(
                        title: "Peak Risk",
                        value: "\(viewModel.peakRiskScore)/100",
                        caption: viewModel.riskSummary.level.title
                    )
                    FloatingMetricWidget(
                        title: "Hotspots",
                        value: "\(viewModel.hotspotCount)",
                        caption: "\(result.optimizedRouteMeta.waypointCount) optimized points"
                    )
                }
            }

            HStack(spacing: 12) {
                FloatingActionChip(title: viewModel.routeStatusTitle, systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                FloatingActionChip(title: String(format: "%.1f kt", result.routeMeta.speedKnots), systemImage: "speedometer")
            }
        }
    }

    private func reportSection(_ result: RouteAnalysisResponse) -> some View {
        CollapsibleDashboardSection(
            title: "VLM Route Report",
            subtitle: "Backend-generated narrative plus environment plot",
            collapsedSummary: "The VLM report is minimized.",
            isCollapsed: reportCollapsed
        ) {
            reportCollapsed.toggle()
        } content: {
            Text(renderedAnalysis(result.analysis))
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.82))
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)

            if let image = environmentPlotImage(from: result) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Environment Timeline")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.72))

                    image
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

    private var chartsSection: some View {
        CollapsibleDashboardSection(
            title: "Timeline Charts",
            subtitle: "Along-track wind, wave, current, and SST samples",
            collapsedSummary: "The route timeline charts are minimized.",
            isCollapsed: chartsCollapsed
        ) {
            chartsCollapsed.toggle()
        } content: {
            ForEach(viewModel.trendSeries) { series in
                TimeSeriesChartCard(series: series, measurementSystem: preferences.measurementSystem)
            }
        }
    }

    private var hotspotsSection: some View {
        CollapsibleDashboardSection(
            title: "Hotspots and Sample Peaks",
            subtitle: "Highest-risk route segments returned by the analyzer",
            collapsedSummary: "Hotspot and sample detail is minimized.",
            isCollapsed: hotspotsCollapsed
        ) {
            hotspotsCollapsed.toggle()
        } content: {
            if viewModel.topHotspots.isEmpty {
                Text("No elevated hotspots were returned for the current route submission.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.74))
            } else {
                ForEach(viewModel.topHotspots) { hotspot in
                    FloatingMapPanel(title: "\(hotspot.riskLevel.title) Corridor", subtitle: hotspot.timeStartUTC.dashboardDateTimeString) {
                        MetricRow(label: "Center", value: String(format: "%.2f°, %.2f°", hotspot.latitude, hotspot.longitude), emphasized: true)
                        MetricRow(label: "Radius", value: distanceText(hotspot.radiusKM))
                        MetricRow(label: "Risk", value: "\(Int((hotspot.riskScore * 100).rounded()))/100")
                        Text(hotspot.reasons.joined(separator: " "))
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
            }

            if !viewModel.topSamples.isEmpty {
                DashboardCard(title: "Peak Sample Rows", subtitle: "Highest along-track risk points") {
                    ForEach(viewModel.topSamples) { sample in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(sample.timestamp.dashboardDateTimeString)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                                RiskBadge(
                                    summary: RiskSummary(
                                        score: Int((sample.riskScore * 100).rounded()),
                                        level: sample.riskLevel,
                                        headline: "",
                                        factors: []
                                    )
                                )
                            }

                            MetricRow(label: "Wind", value: UnitFormatter.string(for: sample.windSpeedMPS, unit: .speed, style: preferences.measurementSystem, precision: 1))
                            MetricRow(label: "Wave", value: UnitFormatter.string(for: sample.waveHeightM, unit: .depth, style: preferences.measurementSystem, precision: 1))
                            MetricRow(label: "Current", value: UnitFormatter.string(for: sample.currentSpeedMPS, unit: .speed, style: preferences.measurementSystem, precision: 1))
                            MetricRow(label: "SST", value: UnitFormatter.string(for: sample.sstC, unit: .temperature, style: preferences.measurementSystem, precision: 1))
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }

    private func primaryActionButton(title: String, systemImage: String, isEnabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(.black.opacity(0.82))
                .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
    }

    private func secondaryActionButton(title: String, systemImage: String, isEnabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .foregroundStyle(.white)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
    }

    private func bannerCard(_ text: String) -> some View {
        DashboardCard(title: "Analyzer Status", subtitle: "Automatic navigation source") {
            Text(text)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.84))
        }
    }

    private func renderedAnalysis(_ markdown: String) -> AttributedString {
        (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown)
    }

    #if canImport(UIKit)
    private func environmentPlotImage(from result: RouteAnalysisResponse) -> Image? {
        guard let data = result.environmentPlotData, let image = UIImage(data: data) else { return nil }
        return Image(uiImage: image)
    }
    #else
    private func environmentPlotImage(from result: RouteAnalysisResponse) -> Image? {
        nil
    }
    #endif

    private func distanceText(_ kilometers: Double) -> String {
        if preferences.measurementSystem == .nautical {
            return String(format: "%.1f NM", kilometers * 0.539957)
        }
        return String(format: "%.1f km", kilometers)
    }

    private func durationText(_ hours: Double) -> String {
        String(format: "%.1f h", hours)
    }

    private func fitMap() {
        mapRegion = viewModel.mapRegion
    }

    private func runAnalysisAndFit() async {
        await viewModel.analyze()
        fitMap()
    }
}

#Preview {
    PreviewScaffold {
        NavigationStack {
            RoutePlanningView(container: AppContainer.makePreview())
        }
    }
}
