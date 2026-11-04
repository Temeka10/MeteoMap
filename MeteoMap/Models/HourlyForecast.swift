//
//  HourlyForecast.swift
//  MeteoMap
//
//  Created by Artem Mandych.
//

import Foundation

struct HourlyForecast {
    let timeZone: TimeZone
    let points: [HourlyPoint]
}

struct HourlyPoint: Identifiable {
    let date: Date
    let temperature: Double
    let precipitation: Double
    let precipitationProbability: Int
    let windSpeed: Double

    var id: Date { date }
}

struct OpenMeteoHourlyResponse: Decodable {
    let utcOffsetSeconds: Int
    let hourly: Hourly

    enum CodingKeys: String, CodingKey {
        case utcOffsetSeconds = "utc_offset_seconds"
        case hourly
    }

    struct Hourly: Decodable {
        let time: [TimeInterval]
        let temperature: [Double?]
        let precipitation: [Double?]
        let precipitationProbability: [Int?]
        let windSpeed: [Double?]

        enum CodingKeys: String, CodingKey {
            case time
            case temperature = "temperature_2m"
            case precipitation
            case precipitationProbability = "precipitation_probability"
            case windSpeed = "wind_speed_10m"
        }
    }

    // Hours without a temperature are dropped; missing precipitation/wind count as 0.
    func toDomain() -> HourlyForecast {
        let count = [
            hourly.time.count,
            hourly.temperature.count,
            hourly.precipitation.count,
            hourly.precipitationProbability.count,
            hourly.windSpeed.count
        ].min() ?? 0

        let points: [HourlyPoint] = (0..<count).compactMap { i in
            guard let temperature = hourly.temperature[i] else { return nil }
            return HourlyPoint(
                date: Date(timeIntervalSince1970: hourly.time[i]),
                temperature: temperature,
                precipitation: hourly.precipitation[i] ?? 0,
                precipitationProbability: hourly.precipitationProbability[i] ?? 0,
                windSpeed: hourly.windSpeed[i] ?? 0
            )
        }

        return HourlyForecast(
            timeZone: TimeZone(secondsFromGMT: utcOffsetSeconds) ?? .current,
            points: points
        )
    }
}
