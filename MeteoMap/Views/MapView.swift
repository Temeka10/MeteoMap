import SwiftUI
import MapKit

struct MapView: UIViewRepresentable {

    @ObservedObject var viewModel: MapViewModel

    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        context.coordinator.map = map // Зберігаємо для анімації
        
        map.showsUserLocation = true
        map.showsCompass = false
        map.showsScale = false
        map.isRotateEnabled = false
        map.setRegion(viewModel.region, animated: false)

        map.overrideUserInterfaceStyle = .dark
        map.preferredConfiguration = MKStandardMapConfiguration(emphasisStyle: .muted)
        
        // Шар вітру
        let windOverlay = WindOverlay(system: viewModel.particleSystem)
        map.addOverlay(windOverlay, level: .aboveLabels)

        return map
    }

    func updateUIView(_ map: MKMapView, context: Context) {
            
        // 1. Плавний переліт (тільки якщо ціль змінилася)
        if let target = viewModel.mapJumpTrigger {
            let current = map.region.center
            let dist = CLLocation(latitude: current.latitude, longitude: current.longitude)
                .distance(from: CLLocation(latitude: target.latitude, longitude: target.longitude))
            
            // Летимо тільки якщо точка дійсно далеко
            if dist > 100 {
                let region = MKCoordinateRegion(
                    center: target,
                    span: MKCoordinateSpan(latitudeDelta: 3.0, longitudeDelta: 3.0)
                )
                map.setRegion(region, animated: true)
            }
            
            DispatchQueue.main.async {
                self.viewModel.mapJumpTrigger = nil
            }
        }

        // 2. Керування видимістю вітру
        context.coordinator.currentAlpha = viewModel.selectedLayer.tileAlpha
        context.coordinator.isActiveWind = (viewModel.selectedLayer == .wind)
        
        if let overlay = map.overlays.first(where: { $0 is WindOverlay }),
           let renderer = map.renderer(for: overlay) as? WindOverlayRenderer {
            renderer.alpha = (viewModel.selectedLayer == .wind) ? 1.0 : 0.0
        }

        // 3. БЕЗПЕЧНЕ КЕРУВАННЯ ТАЙЛАМИ (Фікс зависання)
        // Знаходимо поточний погодний шар на карті
        let currentTileOverlay = map.overlays.first(where: { $0 is MKTileOverlay })
        
        // Оновлюємо шар ТІЛЬКИ якщо користувач перемкнув його в меню
        if currentTileOverlay !== viewModel.tileOverlay {
            if let oldTile = currentTileOverlay {
                map.removeOverlay(oldTile)
            }
            if let newTile = viewModel.tileOverlay {
                map.addOverlay(newTile, level: .aboveLabels)
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    // MARK: - Coordinator
    class Coordinator: NSObject, MKMapViewDelegate {

        var parent: MapView
        var currentAlpha: CGFloat = 0.7
        var isActiveWind: Bool = false
        
        weak var map: MKMapView?
        var displayLink: CADisplayLink?

        init(_ parent: MapView) {
            self.parent = parent
            super.init()
            
            displayLink = CADisplayLink(target: self, selector: #selector(tick))
            displayLink?.add(to: .main, forMode: .common)
        }

        @objc func tick() {
            guard isActiveWind else { return }
            parent.viewModel.particleSystem.tick()
            
            if let overlay = map?.overlays.first(where: { $0 is WindOverlay }),
               let renderer = map?.renderer(for: overlay) as? WindOverlayRenderer {
                renderer.setNeedsDisplay()
            }
        }

        // Викликається постійно ПІД ЧАС скролу.
        // Ми тільки оновлюємо межі для генерації частинок, не чіпаючи важкий SwiftUI.
        func mapViewDidChangeVisibleRegion(_ mapView: MKMapView) {
            parent.viewModel.particleSystem.currentMapRect = mapView.visibleMapRect
        }

        // Викликається ОДИН РАЗ, коли ти відпустив палець і карта зупинилася
        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
                    let newCenter = mapView.region.center
                    let oldCenter = parent.viewModel.region.center
                    
                    let dist = CLLocation(latitude: oldCenter.latitude, longitude: oldCenter.longitude)
                        .distance(from: CLLocation(latitude: newCenter.latitude, longitude: newCenter.longitude))
                    
                    parent.viewModel.particleSystem.currentMapRect = mapView.visibleMapRect

                    DispatchQueue.main.async {
                        self.parent.viewModel.region = mapView.region
                        
                        // Якщо пересунулися далеко АБО це найперший запуск
                        if dist > 5000 || self.parent.viewModel.particleSystem.vectorField.grid[0][0].u == 0 {
                            // ВИКЛИКАЄМО НАШУ НОВУ БЕЗПЕЧНУ ФУНКЦІЮ
                            self.parent.viewModel.mapDidStopMoving(
                                lat: newCenter.latitude,
                                lon: newCenter.longitude,
                                rect: mapView.visibleMapRect
                            )
                        }
                    }
                }

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let windOverlay = overlay as? WindOverlay {
                let renderer = WindOverlayRenderer(overlay: windOverlay, system: windOverlay.system)
                renderer.alpha = isActiveWind ? 1.0 : 0.0
                return renderer
            }

            guard let tileOverlay = overlay as? MKTileOverlay else {
                return MKOverlayRenderer(overlay: overlay)
            }

            let renderer = MKTileOverlayRenderer(tileOverlay: tileOverlay)
            renderer.alpha = currentAlpha
            return renderer
        }
    }
}
