//
//  GetTrainTimesIntent.swift
//  TrainTimes
//
//  App Intent for "Hey Siri, Trains" integration
//

import AppIntents
import CoreLocation
import Foundation

struct GetTrainTimesIntent: AppIntent {
    static var title: LocalizedStringResource = "Get Train Times"
    static var description = IntentDescription("Get the next train departure times at your nearest subway station")
    static var openAppWhenRun: Bool = false // Can run without opening the app

    // Optional parameters
    @Parameter(title: "Station", description: "Specific station (optional)")
    var station: Station?

    @Parameter(title: "Direction", default: .north)
    var direction: Direction

    static var parameterSummary: some ParameterSummary {
        Summary("Get train times at \\(\\$station)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
        // Get the station (use parameter or find nearest)
        let targetStation: Station
        if let providedStation = station {
            targetStation = providedStation
        } else {
            // Find nearest station using location
            let locationManager = await LocationManager.shared
            let location = try await locationManager.getCurrentLocation()

            let stationManager = await StationManager.shared
            guard let nearest = stationManager.findNearest(to: location, limit: 1).first else {
                throw IntentError.noStationFound
            }
            targetStation = nearest
        }

        // Fetch train times for all trains at the station
        let response = try await TrainTimesAPI.shared.fetchTrainTimes(
            station: targetStation,
            trains: nil, // All trains
            direction: direction
        )

        // Create dialog for Siri to speak
        let dialog = IntentDialog(response.spokenSummary)

        // Create a view to show in Siri
        return .result(
            dialog: dialog,
            view: TrainTimesSnippetView(response: response)
        )
    }
}

// MARK: - Snippet View for Siri
struct TrainTimesSnippetView: View {
    let response: TrainTimesResponse

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Station header
            HStack {
                Image(systemName: "tram.fill")
                    .foregroundColor(.blue)
                VStack(alignment: .leading) {
                    Text(response.station.name)
                        .font(.headline)
                    Text(response.direction.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Divider()

            // Train times
            if response.isEmpty {
                Text("No trains found")
                    .foregroundColor(.secondary)
            } else {
                ForEach(response.trainTimes.prefix(5)) { trainTime in
                    HStack {
                        // Train badge
                        Circle()
                            .fill(trainColor(for: trainTime.routeId))
                            .frame(width: 28, height: 28)
                            .overlay {
                                Text(trainTime.routeId)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                            }

                        Text(trainTime.times.joined(separator: ", "))
                            .font(.body)
                    }
                }
            }
        }
        .padding()
    }

    private func trainColor(for train: String) -> Color {
        switch train {
        case "A", "C", "E": return .blue
        case "B", "D", "F", "M": return .orange
        case "G": return .green
        case "J", "Z": return .brown
        case "L": return Color(red: 0.7, green: 0.7, blue: 0.7)
        case "N", "Q", "R", "W": return .yellow
        case "1", "2", "3": return .red
        case "4", "5", "6": return Color(red: 0.0, green: 0.6, blue: 0.3)
        case "7": return Color(red: 0.6, green: 0.0, blue: 0.6)
        case "S": return Color(red: 0.5, green: 0.5, blue: 0.5)
        default: return .gray
        }
    }
}

// MARK: - Intent Errors
enum IntentError: LocalizedError {
    case noStationFound
    case locationNotAvailable

    var errorDescription: String? {
        switch self {
        case .noStationFound:
            return "Could not find a nearby subway station"
        case .locationNotAvailable:
            return "Location is not available. Please enable location services."
        }
    }
}
