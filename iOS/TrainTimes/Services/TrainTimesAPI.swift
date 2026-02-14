//
//  TrainTimesAPI.swift
//  TrainTimes
//
//  API client for fetching train times from Cloudflare Worker
//

import Foundation

actor TrainTimesAPI {
    static let shared = TrainTimesAPI()

    // TODO: Replace with your actual Cloudflare Worker URL
    private let baseURL = "https://f-train-times.your-subdomain.workers.dev"

    private init() {}

    /// Fetch train times for a station
    func fetchTrainTimes(
        station: Station,
        trains: [String]? = nil,
        direction: Direction = .north
    ) async throws -> TrainTimesResponse {
        // Use specified trains or all trains at station
        let selectedTrains = trains ?? station.trains
        let trainsParam = selectedTrains.joined()

        // Build URL with query parameters
        var components = URLComponents(string: baseURL)!
        components.queryItems = [
            URLQueryItem(name: "station", value: station.displayName),
            URLQueryItem(name: "t", value: trainsParam),
            URLQueryItem(name: "d", value: direction.rawValue)
        ]

        guard let url = components.url else {
            throw APIError.invalidURL
        }

        // Fetch data
        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw APIError.httpError(statusCode: httpResponse.statusCode)
        }

        // Parse response (plain text format: "A: 0 minutes, 1 minutes\\nF: 3 minutes, 16 minutes")
        guard let text = String(data: data, encoding: .utf8) else {
            throw APIError.decodingError
        }

        let trainTimes = parseTrainTimes(from: text)

        return TrainTimesResponse(
            station: station,
            direction: direction,
            trainTimes: trainTimes
        )
    }

    /// Parse plain text response into TrainTime objects
    private func parseTrainTimes(from text: String) -> [TrainTime] {
        let lines = text.split(separator: "\\n").map(String.init)

        return lines.compactMap { line in
            let parts = line.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            guard parts.count == 2 else { return nil }

            let routeId = parts[0]
            let times = parts[1].split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespaces) }

            return TrainTime(routeId: routeId, times: times)
        }
    }
}

// MARK: - API Errors
enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int)
    case decodingError
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .httpError(let statusCode):
            return "Server error: \(statusCode)"
        case .decodingError:
            return "Failed to parse response"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}
