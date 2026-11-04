//
//  WindOverlayRenderer.swift
//  MeteoMap
//
//  Created by Artem Mandych on 11.04.2026.
//

// WindOverlayRenderer.swift
import MapKit

class WindOverlay: NSObject, MKOverlay {
    var coordinate: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: 0, longitude: 0)
    var boundingMapRect: MKMapRect = .world
    let system: WindParticleSystem
    
    init(system: WindParticleSystem) {
        self.system = system
    }
}

class WindOverlayRenderer: MKOverlayRenderer {
    let system: WindParticleSystem
    
    init(overlay: MKOverlay, system: WindParticleSystem) {
        self.system = system
        super.init(overlay: overlay)
    }
    
    override func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) {
        
        context.saveGState()
        
        for particle in system.particles {
            guard particle.trail.count >= 2 else { continue }
            
            context.beginPath()
            
            // Переводимо географічну точку (MKMapPoint) у точку на екрані (CGPoint)
            let startPoint = self.point(for: particle.trail[0])
            context.move(to: startPoint)
            
            for pt in particle.trail.dropFirst() {
                let cgPoint = self.point(for: pt)
                context.addLine(to: cgPoint)
            }
            
            // Налаштування стилю лінії
            context.setStrokeColor(UIColor.white.withAlphaComponent(particle.opacity * 0.6).cgColor)
            
            // Товщина лінії має залежати від зуму, щоб не ставала величезною
            let lineWidth = 1.5 / zoomScale
            context.setLineWidth(lineWidth)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            
            context.strokePath()
            
            // Малюємо голову частинки (кружечок)
            if let head = particle.trail.last {
                let headPoint = self.point(for: head)
                let r = 2.0 / zoomScale
                let rect = CGRect(x: headPoint.x - r, y: headPoint.y - r, width: r * 2, height: r * 2)
                context.setFillColor(UIColor.white.withAlphaComponent(particle.opacity * 0.9).cgColor)
                context.fillEllipse(in: rect)
            }
        }
        
        context.restoreGState()
    }
}
