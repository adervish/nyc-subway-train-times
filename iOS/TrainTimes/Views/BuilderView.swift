//
//  BuilderView.swift
//  TrainTimes
//
//  Station selector and train times builder UI
//

import SwiftUI

struct BuilderView: View {
    @StateObject private var stationManager = StationManager.shared
    @StateObject private var locationManager = LocationManager.shared

    @State private var selectedStation: Station?
    @State private var selectedTrains: Set<String> = []
    @State private var direction: Direction = .north
    @State private var searchText = ""
    @State private var trainTimesResponse: TrainTimesResponse?
    @State private var isLoading = false
    @State private var error: Error?
    @State private var showingNearbyStations = false

    var filteredStations: [Station] {
        if searchText.isEmpty {
            return stationManager.allStations
        }
        return stationManager.search(query: searchText)
    }

    var body: some View {
        NavigationStack {
            Form {
                // Location-based selection
                Section {
                    Button(action: findNearestStation) {
                        Label("Find Nearest Station", systemImage: "location.fill")
                    }
                    .disabled(locationManager.authorizationStatus != .authorizedWhenInUse &&
                             locationManager.authorizationStatus != .authorizedAlways)
                }

                // Station selection
                Section("Station") {
                    NavigationLink {
                        StationPickerView(
                            selectedStation: $selectedStation,
                            searchText: $searchText
                        )
                    } label: {
                        HStack {
                            Text("Station")
                            Spacer()
                            Text(selectedStation?.displayName ?? "Select...")
                                .foregroundColor(.secondary)
                        }
                    }
                }

                // Train selection
                if let station = selectedStation {
                    Section("Trains") {
                        ForEach(station.trains, id: \\.self) { train in
                            Toggle(isOn: binding(for: train)) {
                                HStack {
                                    Circle()
                                        .fill(trainColor(for: train))
                                        .frame(width: 24, height: 24)
                                        .overlay {
                                            Text(train)
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                    Text(train)
                                }
                            }
                        }
                    }

                    // Direction selection
                    Section("Direction") {
                        Picker("Direction", selection: $direction) {
                            Text(station.northLabel.isEmpty ? "North" : station.northLabel)
                                .tag(Direction.north)
                            Text(station.southLabel.isEmpty ? "South" : station.southLabel)
                                .tag(Direction.south)
                        }
                        .pickerStyle(.segmented)
                    }

                    // Fetch button
                    Section {
                        Button(action: fetchTrainTimes) {
                            HStack {
                                Spacer()
                                if isLoading {
                                    ProgressView()
                                } else {
                                    Text("Get Train Times")
                                        .bold()
                                }
                                Spacer()
                            }
                        }
                        .disabled(selectedTrains.isEmpty || isLoading)
                    }
                }

                // Results
                if let response = trainTimesResponse {
                    TrainTimesResultView(response: response)
                }

                // Error display
                if let error = error {
                    Section {
                        Text(error.localizedDescription)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Train Times")
            .onAppear {
                if locationManager.authorizationStatus == .notDetermined {
                    locationManager.requestPermission()
                }
            }
        }
    }

    // MARK: - Helper Methods

    private func binding(for train: String) -> Binding<Bool> {
        Binding(
            get: { selectedTrains.contains(train) },
            set: { isSelected in
                if isSelected {
                    selectedTrains.insert(train)
                } else {
                    selectedTrains.remove(train)
                }
            }
        )
    }

    private func findNearestStation() {
        Task {
            do {
                isLoading = true
                error = nil

                let location = try await locationManager.getCurrentLocation()
                let nearestStations = stationManager.findNearest(to: location, limit: 1)

                if let nearest = nearestStations.first {
                    selectedStation = nearest
                    selectedTrains = Set(nearest.trains)
                }

                isLoading = false
            } catch {
                self.error = error
                isLoading = false
            }
        }
    }

    private func fetchTrainTimes() {
        guard let station = selectedStation else { return }

        Task {
            do {
                isLoading = true
                error = nil

                let response = try await TrainTimesAPI.shared.fetchTrainTimes(
                    station: station,
                    trains: Array(selectedTrains),
                    direction: direction
                )

                trainTimesResponse = response
                isLoading = false
            } catch {
                self.error = error
                isLoading = false
            }
        }
    }

    private func trainColor(for train: String) -> Color {
        // NYC Subway line colors (approximate)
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

// MARK: - Station Picker View
struct StationPickerView: View {
    @Binding var selectedStation: Station?
    @Binding var searchText: String
    @StateObject private var stationManager = StationManager.shared
    @Environment(\\.dismiss) var dismiss

    var filteredStations: [Station] {
        if searchText.isEmpty {
            return stationManager.allStations
        }
        return stationManager.search(query: searchText)
    }

    var body: some View {
        List(filteredStations) { station in
            Button {
                selectedStation = station
                dismiss()
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(station.displayName)
                        .font(.headline)
                    Text("Trains: \(station.trainsDisplay)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .searchable(text: $searchText, prompt: "Search stations...")
        .navigationTitle("Select Station")
    }
}
