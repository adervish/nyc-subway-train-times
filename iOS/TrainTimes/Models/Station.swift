//
//  Station.swift
//  TrainTimes
//
//  NYC Subway Station Model
//

import Foundation
import CoreLocation
import AppIntents

struct Station: Codable, Identifiable, Hashable {
    let displayName: String
    let name: String
    let borough: String
    let trains: [String]
    let platformMap: [String: String]
    let latitude: Double
    let longitude: Double
    let northLabel: String
    let southLabel: String

    var id: String { displayName }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }

    /// Calculate distance from a given location in meters
    func distance(from location: CLLocation) -> CLLocationDistance {
        self.location.distance(from: location)
    }

    /// Format trains as comma-separated string
    var trainsDisplay: String {
        trains.joined(separator: ", ")
    }
}

// MARK: - AppEntity conformance for App Intents
extension Station: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Station")

    static var defaultQuery = StationQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(displayName)",
            subtitle: "Trains: \(trainsDisplay)"
        )
    }
}

struct StationQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [Station] {
        StationManager.shared.allStations.filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [Station] {
        Array(StationManager.shared.allStations.prefix(10))
    }
}
