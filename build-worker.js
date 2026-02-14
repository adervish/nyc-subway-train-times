import fs from 'fs';
import { STATIONS } from './stations-data.js';

// Read the worker template
const workerTemplate = fs.readFileSync('./worker-with-builder.js', 'utf-8');

// Replace the placeholder with actual station data
const stationsJSON = JSON.stringify(STATIONS);
const workerCode = workerTemplate.replace('`STATIONS_DATA_PLACEHOLDER`', stationsJSON);

// Write the final worker.js
fs.writeFileSync('./worker.js', workerCode);

console.log('✓ Built worker.js with embedded station data');
console.log(`✓ ${STATIONS.length} stations included`);
