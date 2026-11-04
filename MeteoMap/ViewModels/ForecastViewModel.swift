//
//  ForecastViewModel.swift
//  MeteoMap
//
//  Created by Artem Mandych.
//

import Foundation
import Combine

@MainActor
final class ForecastViewModel: ObservableObject {

    enum State {
        case loading
        case loaded(HourlyForecast)
        case failed(String)
    }

    @Published private(set) var state: State = .loading
    @Published var metric: WeatherLayer

    private let settings: SettingsStore

    init(metric: WeatherLayer, settings: SettingsStore) {
        self.metric = metric
        self.settings = settings
    }

    func load(latitude: Double, longitude: Double) async {
        state = .loading
        do {
            let forecast = try await NetworkService.fetchHourlyForecast(lat: latitude, lon: longitude)
            state = .loaded(forecast)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    var unitSymbol: String {
        settings.unitSymbol(for: metric)
    }

    func value(of point: HourlyPoint) -> Double {
        switch metric {
        case .temperature:
            return settings.temperatureUnit.convert(fromCelsius: point.temperature)
        case .precipitation:
            return point.precipitation
        case .wind:
            return settings.windSpeedUnit.convert(fromMetersPerSecond: point.windSpeed)
        }
    }

    func yDomain(for forecast: HourlyForecast) -> ClosedRange<Double> {
        let values = forecast.points.map(value(of:))
        guard let minValue = values.min(), let maxValue = values.max() else { return 0...1 }

        switch metric {
        case .temperature:
            let padding = max((maxValue - minValue) * 0.15, 1)
            return (minValue - padding)...(maxValue + padding)
        case .precipitation, .wind:
            return 0...max(maxValue * 1.2, 1)
        }
    }

    func summary(for forecast: HourlyForecast) -> String {
        let points = forecast.points
        switch metric {
        case .temperature:
            guard let low = points.map(\.temperature).min(),
                  let high = points.map(\.temperature).max() else { return "" }
            let unit = settings.temperatureUnit
            return "Мін: \(unit.format(celsius: low))   Макс: \(unit.format(celsius: high))"
        case .precipitation:
            let total = points.map(\.precipitation).reduce(0, +)
            return String(format: "Сума опадів за %d год: %.1f мм", points.count, total)
        case .wind:
            guard let peak = points.map(\.windSpeed).max() else { return "" }
            return "Макс. швидкість вітру: " + settings.windSpeedUnit.format(metersPerSecond: peak)
        }
    }
}
