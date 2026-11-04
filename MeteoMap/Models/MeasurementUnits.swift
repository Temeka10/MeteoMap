//
//  MeasurementUnits.swift
//  MeteoMap
//
//  Created by Artem Mandych.
//

import Foundation

enum TemperatureUnit: String, CaseIterable, Identifiable {
    case celsius
    case fahrenheit

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .celsius:    return "Цельсій (°C)"
        case .fahrenheit: return "Фаренгейт (°F)"
        }
    }

    var symbol: String {
        switch self {
        case .celsius:    return "°C"
        case .fahrenheit: return "°F"
        }
    }

    func convert(fromCelsius value: Double) -> Double {
        switch self {
        case .celsius:    return value
        case .fahrenheit: return value * 9 / 5 + 32
        }
    }

    // Rounding through Int avoids the "-0°C" artifact for values in (-0.5, 0)
    func format(celsius value: Double) -> String {
        "\(Int(convert(fromCelsius: value).rounded()))\(symbol)"
    }
}

enum WindSpeedUnit: String, CaseIterable, Identifiable {
    case metersPerSecond
    case kilometersPerHour
    case milesPerHour

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .metersPerSecond:   return "Метри за секунду (м/с)"
        case .kilometersPerHour: return "Кілометри за годину (км/год)"
        case .milesPerHour:      return "Милі за годину (mph)"
        }
    }

    var symbol: String {
        switch self {
        case .metersPerSecond:   return "м/с"
        case .kilometersPerHour: return "км/год"
        case .milesPerHour:      return "mph"
        }
    }

    func convert(fromMetersPerSecond value: Double) -> Double {
        switch self {
        case .metersPerSecond:   return value
        case .kilometersPerHour: return value * 3.6
        case .milesPerHour:      return value * 2.236936
        }
    }

    func format(metersPerSecond value: Double) -> String {
        String(format: "%.1f ", convert(fromMetersPerSecond: value)) + symbol
    }
}
