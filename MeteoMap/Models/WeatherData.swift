//
//  WeatherData.swift
//  MeteoMap
//
//  Created by Artem Mandych on 10.04.2026.
//

import Foundation
import CoreLocation

// Модель поточної погоди (відповідає JSON від OpenWeatherMap /weather)
struct WeatherData: Codable {
    let name: String           // назва міста
    let main: MainWeather
    let wind: Wind
    let weather: [WeatherInfo]
    let coord: Coord

    struct MainWeather: Codable {
        let temp: Double       // температура в Кельвінах
        let feels_like: Double
        let humidity: Int
    }

    struct Wind: Codable {
        let speed: Double      // м/с
        let deg: Double?       // напрямок в градусах
    }

    struct WeatherInfo: Codable {
        let description: String
        let icon: String
    }

    struct Coord: Codable {
        let lon: Double
        let lat: Double

        var coordinate: CLLocationCoordinate2D {
            CLLocationCoordinate2D(latitude: lat, longitude: lon)
        }
    }
}

// Конвертація Кельвінів у Цельсій
extension Double {
    var kelvinToCelsius: Double {
        return self - 273.15
    }
}

// Модель для зберігання кешованих координат
struct CachedLocation: Codable {
    let latitude: Double
    let longitude: Double
}
