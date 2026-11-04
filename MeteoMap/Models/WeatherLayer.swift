//
//  WeatherLayer.swift
//  MeteoMap
//
//  Created by Artem Mandych on 10.04.2026.
//

import Foundation

import Foundation

enum WeatherLayer: String, CaseIterable, Identifiable {
    case temperature   = "temp_new"
    case precipitation = "precipitation_new"
    case wind          = "wind_new"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .temperature:   return "Температура"
        case .precipitation: return "Опади"
        case .wind:          return "Вітер"
        }
    }

    var icon: String {
        switch self {
        case .temperature:   return "thermometer.medium"
        case .precipitation: return "cloud.rain"
        case .wind:          return "wind"
        }
    }

    // Прозорість OWM тайлу для кожного шару
    var tileAlpha: CGFloat {
        switch self {
        case .temperature:   return 0.75
        case .precipitation: return 0.80
        case .wind:          return 0.45  // вітер — менш інтенсивний бо є particles
        }
    }
}
