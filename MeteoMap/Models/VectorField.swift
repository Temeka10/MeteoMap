//
//  VectorField.swift
//  MeteoMap
//
//  Created by Artem Mandych on 11.04.2026.
//

import Foundation
import CoreGraphics

struct WindVector {
    let u: Double // швидкість по X (East-West)
    let v: Double // швидкість по Y (North-South)
}

class VectorField {
    let rows = 5
    let cols = 5
    var grid: [[WindVector]] = []
    
    init() {
        // Ініціалізація нулями
        grid = Array(repeating: Array(repeating: WindVector(u: 0, v: 0), count: cols), count: rows)
    }
    
    // БІЛІНІЙНА ІНТЕРПОЛЯЦІЯ
    func interpolateVector(x: Double, y: Double) -> (u: Double, v: Double) {
        // Захист від порожньої або неправильної сітки
        guard grid.count == rows, grid.first?.count == cols else { return (0, 0) }
        
        // Жорстко обмежуємо x та y в межах 0.0 ... 1.0 (захист від вильоту за екран)
        let clampedX = max(0.0, min(1.0, x))
        let clampedY = max(0.0, min(1.0, y))
        
        let xIdx = clampedX * Double(cols - 1)
        let yIdx = clampedY * Double(rows - 1)
        
        // Знаходимо індекси та додатково захищаємо їх від від'ємних значень
        let x0 = max(0, min(Int(floor(xIdx)), cols - 1))
        let y0 = max(0, min(Int(floor(yIdx)), rows - 1))
        
        let x1 = min(x0 + 1, cols - 1)
        let y1 = min(y0 + 1, rows - 1)
        
        // Ваги для змішування
        let tx = xIdx - Double(x0)
        let ty = yIdx - Double(y0)
        
        // Безпечно беремо значення 4-х сусідніх точок
        let v00 = grid[y0][x0]
        let v10 = grid[y0][x1]
        let v01 = grid[y1][x0]
        let v11 = grid[y1][x1]
        
        // Інтерполюємо U (горизонтальна швидкість)
        let u = v00.u * (1 - tx) * (1 - ty) +
                v10.u * tx * (1 - ty) +
                v01.u * (1 - tx) * ty +
                v11.u * tx * ty
        
        // Інтерполюємо V (вертикальна швидкість)
        let v = v00.v * (1 - tx) * (1 - ty) +
                v10.v * tx * (1 - ty) +
                v01.v * (1 - tx) * ty +
                v11.v * tx * ty
        
        return (u, v)
    }
}
