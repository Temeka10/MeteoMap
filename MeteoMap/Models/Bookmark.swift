//
//  Bookmark.swift
//  MeteoMap
//
//  Created by Artem Mandych.
//

import Foundation
import CoreLocation

struct Bookmark: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    let latitude: Double
    let longitude: Double

    init(id: UUID = UUID(), name: String, latitude: Double, longitude: Double) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var formattedCoordinates: String {
        coordinate.formatted
    }
}

extension CLLocationCoordinate2D {
    var formatted: String {
        String(format: "%.3f°, %.3f°", latitude, longitude)
    }
}
