//
//  LocationService.swift
//  MeteoMap
//
//  Created by Artem Mandych on 10.04.2026.
//

import Foundation
import CoreLocation
import Combine

class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {

    private let manager = CLLocationManager()

    @Published var currentLocation: CLLocationCoordinate2D?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var errorMessage: String?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        authorizationStatus = manager.authorizationStatus
    }

    func requestLocationOnce() {
        let status = manager.authorizationStatus
        switch status {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            errorMessage = "Дозвіл на геолокацію відхилено. " +
                           "Увімкніть у Налаштуваннях → Privacy → Location."
        default:
            break
        }
    }

    // MARK: - Delegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        DispatchQueue.main.async {
            self.authorizationStatus = manager.authorizationStatus
            if manager.authorizationStatus == .authorizedWhenInUse ||
               manager.authorizationStatus == .authorizedAlways {
                manager.requestLocation()
            } else if manager.authorizationStatus == .denied {
                self.errorMessage = "Дозвіл на геолокацію відхилено."
            }
        }
    }

    func locationManager(_ manager: CLLocationManager,
                         didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        DispatchQueue.main.async {
            self.currentLocation = loc.coordinate
        }
    }

    func locationManager(_ manager: CLLocationManager,
                         didFailWithError error: Error) {
        // A one-shot request can fail while a fix already exists; keep the last known location silently
        if (error as? CLError)?.code == .locationUnknown, currentLocation != nil { return }
        DispatchQueue.main.async {
            // На симуляторі без налаштованої локації це нормально
            self.errorMessage = "GPS недоступний. " +
                "Скористайтесь пошуком або Xcode → Debug → Simulate Location."
        }
    }
}
