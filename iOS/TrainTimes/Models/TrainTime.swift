//
//  TrainTime.swift
//  TrainTimes
//
//  Model for train departure times
//

import Foundation

struct TrainTime: Identifiable, Codable {
    let id = UUID()
    let routeId: String
    let times: [String]

    var display: String {
        "\(routeId): \(times.joined(separator: ", "))"
    }
}

struct TrainTimesResponse {
    let station: Station
    let direction: Direction
    let trainTimes: [TrainTime]

    var isEmpty: Bool {
        trainTimes.isEmpty
    }

    var spokenSummary: String {
        if isEmpty {
            return "No trains found at \(station.name)"
        }

        let trainSummaries = trainTimes.map { train in
            let timesText = train.times.joined(separator: ", ")
            return "\(train.routeId) train: \(timesText)"
        }

        return "At \(station.name), the next trains are: \(trainSummaries.joined(separator: ". "))"
    }
}

enum Direction: String, Codable, CaseIterable {
    case north = "N"
    case south = "S"

    var displayName: String {
        switch self {
        case .north: return "Northbound"
        case .south: return "Southbound"
        }
    }
}
