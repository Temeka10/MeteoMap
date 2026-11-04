//
//  ContentView.swift
//  MeteoMap
//
//  Created by Artem Mandych on 10.04.2026.
//

import SwiftUI
import MapKit

struct ContentView: View {

    @StateObject private var viewModel = MapViewModel()

    var body: some View {
        ZStack {

            MapView(viewModel: viewModel)
                .ignoresSafeArea()

            VStack(spacing: 0) {

                VStack(spacing: 8) {

                    if viewModel.showSearchBar {
                        SearchBarView(viewModel: viewModel)
                            .padding(.horizontal, 16)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    HStack(spacing: 8) {
                        LayerPickerControl(viewModel: viewModel)
                        WindyButton(icon: "gearshape.fill", active: false) {
                            viewModel.activeSheet = .settings
                        }
                        .accessibilityLabel("Налаштування")
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.top, 56)

                Spacer()

                HStack {
                    Spacer()
                    VStack(spacing: 10) {
                        WindyButton(
                            icon: "magnifyingglass",
                            active: viewModel.showSearchBar
                        ) {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                viewModel.showSearchBar.toggle()
                            }
                        }
                        .accessibilityLabel("Пошук міста")

                        WindyButton(icon: "location.fill", active: false) {
                            viewModel.goToMyLocation()
                        }
                        .accessibilityLabel("Моя локація")

                        WindyButton(icon: "list.star", active: false) {
                            viewModel.activeSheet = .bookmarks
                        }
                        .accessibilityLabel("Обрані локації")

                        WindyButton(icon: "chart.xyaxis.line", active: false) {
                            viewModel.openForecast()
                        }
                        .disabled(viewModel.currentCoordinate == nil)
                        .accessibilityLabel("Погодинний прогноз")
                    }
                    .padding(.trailing, 12)
                }
                .padding(.bottom, 120)

                VStack(spacing: 0) {

                    HStack(spacing: 6) {
                        if viewModel.isLoadingWeather {
                            ProgressView().tint(.white).scaleEffect(0.75)
                        }
                        Text(viewModel.weatherSummary)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Spacer()
                        Button {
                            viewModel.toggleBookmarkForCurrentLocation()
                        } label: {
                            Image(systemName: viewModel.isCurrentLocationBookmarked ? "star.fill" : "star")
                                .foregroundColor(.yellow)
                        }
                        .disabled(viewModel.currentCoordinate == nil)
                        .accessibilityLabel(
                            viewModel.isCurrentLocationBookmarked
                                ? "Видалити з обраних"
                                : "Додати до обраних"
                        )
                        Text(viewModel.settings.unitSymbol(for: viewModel.selectedLayer))
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.80))

                    LegendView(
                        layer: viewModel.selectedLayer,
                        temperatureUnit: viewModel.settings.temperatureUnit,
                        windSpeedUnit: viewModel.settings.windSpeedUnit
                    )
                }
                .ignoresSafeArea(edges: .bottom)
            }
        }

        .alert("Увага", isPresented: $viewModel.showError) {
            Button("ОК", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }

        .sheet(item: $viewModel.activeSheet) { sheet in
            switch sheet {
            case .bookmarks:
                BookmarksView(viewModel: viewModel)
            case .forecast(let title, let coordinate):
                ForecastView(
                    title: title,
                    coordinate: coordinate,
                    initialMetric: viewModel.selectedLayer,
                    settings: viewModel.settings
                )
            case .settings:
                SettingsView(settings: viewModel.settings)
            }
        }

        .onAppear {
            viewModel.goToMyLocation()
        }

        .animation(.easeInOut(duration: 0.25), value: viewModel.showSearchBar)
        .animation(.easeInOut(duration: 0.25), value: viewModel.selectedLayer)
        .preferredColorScheme(.dark)
    }
}

struct WindyButton: View {
    let icon: String
    let active: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(active ? .black : .white)
                .frame(width: 42, height: 42)
                .background(
                    active
                    ? Color.white
                    : Color.white.opacity(0.15)
                )
                .clipShape(Circle())
                .overlay(
                    Circle().stroke(
                        Color.white.opacity(0.3), lineWidth: 0.5
                    )
                )
        }
    }
}

struct LayerPickerControl: View {
    @ObservedObject var viewModel: MapViewModel

    var body: some View {
        HStack(spacing: 6) {
            ForEach(WeatherLayer.allCases) { layer in
                Button {
                    viewModel.changeLayer(to: layer)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: layer.icon)
                            .font(.system(size: 12))
                        Text(layer.displayName)
                            .font(.system(size: 12, weight: .medium))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(
                        viewModel.selectedLayer == layer
                        ? Color.white.opacity(0.25)
                        : Color.black.opacity(0.45)
                    )
                    .foregroundColor(.white)
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(
                                viewModel.selectedLayer == layer
                                ? Color.white.opacity(0.8)
                                : Color.white.opacity(0.2),
                                lineWidth: 1
                            )
                    )
                }
            }
            Spacer()
        }
    }
}

#Preview {
    ContentView()
}
