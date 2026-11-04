//
//  LegendView.swift
//  MeteoMap
//
//  Created by Artem Mandych on 10.04.2026.
//

import SwiftUI

struct LegendView: View {

    let layer: WeatherLayer
    let temperatureUnit: TemperatureUnit
    let windSpeedUnit: WindSpeedUnit

    var body: some View {
        let labels = legendLabels
        VStack(spacing: 3) {
            LinearGradient(
                colors: layer.legendColors,
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 8)

            HStack {
                ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                    Text(label)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.white)
                    if index < labels.count - 1 {
                        Spacer()
                    }
                }
            }
            .padding(.horizontal, 4)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.75))
    }

    // Tile colors are fixed by the provider, so only the labels are converted to user units
    private var legendLabels: [String] {
        switch layer {
        case .temperature:
            let celsius: [Double] = [-20, -10, 0, 10, 20, 30, 40]
            return celsius.map { "\(Int(temperatureUnit.convert(fromCelsius: $0).rounded()))°" }
        case .precipitation:
            return ["0", "1", "2", "3", "7", "20", "30 мм"]
        case .wind:
            let kilometersPerHour: [Double] = [0, 5, 15, 25, 35, 50, 100]
            var labels = kilometersPerHour.map {
                "\(Int(windSpeedUnit.convert(fromMetersPerSecond: $0 / 3.6).rounded()))"
            }
            labels[labels.count - 1] += " \(windSpeedUnit.symbol)"
            return labels
        }
    }
}

extension WeatherLayer {
    var legendColors: [Color] {
        switch self {
        case .temperature:
            return [
                Color(hex: "#821692"),
                Color(hex: "#020CB6"),
                Color(hex: "#0469D5"),
                Color(hex: "#04D5CC"),
                Color(hex: "#04D519"),
                Color(hex: "#D5D504"),
                Color(hex: "#D56B04"),
                Color(hex: "#D50404")
            ]
        case .precipitation:
            return [
                Color(hex: "#D5F5E3"),
                Color(hex: "#82E0AA"),
                Color(hex: "#27AE60"),
                Color(hex: "#2ECC71").opacity(0.8),
                Color(hex: "#1A5276"),
                Color(hex: "#154360"),
                Color(hex: "#7D3C98")
            ]
        case .wind:
            return [
                Color(hex: "#FDFEFE"),
                Color(hex: "#AED6F1"),
                Color(hex: "#2980B9"),
                Color(hex: "#1ABC9C"),
                Color(hex: "#F1C40F"),
                Color(hex: "#E67E22"),
                Color(hex: "#C0392B"),
                Color(hex: "#6C3483")
            ]
        }
    }

    var accentColor: Color {
        switch self {
        case .temperature:   return Color(hex: "#D56B04")
        case .precipitation: return Color(hex: "#27AE60")
        case .wind:          return Color(hex: "#1ABC9C")
        }
    }
}

extension Color {
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: h).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8)  & 0xFF) / 255
        let b = Double(int         & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
