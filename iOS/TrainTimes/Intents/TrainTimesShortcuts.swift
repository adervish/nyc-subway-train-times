//
//  TrainTimesShortcuts.swift
//  TrainTimes
//
//  Register App Shortcuts for Siri phrases
//

import AppIntents

struct TrainTimesShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: GetTrainTimesIntent(),
            phrases: [
                "Trains",
                "Train times",
                "When's the next train",
                "Get train times",
                "Show me train times"
            ],
            shortTitle: "Get Train Times",
            systemImageName: "tram.fill"
        )
    }
}
