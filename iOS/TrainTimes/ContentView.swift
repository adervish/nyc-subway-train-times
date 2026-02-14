//
//  ContentView.swift
//  TrainTimes
//
//  Main app view with tabs
//

import SwiftUI

struct ContentView: View {
    @StateObject private var locationManager = LocationManager.shared

    var body: some View {
        TabView {
            // Builder tab
            BuilderView()
                .tabItem {
                    Label("Builder", systemImage: "wrench.and.screwdriver")
                }

            // Nearby stations tab
            NearbyStationsView()
                .tabItem {
                    Label("Nearby", systemImage: "location.fill")
                }

            // Settings tab
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
    }
}

// MARK: - Nearby Stations View
struct NearbyStationsView: View {
    @StateObject private var locationManager = LocationManager.shared
    @StateObject private var stationManager = StationManager.shared

    @State private var nearbyStations: [Station] = []
    @State private var isLoading = false
    @State private var error: Error?

    var body: some View {
        NavigationStack {
            List {
                if isLoading {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                } else if let error = error {
                    Section {
                        Text(error.localizedDescription)
                            .foregroundColor(.red)
                    }
                } else if nearbyStations.isEmpty {
                    Section {
                        Text("No nearby stations found")
                            .foregroundColor(.secondary)
                    }
                } else {
                    ForEach(nearbyStations) { station in
                        NavigationLink {
                            StationDetailView(station: station)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(station.displayName)
                                    .font(.headline)
                                Text("Trains: \(station.trainsDisplay)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                if let location = locationManager.location {
                                    let distance = station.distance(from: location)
                                    Text(formatDistance(distance))
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Nearby Stations")
            .toolbar {
                Button {
                    Task {
                        await loadNearbyStations()
                    }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .onAppear {
                if locationManager.authorizationStatus == .notDetermined {
                    locationManager.requestPermission()
                }
                Task {
                    await loadNearbyStations()
                }
            }
        }
    }

    private func loadNearbyStations() async {
        guard locationManager.authorizationStatus == .authorizedWhenInUse ||
              locationManager.authorizationStatus == .authorizedAlways else {
            error = LocationError.notAuthorized
            return
        }

        isLoading = true
        error = nil

        do {
            let location = try await locationManager.getCurrentLocation()
            nearbyStations = stationManager.findNearest(to: location, limit: 10)
            isLoading = false
        } catch {
            self.error = error
            isLoading = false
        }
    }

    private func formatDistance(_ distance: CLLocationDistance) -> String {
        if distance < 1000 {
            return String(format: "%.0f m", distance)
        } else {
            return String(format: "%.1f km", distance / 1000)
        }
    }
}

// MARK: - Station Detail View
struct StationDetailView: View {
    let station: Station

    @State private var selectedTrains: Set<String>
    @State private var direction: Direction = .north
    @State private var trainTimesResponse: TrainTimesResponse?
    @State private var isLoading = false
    @State private var error: Error?

    init(station: Station) {
        self.station = station
        _selectedTrains = State(initialValue: Set(station.trains))
    }

    var body: some View {
        Form {
            Section("Station Info") {
                LabeledContent("Borough", value: station.borough)
                LabeledContent("Trains", value: station.trainsDisplay)
            }

            Section("Select Trains") {
                ForEach(station.trains, id: \\.self) { train in
                    Toggle(isOn: binding(for: train)) {
                        Text(train)
                    }
                }
            }

            Section("Direction") {
                Picker("Direction", selection: $direction) {
                    Text(station.northLabel.isEmpty ? "North" : station.northLabel)
                        .tag(Direction.north)
                    Text(station.southLabel.isEmpty ? "South" : station.southLabel)
                        .tag(Direction.south)
                }
                .pickerStyle(.segmented)
            }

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

            if let response = trainTimesResponse {
                TrainTimesResultView(response: response)
            }

            if let error = error {
                Section {
                    Text(error.localizedDescription)
                        .foregroundColor(.red)
                }
            }
        }
        .navigationTitle(station.name)
    }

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

    private func fetchTrainTimes() {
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
}

// MARK: - Settings View
struct SettingsView: View {
    @StateObject private var locationManager = LocationManager.shared

    var body: some View {
        NavigationStack {
            Form {
                Section("Location") {
                    LabeledContent("Status") {
                        Text(locationStatusText)
                            .foregroundColor(locationStatusColor)
                    }

                    if locationManager.authorizationStatus != .authorizedWhenInUse &&
                       locationManager.authorizationStatus != .authorizedAlways {
                        Button("Request Location Access") {
                            locationManager.requestPermission()
                        }
                    }

                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                }

                Section("Siri & Shortcuts") {
                    Text("Say 'Hey Siri, Trains' to get times for your nearest station.")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Button("Add to Siri") {
                        // Siri automatically handles App Shortcuts
                        // Just inform the user
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "1.0")
                    LabeledContent("Stations", value: "391")
                    Link("GitHub Repository", destination: URL(string: "https://github.com/yourusername/train-times")!)
                }
            }
            .navigationTitle("Settings")
        }
    }

    private var locationStatusText: String {
        switch locationManager.authorizationStatus {
        case .notDetermined: return "Not Determined"
        case .restricted: return "Restricted"
        case .denied: return "Denied"
        case .authorizedAlways: return "Authorized"
        case .authorizedWhenInUse: return "Authorized"
        @unknown default: return "Unknown"
        }
    }

    private var locationStatusColor: Color {
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: return .green
        case .denied, .restricted: return .red
        default: return .orange
        }
    }
}
