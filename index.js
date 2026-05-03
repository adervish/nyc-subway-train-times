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

function getFeedUrl(trains) {
  const firstTrain = trains[0];
  const feedName = FEED_MAP[firstTrain] || 'bdfm';
  return feedName
    ? `https://api-endpoint.mta.info/Dataservice/mtagtfsfeeds/nyct%2Fgtfs-${feedName}`
    : `https://api-endpoint.mta.info/Dataservice/mtagtfsfeeds/nyct%2Fgtfs`;
}

async function getTrainTimes(stationId, trains, direction) {
  try {
    const feedUrl = getFeedUrl(trains);
    const response = await fetch(feedUrl);

    if (!response.ok) {
      throw new Error(`HTTP error! status: ${response.status}`);
    }

    const buffer = await response.arrayBuffer();
    const feed = GtfsRealtimeBindings.transit_realtime.FeedMessage.decode(
      new Uint8Array(buffer)
    );

    const now = Date.now() / 1000;
    const departures = [];
    const fullStationId = stationId + direction;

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
                  departureTime: new Date(departureTimestamp * 1000).toLocaleTimeString()
                });
              }
            }
          }
        }
      }
    }

    departures.sort((a, b) => a.minutesUntil - b.minutesUntil);
    return departures.slice(0, 3);

  } catch (error) {
    console.error('Error fetching train times:', error);
    throw error;
  }
}

// Parse command line arguments
async function main() {
  const args = process.argv.slice(2);
  const stationId = args[0] || 'F20';
  const trainsParam = args[1] || 'F';
  const direction = args[2] || 'N';

  const trains = trainsParam.split('');

  console.log(`Fetching ${trainsParam} train times from station ${stationId} (direction: ${direction})...\n`);

  try {
    const trainTimes = await getTrainTimes(stationId, trains, direction);

    if (trainTimes.length === 0) {
      console.log('No upcoming trains found.');
      return;
    }

    console.log('Next trains:\n');
    trainTimes.forEach((train, index) => {
      console.log(`${index + 1}. ${train.routeId} train - ${train.minutesUntil} minutes (${train.departureTime})`);
    });

    // Also output the simple format like the worker
    console.log('\nSimple format:');
    const text = trainTimes.map(train => `${train.minutesUntil} minutes`).join(', ');
    console.log(text);

  } catch (error) {
    console.error('Failed to get train times:', error.message);
    process.exit(1);
  }
}

main();
