//
//  LocationManager.swift
//  TrainTimes
//
//  Handles user location services
//

import Foundation
import CoreLocation
import Combine

@MainActor
class LocationManager: NSObject, ObservableObject {
    static let shared = LocationManager()

    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus
    @Published var error: Error?

    private let locationManager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation, Error>?

    override private init() {
        self.authorizationStatus = locationManager.authorizationStatus
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
    }

    /// Request location permission
    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }

    /// Get current location (async)
    func getCurrentLocation() async throws -> CLLocation {
        // Check authorization status
        guard authorizationStatus == .authorizedWhenInUse ||
              authorizationStatus == .authorizedAlways else {
            throw LocationError.notAuthorized
        }

        // Return cached location if recent (< 1 minute old)
        if let location = location,
           Date().timeIntervalSince(location.timestamp) < 60 {
            return location
        }

        // Request new location
        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            locationManager.requestLocation()
        }
    }

    /// Start continuous location updates
    func startUpdating() {
        locationManager.startUpdatingLocation()
    }

    /// Stop continuous location updates
    func stopUpdating() {
        locationManager.stopUpdatingLocation()
    }
}

// MARK: - CLLocationManagerDelegate
extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {
        Task { @MainActor in
            guard let newLocation = locations.last else { return }
            self.location = newLocation

            // Fulfill continuation if waiting
            if let continuation = self.continuation {
                self.continuation = nil
                continuation.resume(returning: newLocation)
            }
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {
        Task { @MainActor in
            self.error = error

            // Reject continuation if waiting
            if let continuation = self.continuation {
                self.continuation = nil
                continuation.resume(throwing: error)
            }
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(
        _ manager: CLLocationManager
    ) {
        Task { @MainActor in
            self.authorizationStatus = manager.authorizationStatus
        }
    }
}

// MARK: - LocationError
enum LocationError: LocalizedError {
    case notAuthorized
    case locationUnavailable
    case timeout

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Location access is not authorized. Please enable location services in Settings."
        case .locationUnavailable:
            return "Unable to determine your location. Please try again."
        case .timeout:
            return "Location request timed out. Please try again."
        }
    }
}
