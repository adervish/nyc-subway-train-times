import fs from 'fs';

// Read the CSV file
const csvContent = fs.readFileSync('./stations.csv', 'utf-8');
const lines = csvContent.split('\n');

// Skip header
const stations = {};

// Simple CSV parser that handles quoted fields
function parseCSVLine(line) {
  const result = [];
  let current = '';
  let inQuotes = false;

  for (let i = 0; i < line.length; i++) {
    const char = line[i];

    if (char === '"') {
      inQuotes = !inQuotes;
    } else if (char === ',' && !inQuotes) {
      result.push(current);
      current = '';
    } else {
      current += char;
    }
  }
  result.push(current); // Push the last field

  return result;
}

for (let i = 1; i < lines.length; i++) {
  const line = lines[i];
  if (!line.trim()) continue;

  const fields = parseCSVLine(line);
  if (fields.length < 13) continue;

  const stopId = fields[2];
  const stopName = fields[5];
  const borough = fields[6];
  const routes = fields[7].split(' ').filter(r => r);
  const latitude = parseFloat(fields[9]) || 0;
  const longitude = parseFloat(fields[10]) || 0;
  const northLabel = fields[11] || '';
  const southLabel = fields[12] || '';

  if (!stopId || !stopName) continue;

  // Remove N/S suffix to get base ID
  const baseStopId = stopId.replace(/[NS]$/, '');

  // Group by station name + borough
  const key = `${stopName}|${borough}`;

  if (!stations[key]) {
    stations[key] = {
      name: stopName,
      borough,
      trains: new Set(),
      platformMap: {},
      latitude: 0,
      longitude: 0,
      northLabel,
      southLabel
    };
  }

  // Update coordinates (use average if multiple platforms)
  if (latitude && longitude) {
    if (stations[key].latitude === 0) {
      stations[key].latitude = latitude;
      stations[key].longitude = longitude;
    } else {
      // Average the coordinates for multi-platform stations
      const count = Object.keys(stations[key].platformMap).length + 1;
      stations[key].latitude = ((stations[key].latitude * (count - 1)) + latitude) / count;
      stations[key].longitude = ((stations[key].longitude * (count - 1)) + longitude) / count;
    }
  }

  // Map each train to its platform
  routes.forEach(route => {
    stations[key].trains.add(route);
    stations[key].platformMap[route] = baseStopId;
  });

  // Update direction labels if they're more specific
  if (northLabel && !stations[key].northLabel) {
    stations[key].northLabel = northLabel;
  }
  if (southLabel && !stations[key].southLabel) {
    stations[key].southLabel = southLabel;
  }
}

// Convert to array and sort
const stationsArray = Object.values(stations).map(data => {
  return {
    displayName: `${data.name} (${data.borough})`,
    name: data.name,
    borough: data.borough,
    trains: Array.from(data.trains).sort(),
    platformMap: data.platformMap,
    latitude: data.latitude,
    longitude: data.longitude,
    northLabel: data.northLabel,
    southLabel: data.southLabel
  };
}).sort((a, b) => a.name.localeCompare(b.name));

// Write as JavaScript module
const output = `// Auto-generated from MTA Stations.csv
export const STATIONS = ${JSON.stringify(stationsArray, null, 2)};
`;

fs.writeFileSync('./stations-data.js', output);
console.log(`Generated stations-data.js with ${stationsArray.length} stations`);
