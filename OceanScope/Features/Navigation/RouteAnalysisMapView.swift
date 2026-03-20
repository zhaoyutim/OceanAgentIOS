import MapKit
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct RouteAnalysisMapView: View {
    let routeCoordinates: [RouteCoordinate]
    let drawingPreviewCoordinates: [RouteCoordinate]
    let optimizedRouteCoordinates: [RouteCoordinate]
    let hotspots: [RouteRiskHotspot]
    let isDrawingRoute: Bool
    @Binding var region: MKCoordinateRegion
    let onDrawingPreviewChanged: ([RouteCoordinate]) -> Void

    private var displayedRouteCoordinates: [RouteCoordinate] {
        if isDrawingRoute, !drawingPreviewCoordinates.isEmpty {
            return drawingPreviewCoordinates
        }
        return routeCoordinates
    }

    private var shouldHideAnalysisOverlays: Bool {
        isDrawingRoute && !drawingPreviewCoordinates.isEmpty
    }

    var body: some View {
        ZStack {
            #if canImport(UIKit)
            InteractiveRouteMapRepresentable(
                displayedRouteCoordinates: displayedRouteCoordinates,
                optimizedRouteCoordinates: shouldHideAnalysisOverlays ? [] : optimizedRouteCoordinates,
                hotspots: shouldHideAnalysisOverlays ? [] : hotspots,
                isDrawingRoute: isDrawingRoute,
                region: $region,
                onDrawingPreviewChanged: onDrawingPreviewChanged
            )
            #else
            Color.black
            #endif

            VStack {
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.32),
                        .clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 190)
                .allowsHitTesting(false)

                Spacer()

                LinearGradient(
                    colors: [
                        .clear,
                        Color.black.opacity(0.26)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 150)
                .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .topLeading) {
            overlayPanel
                .frame(width: 232)
                .padding(.top, 16)
                .padding(.leading, 16)
        }
    }

    @ViewBuilder
    private var overlayPanel: some View {
        if isDrawingRoute {
            FloatingMapPanel(title: "Draw Route", subtitle: drawingPreviewCoordinates.count >= 2 ? "Preview ready to commit" : "Sketch directly on the map") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Drag one finger across the map to trace the route. Use two fingers to zoom before or after sketching.")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.76))

                    if drawingPreviewCoordinates.count >= 2 {
                        Text("\(drawingPreviewCoordinates.count) sampled control points captured in the current sketch.")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.white.opacity(0.82))
                    }
                }
            }
        } else {
            FloatingMapPanel(title: "Route Layers", subtitle: "Original, optimized, and risk corridors") {
                VStack(alignment: .leading, spacing: 10) {
                    legendRow(color: AppTheme.info, title: "Planned Route", isDashed: false)
                    legendRow(color: AppTheme.success, title: "Optimized Route", isDashed: true)
                    legendRow(color: AppTheme.danger, title: "Hotspot Corridor", isDashed: false)
                }
            }
        }
    }

    private func legendRow(color: Color, title: String, isDashed: Bool) -> some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(color)
                .frame(width: 26, height: 6)
                .overlay {
                    if isDashed {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .stroke(style: StrokeStyle(lineWidth: 1.6, dash: [4, 3]))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }

            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.white.opacity(0.82))
        }
    }
}

#if canImport(UIKit)
private struct InteractiveRouteMapRepresentable: UIViewRepresentable {
    let displayedRouteCoordinates: [RouteCoordinate]
    let optimizedRouteCoordinates: [RouteCoordinate]
    let hotspots: [RouteRiskHotspot]
    let isDrawingRoute: Bool
    @Binding var region: MKCoordinateRegion
    let onDrawingPreviewChanged: ([RouteCoordinate]) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView(frame: .zero)
        mapView.delegate = context.coordinator
        mapView.mapType = .hybrid
        mapView.showsCompass = true
        mapView.pointOfInterestFilter = .excludingAll
        mapView.setRegion(region, animated: false)
        mapView.isRotateEnabled = true
        mapView.isPitchEnabled = true
        mapView.isZoomEnabled = true
        mapView.isScrollEnabled = true

        context.coordinator.installDrawingRecognizer(on: mapView)
        context.coordinator.render(on: mapView, parent: self)
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        context.coordinator.parent = self
        context.coordinator.updateInteractionState(on: mapView)
        context.coordinator.render(on: mapView, parent: self)

        if !context.coordinator.region(mapView.region, matches: region) {
            context.coordinator.isApplyingExternalRegion = true
            mapView.setRegion(region, animated: false)
            context.coordinator.isApplyingExternalRegion = false
        }
    }

    final class Coordinator: NSObject, MKMapViewDelegate, UIGestureRecognizerDelegate {
        var parent: InteractiveRouteMapRepresentable
        var isApplyingExternalRegion = false
        private var drawingScreenPoints: [CGPoint] = []
        private let drawRecognizer = UIPanGestureRecognizer()
        private var overlayStyles: [ObjectIdentifier: OverlayStyle] = [:]

        init(parent: InteractiveRouteMapRepresentable) {
            self.parent = parent
            super.init()
            drawRecognizer.addTarget(self, action: #selector(handleDrawPan(_:)))
            drawRecognizer.minimumNumberOfTouches = 1
            drawRecognizer.maximumNumberOfTouches = 1
            drawRecognizer.delegate = self
            drawRecognizer.cancelsTouchesInView = true
        }

        func installDrawingRecognizer(on mapView: MKMapView) {
            mapView.addGestureRecognizer(drawRecognizer)
            updateInteractionState(on: mapView)
        }

        func updateInteractionState(on mapView: MKMapView) {
            drawRecognizer.isEnabled = parent.isDrawingRoute
            mapView.isScrollEnabled = !parent.isDrawingRoute
        }

        func render(on mapView: MKMapView, parent: InteractiveRouteMapRepresentable) {
            overlayStyles.removeAll()
            mapView.removeOverlays(mapView.overlays)
            mapView.removeAnnotations(mapView.annotations)

            if parent.displayedRouteCoordinates.count >= 2 {
                let routePolyline = MKPolyline(coordinates: parent.displayedRouteCoordinates.map(\.coordinate), count: parent.displayedRouteCoordinates.count)
                overlayStyles[ObjectIdentifier(routePolyline)] = parent.isDrawingRoute && !parent.displayedRouteCoordinates.isEmpty ? .drawingPreview : .route
                mapView.addOverlay(routePolyline)
            }

            if parent.optimizedRouteCoordinates.count >= 2 {
                let optimizedPolyline = MKPolyline(coordinates: parent.optimizedRouteCoordinates.map(\.coordinate), count: parent.optimizedRouteCoordinates.count)
                overlayStyles[ObjectIdentifier(optimizedPolyline)] = .optimizedRoute
                mapView.addOverlay(optimizedPolyline)
            }

            for hotspot in parent.hotspots {
                let circle = MKCircle(center: hotspot.coordinate, radius: hotspot.radiusKM * 1_000)
                overlayStyles[ObjectIdentifier(circle)] = .hotspot(hotspot.riskLevel)
                mapView.addOverlay(circle)
            }

            if let first = parent.displayedRouteCoordinates.first {
                mapView.addAnnotation(RouteMapAnnotation(
                    coordinate: first.coordinate,
                    title: "Start",
                    tintColor: UIColor(AppTheme.success),
                    symbolName: "play.fill"
                ))
            }

            if let last = parent.displayedRouteCoordinates.last, parent.displayedRouteCoordinates.count > 1 {
                mapView.addAnnotation(RouteMapAnnotation(
                    coordinate: last.coordinate,
                    title: "End",
                    tintColor: UIColor(AppTheme.warning),
                    symbolName: "flag.fill"
                ))
            }

            for hotspot in parent.hotspots {
                mapView.addAnnotation(RouteMapAnnotation(
                    coordinate: hotspot.coordinate,
                    title: hotspot.riskLevel.title,
                    tintColor: UIColor(hotspot.riskLevel.color),
                    symbolName: hotspot.riskLevel == .severe ? "flame.fill" : "exclamationmark.triangle.fill"
                ))
            }
        }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            guard let style = overlayStyles[ObjectIdentifier(overlay)] else {
                return MKOverlayRenderer(overlay: overlay)
            }

            switch style {
            case .route:
                let renderer = MKPolylineRenderer(overlay: overlay)
                renderer.strokeColor = UIColor(AppTheme.info)
                renderer.lineWidth = 4
                renderer.lineCap = .round
                renderer.lineJoin = .round
                return renderer

            case .drawingPreview:
                let renderer = MKPolylineRenderer(overlay: overlay)
                renderer.strokeColor = UIColor(AppTheme.accent)
                renderer.lineWidth = 4.5
                renderer.lineDashPattern = [8, 6]
                renderer.lineCap = .round
                renderer.lineJoin = .round
                return renderer

            case .optimizedRoute:
                let renderer = MKPolylineRenderer(overlay: overlay)
                renderer.strokeColor = UIColor(AppTheme.success)
                renderer.lineWidth = 4
                renderer.lineDashPattern = [10, 6]
                renderer.lineCap = .round
                renderer.lineJoin = .round
                return renderer

            case let .hotspot(level):
                let renderer = MKCircleRenderer(overlay: overlay)
                let tint = UIColor(level.color)
                renderer.fillColor = tint.withAlphaComponent(0.18)
                renderer.strokeColor = tint.withAlphaComponent(0.72)
                renderer.lineWidth = 1.2
                return renderer
            }
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            guard let annotation = annotation as? RouteMapAnnotation else { return nil }

            let identifier = "RouteMapAnnotation"
            let view = (mapView.dequeueReusableAnnotationView(withIdentifier: identifier) as? MKMarkerAnnotationView) ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
            view.annotation = annotation
            view.canShowCallout = false
            view.markerTintColor = annotation.tintColor
            view.glyphImage = UIImage(systemName: annotation.symbolName)
            view.displayPriority = .required
            return view
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated _: Bool) {
            guard !isApplyingExternalRegion else { return }
            parent.region = mapView.region
        }

        func gestureRecognizerShouldBegin(_: UIGestureRecognizer) -> Bool {
            parent.isDrawingRoute
        }

        func gestureRecognizer(_: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            otherGestureRecognizer.numberOfTouches >= 2
        }

        @objc private func handleDrawPan(_ recognizer: UIPanGestureRecognizer) {
            guard let mapView = recognizer.view as? MKMapView else { return }
            let location = recognizer.location(in: mapView)

            switch recognizer.state {
            case .began:
                drawingScreenPoints = [location]
                parent.onDrawingPreviewChanged(routeCoordinates(from: drawingScreenPoints, in: mapView))

            case .changed:
                guard shouldAppend(location: location) else { return }
                drawingScreenPoints.append(location)
                parent.onDrawingPreviewChanged(routeCoordinates(from: drawingScreenPoints, in: mapView))

            case .ended, .cancelled, .failed:
                if shouldAppend(location: location) {
                    drawingScreenPoints.append(location)
                }
                parent.onDrawingPreviewChanged(routeCoordinates(from: drawingScreenPoints, in: mapView))

            default:
                break
            }
        }

        private func shouldAppend(location: CGPoint) -> Bool {
            guard let previous = drawingScreenPoints.last else { return true }
            let deltaX = previous.x - location.x
            let deltaY = previous.y - location.y
            return sqrt(deltaX * deltaX + deltaY * deltaY) >= 8
        }

        private func routeCoordinates(from screenPoints: [CGPoint], in mapView: MKMapView) -> [RouteCoordinate] {
            screenPoints.map { point in
                let coordinate = mapView.convert(point, toCoordinateFrom: mapView)
                return RouteCoordinate(longitude: coordinate.longitude, latitude: coordinate.latitude)
            }
        }

        func region(_ lhs: MKCoordinateRegion, matches rhs: MKCoordinateRegion) -> Bool {
            abs(lhs.center.latitude - rhs.center.latitude) < 0.0005 &&
                abs(lhs.center.longitude - rhs.center.longitude) < 0.0005 &&
                abs(lhs.span.latitudeDelta - rhs.span.latitudeDelta) < 0.0005 &&
                abs(lhs.span.longitudeDelta - rhs.span.longitudeDelta) < 0.0005
        }
    }
}

private enum OverlayStyle {
    case route
    case drawingPreview
    case optimizedRoute
    case hotspot(RiskLevel)
}

private final class RouteMapAnnotation: NSObject, MKAnnotation {
    dynamic var coordinate: CLLocationCoordinate2D
    let titleText: String
    let tintColor: UIColor
    let symbolName: String

    init(coordinate: CLLocationCoordinate2D, title: String, tintColor: UIColor, symbolName: String) {
        self.coordinate = coordinate
        titleText = title
        self.tintColor = tintColor
        self.symbolName = symbolName
    }

    var title: String? {
        titleText
    }
}
#endif
