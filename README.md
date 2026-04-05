# NYC Subway Train Times

Real-time departure times for NYC subway trains from any station, available as both a web API and native iOS app.

## Screenshots

| URL Builder | Siri Shortcut |
|:-----------:|:-------------:|
| ![Train Times Builder](screenshots/Train%20Times%20Builder.png) | ![Train Times Shortcut](screenshots/Train%20Times%20Shortcut.png) |

## Features

### Web API (Cloudflare Workers)
- Shows the next 3 trains departing from a station
- Displays minutes until departure
- Supports all NYC subway lines
- Returns plain text output (perfect for voice assistants)
- Auto-refreshes every 30 seconds (via cache-control)
- Interactive /builder UI for generating custom URLs
- 391 NYC subway stations with smart multi-platform routing

### iOS App (SwiftUI)
- 🎤 **"Hey Siri, Trains"** - Voice-activated train times
- 🗺️ **Location-based** - Automatically finds nearest station
- 📱 **Native iOS** - Built with SwiftUI and App Intents
- 🚇 **391 Stations** - Complete NYC subway coverage
- 🧭 **Smart Routing** - Handles multi-platform stations
- 🔄 **Real-time** - Live MTA GTFS data

[See iOS app documentation →](iOS/README.md)

## Query Parameters

The worker accepts these optional query parameters:

- `s` - Station ID (default: `F20` for Carroll St)
- `t` - Train route(s) (default: `F`)
  - Single train: `t=F`
  - Multiple trains: `t=ACE` or `t=AF`
- `d` - Direction (default: `N` for northbound/Manhattan)
  - `N` for northbound (Manhattan-bound)
  - `S` for southbound

### Examples

Default (F train at Carroll St to Manhattan):
```
https://your-worker.workers.dev/
```

A/C/E trains at a different station:
```
https://your-worker.workers.dev/?s=A42&t=ACE&d=N
```

## Local Testing

Test the MTA API integration locally with Node.js:

```bash
npm install
npm start
```

Or test with custom parameters:
```bash
node index.js F20 F N           # Default: F train at Carroll St
node index.js A42 ACE N         # ACE trains at another station
node index.js D21 BD S          # B/D trains southbound
```

## URL Builder

Visit `/builder` on your deployed worker to access an interactive form that helps you build custom URLs:

```
https://your-worker.workers.dev/builder
```

Features:
- Station autocomplete with all NYC subway stations
- Train selection checkboxes (automatically populated based on station)
- Direction selection with station-specific labels
- Copy and test generated URLs

## Deploy to Cloudflare Workers

### Prerequisites

1. Install Wrangler CLI:
   ```bash
   npm install -g wrangler
   ```

2. Login to Cloudflare:
   ```bash
   wrangler login
   ```

### Deployment Steps

1. Build the worker (if you've made changes to station data):
   ```bash
   npm run build
   ```

2. Deploy the worker:
   ```bash
   wrangler deploy
   ```

3. Your worker will be available at: `https://f-train-times.<your-subdomain>.workers.dev`

### Local Development (Cloudflare Worker)

Test the worker locally before deploying:

```bash
wrangler dev
```

This will start a local server at `http://localhost:8787`

## Files

- `index.js` - Local Node.js script for testing
- `worker.js` - Cloudflare Worker with /builder route and train times API
- `worker-with-builder.js` - Template file for building worker.js
- `build-worker.js` - Build script that embeds station data
- `stations-data.js` - Parsed station data from MTA
- `stations.csv` - Raw MTA station data
- `parse-stations.js` - Script to parse CSV into JSON
- `wrangler.toml` - Cloudflare Workers configuration
- `package.json` - Node.js dependencies

## Technical Details

### Backend (Cloudflare Workers)
- Uses MTA's GTFS-realtime API for all subway lines
- Parses protobuf data using gtfs-realtime-bindings
- Contains 391 NYC subway stations with coordinates
- Smart multi-platform routing (e.g., Jay St has separate R and ACF platforms)
- Updates in real-time based on MTA feed
- Builder UI uses native HTML5 datalist for autocomplete (no frameworks)

### iOS App
- Built with SwiftUI (iOS 16+)
- App Intents framework for Siri integration
- CoreLocation for finding nearest stations
- Async/await for API calls and location services
- All 391 stations embedded with lat/lon coordinates
- Haversine distance calculation for nearest station

## Notes

- The MTA API is free and requires no API key
- Data updates every 30 seconds from MTA
- Times are approximate and subject to MTA service changes
