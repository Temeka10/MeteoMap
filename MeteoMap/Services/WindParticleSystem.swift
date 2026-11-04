//
//  WindParticleSystem.swift
//  MeteoMap
//
//  Created by Artem Mandych on 10.04.2026.
//

import Foundation
import MapKit

class WindParticleSystem {
    var particles: [WindParticle] = []
    let vectorField = VectorField() // Додаємо доступ до нашої сітки 5x5
    
    private let count = 600
    var currentMapRect: MKMapRect = .world
    
    init() {
        reset()
    }
    
    private func reset() {
        particles = (0..<count).map { _ in makeParticle(randomLife: true) }
    }
    
    private func makeParticle(randomLife: Bool = false) -> WindParticle {
        let x = currentMapRect.origin.x + Double.random(in: 0...currentMapRect.size.width)
        let y = currentMapRect.origin.y + Double.random(in: 0...currentMapRect.size.height)
        
        return WindParticle(
            x: x, y: y, vx: 0, vy: 0,
            life: randomLife ? Double.random(in: 0...0.85) : 0,
            trail: []
        )
    }
    
    func tick() {
        let mapWidth = currentMapRect.size.width
        let mapHeight = currentMapRect.size.height
        
        // СЕКРЕТ ТУТ: Динамічний масштаб. Вітер завжди пропорційний екрану!
        let speedMultiplier = mapWidth / 1000.0
        
        for i in particles.indices {
            let nx = (particles[i].x - currentMapRect.origin.x) / mapWidth
            let ny = (particles[i].y - currentMapRect.origin.y) / mapHeight
            
            let vector = vectorField.interpolateVector(x: nx, y: ny)
            
            // Якщо дані ще не завантажились (вектори по нулях), частинки просто чекають
            if vector.u == 0 && vector.v == 0 { continue }
            
            // Нормалізуємо: вітер 10 м/с матиме коефіцієнт 1.0
            let targetVx = (vector.u / 10.0) * speedMultiplier
            let targetVy = (vector.v / 10.0) * speedMultiplier
            
            let inertia = 0.90
            particles[i].vx = particles[i].vx * inertia + targetVx * (1 - inertia)
            particles[i].vy = particles[i].vy * inertia + targetVy * (1 - inertia)
            
            particles[i].update()
            
            if particles[i].isDead || !currentMapRect.contains(MKMapPoint(x: particles[i].x, y: particles[i].y)) {
                particles[i] = makeParticle(randomLife: false)
            }
        }
    }
}
