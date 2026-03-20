import MapKit
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct OceanPointMapView: View {
    let points: [OceanGridPoint]
    let selectedPointID: UUID?
    let presentation: LayerPresentation
    let valueKey: String
    let valueScaleFactor: Double
    let defaultRegion: MKCoordinateRegion?
    @Binding var cameraPosition: MapCameraPosition
    let onSelect: (OceanGridPoint) -> Void
    @State private var magnifyBaseRegion: MKCoordinateRegion?

    var body: some View {
        ZStack {
            Map(position: $cameraPosition, interactionModes: [.pan, .zoom, .pitch, .rotate]) {
                ForEach(points) { point in
                    Annotation(point.label ?? "Ocean Point", coordinate: point.coordinate, anchor: .center) {
                        Button {
                            onSelect(point)
                        } label: {
                            marker(for: point)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .mapStyle(.hybrid(elevation: .realistic))
            .overlay {
                #if canImport(UIKit)
                MapScrollZoomCaptureView { deltaY in
                    applyScrollZoom(deltaY: deltaY)
                }
                #endif
            }

            VStack {
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.34),
                        .clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 220)
                .allowsHitTesting(false)

                Spacer()

                LinearGradient(
                    colors: [
                        .clear,
                        Color.black.opacity(0.28)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 180)
                .allowsHitTesting(false)
            }
        }
        .contentShape(Rectangle())
        .simultaneousGesture(
            MagnifyGesture(minimumScaleDelta: 0.01)
                .onChanged { value in
                    applyMagnifyZoom(magnification: value.magnification)
                }
                .onEnded { _ in
                    magnifyBaseRegion = nil
                }
        )
    }

    private func marker(for point: OceanGridPoint) -> some View {
        let value = point.values[valueKey] ?? presentation.minimum
        let normalizedValue = max(presentation.normalizedValue(value), 0.001)
        let emphasis = pow(normalizedValue, valueScaleFactor)
        let isSelected = point.id == selectedPointID
        let markerDiameter = 16 + emphasis * 14
        let innerDiameter = 6 + emphasis * 6
        let markerOpacity = 0.42 + emphasis * 0.58

        return ZStack {
            Circle()
                .fill(presentation.color(for: value).opacity(markerOpacity))
                .frame(
                    width: isSelected ? markerDiameter + 6 : markerDiameter,
                    height: isSelected ? markerDiameter + 6 : markerDiameter
                )
                .overlay(
                    Circle()
                        .stroke(.white.opacity(isSelected ? 0.95 : 0.72), lineWidth: isSelected ? 3 : 1.25)
                )

            Circle()
                .fill(.white.opacity(isSelected ? 0.2 : 0.08))
                .frame(
                    width: isSelected ? innerDiameter + 3 : innerDiameter,
                    height: isSelected ? innerDiameter + 3 : innerDiameter
                )
        }
        .shadow(color: .black.opacity(0.18 + emphasis * 0.18), radius: 5 + emphasis * 6, x: 0, y: 4)
        .scaleEffect(isSelected ? 1.1 : 1)
    }

    private func applyMagnifyZoom(magnification: CGFloat) {
        guard let baseRegion = magnifyBaseRegion ?? resolvedRegion() else { return }
        if magnifyBaseRegion == nil {
            magnifyBaseRegion = baseRegion
        }

        let clampedMagnification = min(max(magnification, 0.35), 4.0)
        applyZoom(spanMultiplier: 1 / clampedMagnification, from: baseRegion)
    }

    private func applyScrollZoom(deltaY: CGFloat) {
        guard let region = resolvedRegion() else { return }
        let limitedDelta = min(max(deltaY, -120), 120)
        let spanMultiplier = pow(1.004, limitedDelta)
        applyZoom(spanMultiplier: spanMultiplier, from: region)
    }

    private func applyZoom(spanMultiplier: CGFloat, from region: MKCoordinateRegion) {
        let updatedRegion = region.zoomed(
            latitudeMultiplier: spanMultiplier,
            longitudeMultiplier: spanMultiplier
        )
        cameraPosition = .region(updatedRegion)
    }

    private func resolvedRegion() -> MKCoordinateRegion? {
        if let region = cameraPosition.region {
            return region
        }

        if let rect = cameraPosition.rect {
            return MKCoordinateRegion(rect)
        }

        return defaultRegion
    }
}

private extension MKCoordinateRegion {
    func zoomed(latitudeMultiplier: CGFloat, longitudeMultiplier: CGFloat) -> MKCoordinateRegion {
        let minimumLatitudeDelta = 0.04
        let minimumLongitudeDelta = 0.04
        let maximumLatitudeDelta = 160.0
        let maximumLongitudeDelta = 320.0

        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(
                latitudeDelta: (span.latitudeDelta * Double(latitudeMultiplier)).clamped(to: minimumLatitudeDelta ... maximumLatitudeDelta),
                longitudeDelta: (span.longitudeDelta * Double(longitudeMultiplier)).clamped(to: minimumLongitudeDelta ... maximumLongitudeDelta)
            )
        )
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}

#if canImport(UIKit)
private struct MapScrollZoomCaptureView: UIViewRepresentable {
    let onScroll: (CGFloat) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onScroll: onScroll)
    }

    func makeUIView(context: Context) -> ScrollCaptureUIView {
        let view = ScrollCaptureUIView()
        view.coordinator = context.coordinator
        return view
    }

    func updateUIView(_ uiView: ScrollCaptureUIView, context: Context) {
        uiView.coordinator = context.coordinator
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        let onScroll: (CGFloat) -> Void

        init(onScroll: @escaping (CGFloat) -> Void) {
            self.onScroll = onScroll
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive event: UIEvent) -> Bool {
            event.type == .scroll
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            true
        }
    }

    final class ScrollCaptureUIView: UIView {
        var coordinator: Coordinator? {
            didSet {
                scrollRecognizer.delegate = coordinator
            }
        }

        private lazy var scrollRecognizer: UIPanGestureRecognizer = {
            let recognizer = UIPanGestureRecognizer(target: self, action: #selector(handleScroll(_:)))
            recognizer.allowedScrollTypesMask = [.continuous, .discrete]
            recognizer.cancelsTouchesInView = false
            recognizer.delaysTouchesBegan = false
            recognizer.delaysTouchesEnded = false
            return recognizer
        }()

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .clear
            isOpaque = false
            addGestureRecognizer(scrollRecognizer)
        }

        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
            guard event?.type == .scroll else { return nil }
            return self
        }

        @objc private func handleScroll(_ recognizer: UIPanGestureRecognizer) {
            let translation = recognizer.translation(in: self)
            guard translation.y != 0 else { return }

            coordinator?.onScroll(translation.y)
            recognizer.setTranslation(.zero, in: self)
        }
    }
}
#endif
