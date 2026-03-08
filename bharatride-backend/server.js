import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import { connectDB } from './config/db.js';
import './config/firebase.js';
import userRoutes from './routes/userRoutes.js';
import placesRoutes from './routes/placesRoutes.js';

dotenv.config();

const app = express();
app.use(cors());
app.use(express.json());

app.get('/status', (_req, res) => {
  res.json({ status: 'ok', service: 'BharatRide backend' });
});

app.use('/users', userRoutes);
app.use('/places', placesRoutes);

app.use((err, _req, res, _next) => {
  console.error('Unhandled error', err);
  res.status(500).json({ message: 'Internal server error' });
});

const PORT = process.env.PORT || 3001;
const MONGO_URI = process.env.MONGO_URI;

if (!MONGO_URI) {
  console.error('MONGO_URI not set in environment');
  process.exit(1);
}

connectDB(MONGO_URI).then(() => {
  app.listen(PORT, '0.0.0.0', () => {
    console.log(`BharatRide backend running on http://0.0.0.0:${PORT}`);
  });
});
