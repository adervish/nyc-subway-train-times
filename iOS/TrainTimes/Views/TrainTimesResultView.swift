//
//  TrainTimesResultView.swift
//  TrainTimes
//
//  Displays train departure times
//

import SwiftUI

struct TrainTimesResultView: View {
    let response: TrainTimesResponse

    var body: some View {
        Section("Next Trains") {
            if response.isEmpty {
                Text("No trains found")
                    .foregroundColor(.secondary)
            } else {
                ForEach(response.trainTimes) { trainTime in
                    HStack(alignment: .top) {
                        // Train badge
                        Circle()
                            .fill(trainColor(for: trainTime.routeId))
                            .frame(width: 32, height: 32)
                            .overlay {
                                Text(trainTime.routeId)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                            }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(trainTime.routeId + " train")
                                .font(.headline)
                            Text(trainTime.times.joined(separator: ", "))
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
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
