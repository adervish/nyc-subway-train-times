import fs from 'fs';
import { STATIONS } from './stations-data.js';

// Generate Swift Station array
const swiftStations = STATIONS.map(station => {
  const platformMapEntries = Object.entries(station.platformMap)
    .map(([key, value]) => `"${key}": "${value}"`)
    .join(', ');

  return `        Station(
            displayName: "${station.displayName}",
            name: "${station.name.replace(/"/g, '\\"')}",
            borough: "${station.borough}",
            trains: [${station.trains.map(t => `"${t}"`).join(', ')}],
            platformMap: [${platformMapEntries}],
            latitude: ${station.latitude},
            longitude: ${station.longitude},
            northLabel: "${station.northLabel}",
            southLabel: "${station.southLabel}"
        )`;
}).join(',\n');

const output = `//
//  StationManager.swift
//  TrainTimes
//
//  Manages all NYC subway stations and provides location-based queries
//

import Foundation
import CoreLocation

@MainActor
class StationManager: ObservableObject {
    static let shared = StationManager()

    @Published private(set) var allStations: [Station] = [
${swiftStations}
    ]

    private init() {}

    /// Find the nearest station to a given location
    func findNearest(to location: CLLocation, limit: Int = 5) -> [Station] {
        allStations
            .map { station in
                (station: station, distance: station.distance(from: location))
            }
            .sorted { $0.distance < $1.distance }
            .prefix(limit)
            .map { $0.station }
    }

    /// Find a station by display name
    func findStation(byDisplayName name: String) -> Station? {
        allStations.first { $0.displayName == name }
    }

    /// Search stations by name
    func search(query: String) -> [Station] {
        guard !query.isEmpty else { return allStations }
        let lowercased = query.lowercased()
        return allStations.filter {
            $0.name.lowercased().contains(lowercased) ||
            $0.displayName.lowercased().contains(lowercased)
        }
    }

    /// Get stations serving specific trains
    func stations(serving trains: [String]) -> [Station] {
        allStations.filter { station in
            trains.contains { train in
                station.trains.contains(train)
            }
        }
    }
}
`;

fs.writeFileSync('./iOS/TrainTimes/Services/StationManager.swift', output);
console.log(`Generated StationManager.swift with ${STATIONS.length} stations`);
