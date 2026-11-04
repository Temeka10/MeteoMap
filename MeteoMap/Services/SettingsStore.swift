//
//  SettingsStore.swift
//  MeteoMap
//
//  Created by Artem Mandych.
//

import Foundation
import Combine

final class SettingsStore: ObservableObject {

    private enum Keys {
        static let temperatureUnit = "settings_temperature_unit"
        static let windSpeedUnit   = "settings_wind_speed_unit"
    }

    private let defaults: UserDefaults

    @Published var temperatureUnit: TemperatureUnit {
        didSet { defaults.set(temperatureUnit.rawValue, forKey: Keys.temperatureUnit) }
    }

    @Published var windSpeedUnit: WindSpeedUnit {
        didSet { defaults.set(windSpeedUnit.rawValue, forKey: Keys.windSpeedUnit) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        temperatureUnit = defaults.string(forKey: Keys.temperatureUnit)
            .flatMap(TemperatureUnit.init(rawValue:)) ?? .celsius
        windSpeedUnit = defaults.string(forKey: Keys.windSpeedUnit)
            .flatMap(WindSpeedUnit.init(rawValue:)) ?? .metersPerSecond
    }

    func unitSymbol(for layer: WeatherLayer) -> String {
        switch layer {
        case .temperature:   return temperatureUnit.symbol
        case .precipitation: return "мм"
        case .wind:          return windSpeedUnit.symbol
        }
    }

    func resetToDefaults() {
        temperatureUnit = .celsius
        windSpeedUnit = .metersPerSecond
    }
}
