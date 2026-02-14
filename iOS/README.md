# Train Times iOS App

A SwiftUI iOS app for NYC subway train times with Siri integration.

## Features

- 🗺️ **Location-based**: Automatically finds your nearest subway station
- 🎤 **Siri Integration**: Say "Hey Siri, Trains" to get instant times
- 📱 **SwiftUI Interface**: Modern, native iOS design
- 🚇 **391 Stations**: Complete NYC subway coverage
- 🔄 **Real-time Data**: Live departure times from MTA GTFS feeds
- 🧭 **Smart Routing**: Handles multi-platform stations automatically

## Requirements

- iOS 16.0+
- Xcode 14.0+
- Swift 5.7+
- Location services enabled

## Setup Instructions

### 1. Create Xcode Project

1. Open Xcode
2. Create new iOS App project
3. Name: `TrainTimes`
4. Bundle Identifier: `com.yourname.TrainTimes` (or your choice)
5. Interface: SwiftUI
6. Language: Swift
7. Minimum Deployment: iOS 16.0

### 2. Add Files to Project

Copy all files from this `iOS/TrainTimes/` directory into your Xcode project:

```
TrainTimes/
├── Models/
│   ├── Station.swift
│   └── TrainTime.swift
├── Services/
│   ├── StationManager.swift
│   ├── LocationManager.swift
│   └── TrainTimesAPI.swift
├── Views/
│   ├── BuilderView.swift
│   └── TrainTimesResultView.swift
├── Intents/
│   ├── GetTrainTimesIntent.swift
│   └── TrainTimesShortcuts.swift
├── TrainTimesApp.swift
├── ContentView.swift
└── Info.plist
```

### 3. Configure API Endpoint

Edit `Services/TrainTimesAPI.swift` and update the base URL:

```swift
private let baseURL = "https://your-worker-name.your-subdomain.workers.dev"
```

Replace with your actual Cloudflare Worker URL.

### 4. Configure Capabilities

In Xcode:
1. Select your project in the navigator
2. Select the target
3. Go to "Signing & Capabilities" tab
4. Ensure the following are configured:
   - **Location** (already configured via Info.plist)
   - **Siri** (Xcode will auto-configure with App Intents)

### 5. Build and Run

1. Select a simulator or connected device
2. Press ⌘+R to build and run
3. Grant location permission when prompted

## Using Siri

### First Time Setup

1. Open the app at least once
2. Grant location permission
3. Siri will automatically discover the "Trains" shortcut

### Voice Commands

Try these phrases:
- "Hey Siri, Trains"
- "Hey Siri, train times"
- "Hey Siri, when's the next train"
- "Hey Siri, get train times"
- "Hey Siri, show me train times"

Siri will:
1. Get your current location
2. Find the nearest subway station
3. Fetch real-time departure times
4. Speak the results and show a visual card

## App Structure

### Models
- **Station**: Represents a subway station with coordinates, trains, and platform mappings
- **TrainTime**: Departure time information for display

### Services
- **StationManager**: Manages all 391 stations, provides search and nearest-station queries
- **LocationManager**: Handles CoreLocation services and permissions
- **TrainTimesAPI**: API client for Cloudflare Worker

### Views
- **ContentView**: Main tab view container
- **BuilderView**: Station/train selector (replicates web builder)
- **NearbyStationsView**: Shows closest stations based on location
- **StationDetailView**: Individual station with train time fetching
- **TrainTimesResultView**: Displays departure times
- **SettingsView**: App settings and permissions

### Intents
- **GetTrainTimesIntent**: App Intent for Siri integration
- **TrainTimesShortcuts**: Registers Siri phrases

## How It Works

### Location-based Station Finding

1. User says "Hey Siri, Trains"
2. App requests current location from CoreLocation
3. Calculates distance to all 391 stations using haversine formula
4. Returns nearest station

### Multi-Platform Station Routing

Stations like Jay St-MetroTech have multiple platforms (R29 for R train, A41 for ACF trains). The app:
1. Uses `platformMap` to route each train to correct platform
2. Fetches from multiple platforms in parallel
3. Merges results for display

### API Integration

```swift
// Example API call
let response = try await TrainTimesAPI.shared.fetchTrainTimes(
    station: station,
    trains: ["A", "C", "F"],
    direction: .north
)
// Returns: "A: 0 minutes, 1 minutes\nC: 7 minutes, 26 minutes\nF: 3 minutes, 16 minutes"
```

## Troubleshooting

### Siri Not Working

1. Make sure you've opened the app at least once
2. Check Settings → Siri & Search → TrainTimes is enabled
3. Try saying the exact phrase "Hey Siri, Trains"
4. Rebuild the app (shortcuts cache may need refresh)

### Location Not Working

1. Settings → Privacy → Location Services → TrainTimes → "While Using App"
2. Make sure location services are enabled globally
3. Try the "Nearby" tab to test location access

### No Train Data

1. Check your internet connection
2. Verify the API URL in `TrainTimesAPI.swift` is correct
3. Check Cloudflare Worker is deployed and running
4. Try the web version at your worker URL to confirm API works

## Testing

### Simulator Testing

Location services work in simulator:
1. Debug → Location → Custom Location
2. Enter NYC coordinates (e.g., 40.680303, -73.995048 for Carroll St)
3. Test "Find Nearest Station" feature

### Siri Testing

Siri works in simulator:
1. Type to Siri: Enabled in Settings by default on simulator
2. Type your command in the Siri interface
3. Or use "Hardware → Siri" menu in simulator

### Device Testing

For full Siri voice testing, use a real device:
1. Connect iPhone/iPad
2. Select device in Xcode
3. Build and run
4. Test "Hey Siri, Trains" with actual voice

## Deployment

### TestFlight

1. Archive the app (Product → Archive)
2. Upload to App Store Connect
3. Add to TestFlight
4. Share with testers

### App Store

Complete iOS app ready for App Store submission:
- All required privacy descriptions in Info.plist
- Proper capabilities configured
- App Icon needed (design your own or use SF Symbol "tram.fill")

## Future Enhancements

- [ ] Widgets for favorite stations
- [ ] Live Activities for active trips
- [ ] Apple Watch companion app
- [ ] Push notifications for delays
- [ ] Offline station data caching
- [ ] Custom station favorites
- [ ] iPad-optimized layout
- [ ] Dark mode train line colors
- [ ] Accessibility improvements

## License

Same as parent project - MIT License

## Credits

Built with SwiftUI, App Intents, and CoreLocation
NYC subway data from MTA GTFS
API powered by Cloudflare Workers
