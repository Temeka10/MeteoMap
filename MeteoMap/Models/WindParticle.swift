//
//  WindParticle.swift
//  MeteoMap
//
//  Created by Artem Mandych on 10.04.2026.
//

import Foundation
import MapKit

struct WindParticle {
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var life: Double
    var trail: [MKMapPoint]
    
    // Довший хвіст для ефекту плавних потоків
    static let trailLength = 20
    
    mutating func update() {
        x += vx
        y += vy
        life += 0.0015 // Старіють повільніше, щоб встигнути намалювати криву
        
        trail.append(MKMapPoint(x: x, y: y))
        if trail.count > WindParticle.trailLength {
            trail.removeFirst()
        }
    }
    
    var isDead: Bool { life >= 1.0 }
    
    var opacity: Double {
        switch life {
        case ..<0.2:  return life / 0.2 // Плавна поява
        case 0.7...:  return 1.0 - (life - 0.7) / 0.3 // Плавне згасання
        default:      return 1.0
        }
    }
}
