//
//  NetworkService.swift
//  MeteoMap
//
//  Created by Artem Mandych on 10.04.2026.
//

import Foundation
import MapKit

enum NetworkError: LocalizedError {
    case invalidURL
    case noData
    case decodingError
    case serverError(Int)
    case noConnection

    var errorDescription: String? {
        switch self {
        case .invalidURL:        return "Некоректна URL-адреса запиту"
        case .noData:            return "Сервер не повернув даних"
        case .decodingError:     return "Помилка обробки відповіді сервера"
        case .serverError(let code): return "Помилка сервера: код \(code)"
        case .noConnection:      return "Відсутнє підключення до мережі Інтернет"
        }
    }
}

class NetworkService {

    /// OpenWeatherMap API key. It is not stored in the source code: the value is set in
    /// Config/Secrets.xcconfig (excluded from version control), passed to Info.plist
    /// at build time and read here at runtime.
    static let apiKey: String = {
        guard let key = Bundle.main.object(forInfoDictionaryKey: "OWM_API_KEY") as? String,
              !key.isEmpty, !key.hasPrefix("$(") else {
            assertionFailure("OWM_API_KEY is not set: copy Config/Secrets.example.xcconfig to Config/Secrets.xcconfig")
            return ""
        }
        return key
    }()

    static func fetchWeather(lat: Double, lon: Double) async throws -> WeatherData {
        let urlString = "https://api.openweathermap.org/data/2.5/weather"
            + "?lat=\(lat)&lon=\(lon)&appid=\(apiKey)"
        guard let url = URL(string: urlString) else {
            throw NetworkError.invalidURL
        }
        return try await get(url, as: WeatherData.self)
    }

    static func fetchHourlyForecast(lat: Double, lon: Double) async throws -> HourlyForecast {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: String(lat)),
            URLQueryItem(name: "longitude", value: String(lon)),
            URLQueryItem(
                name: "hourly",
                value: "temperature_2m,precipitation,precipitation_probability,wind_speed_10m"
            ),
            URLQueryItem(name: "wind_speed_unit", value: "ms"),
            URLQueryItem(name: "forecast_hours", value: "24"),
            URLQueryItem(name: "timeformat", value: "unixtime"),
            URLQueryItem(name: "timezone", value: "auto")
        ]
        guard let url = components?.url else {
            throw NetworkError.invalidURL
        }

        let forecast = try await get(url, as: OpenMeteoHourlyResponse.self).toDomain()
        guard !forecast.points.isEmpty else {
            throw NetworkError.noData
        }
        return forecast
    }

    private static func get<T: Decodable>(_ url: URL, as type: T.Type) async throws -> T {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(from: url)
        } catch let error as URLError where error.code == .notConnectedToInternet {
            throw NetworkError.noConnection
        }

        if let httpResponse = response as? HTTPURLResponse,
           !(200...299).contains(httpResponse.statusCode) {
            throw NetworkError.serverError(httpResponse.statusCode)
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw NetworkError.decodingError
        }
    }

    static func tileURL(
        layer: WeatherLayer,
        zoom: Int,
        x: Int,
        y: Int
    ) -> URL? {
        let urlString = "https://tile.openweathermap.org/map/"
            + "\(layer.rawValue)/\(zoom)/\(x)/\(y).png"
            + "?appid=\(apiKey)"
        return URL(string: urlString)
    }

    static func geocodeCity(_ cityName: String) async throws -> CLLocationCoordinate2D {
        return try await withCheckedThrowingContinuation { continuation in
            let geocoder = CLGeocoder()
            geocoder.geocodeAddressString(cityName) { placemarks, error in

                if let error = error {
                    if let clError = error as? CLError, clError.code == .network {
                        continuation.resume(throwing: NetworkError.noConnection)
                    } else {
                        // Usually CLError.geocodeFoundNoResult; the ViewModel shows it as "city not found"
                        continuation.resume(throwing: NetworkError.noData)
                    }
                    return
                }

                guard let placemark = placemarks?.first,
                      let location = placemark.location else {
                    continuation.resume(throwing: NetworkError.noData)
                    return
                }

                continuation.resume(returning: location.coordinate)
            }
        }
    }

    static func fetchWindGrid(latitudes: [Double], longitudes: [Double]) async throws -> [[WindVector]] {
        let latString = latitudes.map { "\($0)" }.joined(separator: ",")
        let lonString = longitudes.map { "\($0)" }.joined(separator: ",")

        let urlString = "https://api.open-meteo.com/v1/forecast?latitude=\(latString)&longitude=\(lonString)&current=wind_speed_10m,wind_direction_10m"

        guard let url = URL(string: urlString) else { throw NetworkError.invalidURL }

        let (data, _) = try await URLSession.shared.data(from: url)

        let result = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] ?? []

        var grid: [[WindVector]] = []
        var currentIndex = 0

        for _ in 0..<5 {
            var row: [WindVector] = []
            for _ in 0..<5 {
                if currentIndex < result.count {
                    let current = result[currentIndex]["current"] as? [String: Any]
                    let speed = current?["wind_speed_10m"] as? Double ?? 0
                    let deg = current?["wind_direction_10m"] as? Double ?? 0

                    let rad = (deg + 180) * .pi / 180
                    row.append(WindVector(u: sin(rad) * speed, v: -cos(rad) * speed))
                }
                currentIndex += 1
            }
            grid.append(row)
        }
        return grid
    }
}
