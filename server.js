const express = require('express');
const cors = require('cors');

const app = express();
app.use(cors());

const route = [
  { lat: 19.0760, lng: 72.8777 },
  { lat: 19.0820, lng: 72.8850 },
  { lat: 19.0900, lng: 72.8950 },
  { lat: 19.1000, lng: 72.9050 },
];

let buses = [
  { busId: '23A-1', seg: 0, t: 0.1, eta: 5 },
  { busId: '23A-2', seg: 1, t: 0.4, eta: 9 },
  { busId: '23A-3', seg: 2, t: 0.7, eta: 14 },
];

function lerp(a, b, t) {
  return a + (b - a) * t;
}

function advanceBus(bus) {
  const nextSeg = (bus.seg + 1) % route.length;
  bus.t += 0.08; // speed increment
  if (bus.t >= 1) {
    bus.t -= 1;
    bus.seg = nextSeg;
  }
  const start = route[bus.seg];
  const end = route[(bus.seg + 1) % route.length];
  const lat = lerp(start.lat, end.lat, bus.t);
  const lng = lerp(start.lng, end.lng, bus.t);
  bus.lat = lat;
  bus.lng = lng;
  bus.eta = Math.max(1, Math.round(Math.random() * 10) + 1);
  return bus;
}

app.get('/buses', (_req, res) => {
  buses = buses.map(advanceBus);
  res.json(
    buses.map((b) => ({
      busId: b.busId,
      lat: b.lat,
      lng: b.lng,
      eta: b.eta,
    }))
  );
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, '0.0.0.0', () => {
  console.log(`Mock bus server running on http://0.0.0.0:${PORT}`);
});
