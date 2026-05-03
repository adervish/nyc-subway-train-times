import GtfsRealtimeBindings from 'gtfs-realtime-bindings';

// Map train routes to their MTA feeds
const FEED_MAP = {
  'A': 'ace', 'C': 'ace', 'E': 'ace', 'H': 'ace',
  'B': 'bdfm', 'D': 'bdfm', 'F': 'bdfm', 'M': 'bdfm',
  'G': 'g',
  'J': 'jz', 'Z': 'jz',
  'L': 'l',
  'N': 'nqrw', 'Q': 'nqrw', 'R': 'nqrw', 'W': 'nqrw',
  '1': '', '2': '', '3': '',
  '4': '', '5': '', '6': '', '7': '',
  'S': 'si'
};

// Station data - will be embedded from stations-data.js
const STATIONS_DATA = `STATIONS_DATA_PLACEHOLDER`;

function getRequiredFeeds(trains) {
  // Get unique feeds needed for the requested trains
  const feeds = new Set();
  trains.forEach(train => {
    const feedName = FEED_MAP[train] ?? 'bdfm';
    feeds.add(feedName);
  });
  return Array.from(feeds);
}

async function fetchFeed(feedName) {
  const feedUrl = feedName
    ? `https://api-endpoint.mta.info/Dataservice/mtagtfsfeeds/nyct%2Fgtfs-${feedName}`
    : `https://api-endpoint.mta.info/Dataservice/mtagtfsfeeds/nyct%2Fgtfs`;
  const response = await fetch(feedUrl);

  if (!response.ok) {
    throw new Error(`HTTP error! status: ${response.status}`);
  }

  const buffer = await response.arrayBuffer();
  return GtfsRealtimeBindings.transit_realtime.FeedMessage.decode(
    new Uint8Array(buffer)
  );
}

async function getTrainTimes(stationId, trains, direction) {
  try {
    // Determine which feeds we need to fetch
    const feedNames = getRequiredFeeds(trains);

    // Fetch all required feeds in parallel
    const feeds = await Promise.all(feedNames.map(feedName => fetchFeed(feedName)));

    const now = Date.now() / 1000;
    const departures = [];
    const fullStationId = stationId + direction;

    // Process all feeds
    for (const feed of feeds) {
      for (const entity of feed.entity) {
        const routeId = entity.tripUpdate?.trip.routeId;

        if (entity.tripUpdate && trains.includes(routeId)) {
          const stopTimeUpdates = entity.tripUpdate.stopTimeUpdate || [];

          for (const stopTime of stopTimeUpdates) {
            if (stopTime.stopId === fullStationId) {
              const departureTime = stopTime.departure?.time || stopTime.arrival?.time;

              if (departureTime) {
                const departureTimestamp = Number(departureTime);
                const minutesUntil = Math.round((departureTimestamp - now) / 60);

                if (minutesUntil >= 0) {
                  departures.push({
                    routeId,
                    minutesUntil,
                    departureTime: new Date(departureTimestamp * 1000).toLocaleTimeString('en-US', {
                      timeZone: 'America/New_York',
                      hour: 'numeric',
                      minute: '2-digit',
                    })
                  });
                }
              }
            }
          }
        }
      }
    }

    departures.sort((a, b) => a.minutesUntil - b.minutesUntil);
    return departures;

  } catch (error) {
    console.error('Error fetching train times:', error);
    throw error;
  }
}

function generateBuilderHTML() {
  const stations = STATIONS_DATA;

  return `<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Train Times Builder</title>
</head>
<body>
<h1>Train Times URL Builder</h1>

<form id="builder">
<label>Station:</label><br>
<input type="text" id="stationSearch" placeholder="Search station..." list="stations" autocomplete="off"><br><br>
<datalist id="stations">
${stations.map(s => `<option value="${s.displayName}">${s.displayName}</option>`).join('')}
</datalist>

<div id="trainSelection" style="display:none;">
<label>Trains:</label><br>
<div id="trains"></div><br>

<label>Direction:</label><br>
<input type="radio" name="direction" value="N" checked> <span id="northLabel">North</span><br>
<input type="radio" name="direction" value="S"> <span id="southLabel">South</span>
</div>
</form>

<div id="result" style="display:none;">
<h2>Your URL:</h2>
<a href="" id="urlOutput" target="_blank"></a>
<br><br>
<button onclick="copyURL()">Copy</button>
</div>

<script>
const stations = ${JSON.stringify(STATIONS_DATA)};
let selectedStation = null;

document.getElementById('stationSearch').addEventListener('input', function(e) {
  const value = e.target.value;
  const station = stations.find(s => s.displayName === value);

  if (station) {
    selectedStation = station;
    showTrainSelection(station);
  }
});

function showTrainSelection(station) {
  document.getElementById('trainSelection').style.display = 'block';
  document.getElementById('northLabel').textContent = station.northLabel || 'North';
  document.getElementById('southLabel').textContent = station.southLabel || 'South';

  const trainsDiv = document.getElementById('trains');
  trainsDiv.innerHTML = station.trains.map(train =>
    \`<input type="checkbox" name="train" value="\${train}" id="train_\${train}" checked> <label for="train_\${train}">\${train}</label> \`
  ).join('');

  // Add event listeners to checkboxes and radios for real-time updates
  document.querySelectorAll('input[name="train"]').forEach(cb => {
    cb.addEventListener('change', updateURL);
  });
  document.querySelectorAll('input[name="direction"]').forEach(radio => {
    radio.addEventListener('change', updateURL);
  });

  // Show result div and generate initial URL
  document.getElementById('result').style.display = 'block';
  updateURL();
}

function updateURL() {
  if (!selectedStation) {
    return;
  }

  const checkedTrains = Array.from(document.querySelectorAll('input[name="train"]:checked'))
    .map(cb => cb.value);

  const urlLink = document.getElementById('urlOutput');

  if (checkedTrains.length === 0) {
    urlLink.textContent = 'Please select at least one train';
    urlLink.href = '';
    return;
  }

  const direction = document.querySelector('input[name="direction"]:checked').value;
  const trains = checkedTrains.join('');

  const url = \`\${location.origin}/?station=\${encodeURIComponent(selectedStation.displayName)}&t=\${trains}&d=\${direction}\`;

  urlLink.href = url;
  urlLink.textContent = url;
}

function copyURL() {
  const urlLink = document.getElementById('urlOutput');
  const url = urlLink.href;

  navigator.clipboard.writeText(url).then(() => {
    alert('URL copied to clipboard!');
  }).catch(() => {
    // Fallback for older browsers
    const tempInput = document.createElement('input');
    tempInput.value = url;
    document.body.appendChild(tempInput);
    tempInput.select();
    document.execCommand('copy');
    document.body.removeChild(tempInput);
    alert('URL copied to clipboard!');
  });
}
</script>
</body>
</html>`;
}

export default {
  async fetch(request, env, ctx) {
    try {
      const url = new URL(request.url);

      // Check if this is the builder route (or root with no params)
      if (url.pathname === '/builder' || (url.pathname === '/' && !url.search)) {
        return new Response(generateBuilderHTML(), {
          headers: {
            'content-type': 'text/html;charset=UTF-8',
          },
        });
      }

      // Regular train times endpoint
      const stationParam = url.searchParams.get('station');
      const stationId = url.searchParams.get('s') || 'F20';
      const trainsParam = url.searchParams.get('t') || 'F';
      const direction = url.searchParams.get('d') || 'N';

      const trains = trainsParam.split('');
      let trainTimes = [];

      if (stationParam) {
        // New format: use station name and platform map
        const station = STATIONS_DATA.find(s => s.displayName === stationParam);
        if (!station) {
          throw new Error('Station not found');
        }

        // Group trains by their platform
        const platformGroups = {};
        trains.forEach(train => {
          const platform = station.platformMap[train];
          if (platform) {
            if (!platformGroups[platform]) {
              platformGroups[platform] = [];
            }
            platformGroups[platform].push(train);
          }
        });

        // Query each platform with its trains
        const platformResults = await Promise.all(
          Object.entries(platformGroups).map(([platform, platformTrains]) =>
            getTrainTimes(platform, platformTrains, direction)
          )
        );

        // Merge all results
        trainTimes = platformResults.flat();
      } else {
        // Old format: backward compatibility with single stopId
        trainTimes = await getTrainTimes(stationId, trains, direction);
      }

      // Group departures by train route
      const grouped = {};
      trainTimes.forEach(train => {
        if (!grouped[train.routeId]) {
          grouped[train.routeId] = [];
        }
        grouped[train.routeId].push(train.minutesUntil);
      });

      // Format as "TRAIN: time1, time2, ..." (limit to 3 per train)
      const lines = Object.entries(grouped).map(([routeId, times]) => {
        const limitedTimes = times.slice(0, 3);
        const timesText = limitedTimes.map(t => `${t} minutes`).join(', ');
        return `${routeId}: ${timesText}`;
      });

      const text = lines.join('\n');

      return new Response(text, {
        headers: {
          'content-type': 'text/plain;charset=UTF-8',
          'cache-control': 'public, max-age=30',
        },
      });
    } catch (error) {
      return new Response(`Error: ${error.message}`, {
        status: 500,
        headers: {
          'content-type': 'text/plain',
        },
      });
    }
  },
};
