//
//  ForecastView.swift
//  MeteoMap
//
//  Created by Artem Mandych.
//

import SwiftUI
import Charts
import CoreLocation

struct ForecastView: View {

    let title: String
    let coordinate: CLLocationCoordinate2D

    @ObservedObject var settings: SettingsStore
    @StateObject private var viewModel: ForecastViewModel
    @Environment(\.dismiss) private var dismiss

    init(
        title: String,
        coordinate: CLLocationCoordinate2D,
        initialMetric: WeatherLayer,
        settings: SettingsStore
    ) {
        self.title = title
        self.coordinate = coordinate
        self.settings = settings
        _viewModel = StateObject(wrappedValue: ForecastViewModel(metric: initialMetric, settings: settings))
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Picker("Показник", selection: $viewModel.metric) {
                    ForEach(WeatherLayer.allCases) { layer in
                        Text(layer.displayName).tag(layer)
                    }
                }
                .pickerStyle(.segmented)

                content

                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
            .task { await load() }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView("Завантаження прогнозу...")
                .frame(maxWidth: .infinity, minHeight: 240)

        case .failed(let message):
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.largeTitle)
                    .foregroundColor(.orange)
                Text(message)
                    .multilineTextAlignment(.center)
                Button("Повторити") {
                    Task { await load() }
                }
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, minHeight: 240)

        case .loaded(let forecast):
            let hourFormatter = Self.hourFormatter(timeZone: forecast.timeZone)
            VStack(alignment: .leading, spacing: 12) {
                Text("\(viewModel.metric.displayName), \(viewModel.unitSymbol)")
                    .font(.headline)
                chart(for: forecast, hourFormatter: hourFormatter)
                Text(viewModel.summary(for: forecast))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                hourlyList(for: forecast, hourFormatter: hourFormatter)
            }
        }
    }

    private func load() async {
        await viewModel.load(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }

    private func chart(for forecast: HourlyForecast, hourFormatter: DateFormatter) -> some View {
        let domain = viewModel.yDomain(for: forecast)
        let color = viewModel.metric.accentColor

        return Chart(forecast.points) { point in
            let value = viewModel.value(of: point)

            if viewModel.metric == .precipitation {
                BarMark(
                    x: .value("Час", point.date, unit: .hour),
                    y: .value("Опади", value)
                )
                .foregroundStyle(color)
            } else {
                AreaMark(
                    x: .value("Час", point.date),
                    yStart: .value("Мінімум", domain.lowerBound),
                    yEnd: .value("Значення", value)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [color.opacity(0.45), color.opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Час", point.date),
                    y: .value("Значення", value)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(color)
                .lineStyle(StrokeStyle(lineWidth: 2))
            }
        }
        .chartYScale(domain: domain)
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 3)) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(hourFormatter.string(from: date))
                    }
                }
            }
        }
        .frame(height: 220)
    }

    private func hourlyList(for forecast: HourlyForecast, hourFormatter: DateFormatter) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(forecast.points) { point in
                    VStack(spacing: 6) {
                        Text(hourFormatter.string(from: point.date))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(settings.temperatureUnit.format(celsius: point.temperature))
                            .font(.subheadline.weight(.semibold))
                        Text("💧 \(point.precipitationProbability)%")
                            .font(.caption2)
                        Text(settings.windSpeedUnit.format(metersPerSecond: point.windSpeed))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 10)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(10)
                }
            }
        }
    }

    // Hours are shown in the location's time zone, not the device's
    private static func hourFormatter(timeZone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        formatter.timeZone = timeZone
        return formatter
    }
}
