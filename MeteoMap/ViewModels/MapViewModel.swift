//
//  MapViewModel.swift
//  MeteoMap
//
//  Created by Artem Mandych on 10.04.2026.
//

import Foundation
import CoreLocation
import MapKit
import Combine
import SwiftUI

enum ActiveSheet: Identifiable {
    case bookmarks
    case forecast(title: String, coordinate: CLLocationCoordinate2D)
    case settings

    var id: String {
        switch self {
        case .bookmarks: return "bookmarks"
        case .forecast:  return "forecast"
        case .settings:  return "settings"
        }
    }
}

@MainActor
class MapViewModel: ObservableObject {

    @Published var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 50.45, longitude: 30.52),
        span: MKCoordinateSpan(latitudeDelta: 4.0, longitudeDelta: 4.0)
    )

    @Published var weatherData: WeatherData?
    @Published var selectedLayer: WeatherLayer = .temperature
    @Published var searchText: String = ""
    @Published var isLoadingWeather: Bool = false
    @Published var errorMessage: String?
    @Published var showError: Bool = false
    @Published var showSearchBar: Bool = false
    @Published var mapJumpTrigger: CLLocationCoordinate2D? = nil
    @Published var activeSheet: ActiveSheet?

    @Published var tileOverlay: MKTileOverlay?

    @AppStorage("cached_lat") private var cachedLat: Double = 50.45
    @AppStorage("cached_lon") private var cachedLon: Double = 30.52

    let settings = SettingsStore()
    let bookmarks = BookmarksStore()

    private var fetchTask: Task<Void, Never>?
    let particleSystem = WindParticleSystem()
    let locationService = LocationService()
    private var cancellables = Set<AnyCancellable>()

    init() {
        locationService.$currentLocation
            .compactMap { $0 }
            .sink { [weak self] coord in
                guard let self else { return }
                Task { await self.moveToCoordinate(coord) }
            }
            .store(in: &cancellables)

        locationService.$errorMessage
            .compactMap { $0 }
            .sink { [weak self] msg in
                self?.showSearchBar = true
                self?.triggerError(msg)
            }
            .store(in: &cancellables)

        // Re-render views that read weatherSummary when units or bookmarks change
        settings.objectWillChange
            .merge(with: bookmarks.objectWillChange)
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        updateTileOverlay()

        Task {
            await loadWeather(lat: cachedLat, lon: cachedLon)
        }
    }

    func goToMyLocation() {
        locationService.requestLocationOnce()
    }

    func moveToCoordinate(_ coord: CLLocationCoordinate2D) async {
        cachedLat = coord.latitude
        cachedLon = coord.longitude

        mapJumpTrigger = coord

        await loadWeather(lat: coord.latitude, lon: coord.longitude)
    }

    func searchCity() async {
        let city = searchText.trimmingCharacters(in: .whitespaces)
        guard city.count >= 3 else {
            triggerError("Введіть мінімум 3 символи")
            return
        }
        isLoadingWeather = true
        do {
            let coord = try await NetworkService.geocodeCity(city)
            searchText = ""
            showSearchBar = false
            await moveToCoordinate(coord)
        } catch NetworkError.noData {
            triggerError("Місто «\(city)» не знайдено")
        } catch {
            triggerError("Помилка: \(error.localizedDescription)")
        }
        isLoadingWeather = false
    }

    func loadWindField(rect: MKMapRect) async {
        var lats: [Double] = []
        var lons: [Double] = []

        for y in 0..<5 {
            for x in 0..<5 {
                let mapPoint = MKMapPoint(
                    x: rect.origin.x + (rect.size.width * Double(x) / 4.0),
                    y: rect.origin.y + (rect.size.height * Double(y) / 4.0)
                )
                lats.append(mapPoint.coordinate.latitude)
                lons.append(mapPoint.coordinate.longitude)
            }
        }

        do {
            let newGrid = try await NetworkService.fetchWindGrid(latitudes: lats, longitudes: lons)
            DispatchQueue.main.async {
                self.particleSystem.vectorField.grid = newGrid
            }
        } catch {
            print("Wind grid loading failed: \(error.localizedDescription)")
        }
    }

    func mapDidStopMoving(lat: Double, lon: Double, rect: MKMapRect) {
        fetchTask?.cancel()

        fetchTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)

            guard !Task.isCancelled else { return }

            await loadWeather(lat: lat, lon: lon)

            guard !Task.isCancelled else { return }
            await loadWindField(rect: rect)
        }
    }

    func loadWeather(lat: Double, lon: Double) async {
        isLoadingWeather = true
        do {
            weatherData = try await NetworkService.fetchWeather(lat: lat, lon: lon)
        } catch {
            triggerError("Не вдалось завантажити погоду. " +
                         "Перевірте API ключ та інтернет.")
        }
        isLoadingWeather = false
    }

    func updateTileOverlay() {
        let template =
            "https://tile.openweathermap.org/map/" +
            "\(selectedLayer.rawValue)/{z}/{x}/{y}.png" +
            "?appid=\(NetworkService.apiKey)"

        let overlay = MKTileOverlay(urlTemplate: template)
        overlay.canReplaceMapContent = false
        tileOverlay = overlay
    }

    func changeLayer(to layer: WeatherLayer) {
        selectedLayer = layer
        updateTileOverlay()
    }

    func triggerError(_ msg: String) {
        errorMessage = msg
        showError = true
    }

    var currentCoordinate: CLLocationCoordinate2D? {
        weatherData?.coord.coordinate
    }

    // OpenWeatherMap returns an empty name for points outside settlements (e.g. sea)
    var currentLocationName: String {
        guard let w = weatherData else { return "" }
        return w.name.isEmpty ? w.coord.coordinate.formatted : w.name
    }

    var isCurrentLocationBookmarked: Bool {
        guard let coord = currentCoordinate else { return false }
        return bookmarks.bookmark(near: coord) != nil
    }

    func toggleBookmarkForCurrentLocation() {
        guard let coord = currentCoordinate else { return }
        if let existing = bookmarks.bookmark(near: coord) {
            bookmarks.remove(existing)
        } else {
            bookmarks.add(name: currentLocationName, coordinate: coord)
        }
    }

    func openForecast() {
        guard let coord = currentCoordinate else { return }
        activeSheet = .forecast(title: currentLocationName, coordinate: coord)
    }

    func select(_ bookmark: Bookmark) {
        activeSheet = nil
        Task { await moveToCoordinate(bookmark.coordinate) }
    }

    var weatherSummary: String {
        guard let w = weatherData else {
            return "Завантаження погодних даних..."
        }
        // OpenWeatherMap returns Kelvin and m/s by default; convert to user units
        let temp  = settings.temperatureUnit.format(celsius: w.main.temp.kelvinToCelsius)
        let desc  = w.weather.first?.description.capitalized ?? ""
        let wind  = settings.windSpeedUnit.format(metersPerSecond: w.wind.speed)
        let humid = "\(w.main.humidity)%"
        return "📍 \(currentLocationName)  \(temp)  \(desc)  💨 \(wind)  💧 \(humid)"
    }
}
