import express from 'express';
import fetch from 'node-fetch';
import { authMiddleware } from '../middleware/authMiddleware.js';

const router = express.Router();
const GOOGLE_PLACES_API_KEY = process.env.GOOGLE_PLACES_API_KEY;

if (!GOOGLE_PLACES_API_KEY) {
  console.warn('GOOGLE_PLACES_API_KEY is not set. Places endpoints will fail until configured.');
}

router.get('/autocomplete', authMiddleware, async (req, res) => {
  try {
    const { input } = req.query;
    if (!input) {
      return res.status(400).json({ message: 'Missing input query' });
    }

    const url = new URL('https://maps.googleapis.com/maps/api/place/autocomplete/json');
    url.searchParams.set('input', input);
    url.searchParams.set('key', GOOGLE_PLACES_API_KEY);

    const response = await fetch(url.toString());
    const data = await response.json();
    if (!response.ok) {
      return res.status(502).json({ message: 'Upstream error', detail: data });
    }
    return res.json(data);
  } catch (err) {
    console.error('Places autocomplete error', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

router.get('/details', authMiddleware, async (req, res) => {
  try {
    const { place_id: placeId } = req.query;
    if (!placeId) {
      return res.status(400).json({ message: 'Missing place_id' });
    }

    const url = new URL('https://maps.googleapis.com/maps/api/place/details/json');
    url.searchParams.set('place_id', placeId);
    url.searchParams.set('key', GOOGLE_PLACES_API_KEY);

    const response = await fetch(url.toString());
    const data = await response.json();
    if (!response.ok) {
      return res.status(502).json({ message: 'Upstream error', detail: data });
    }
    return res.json(data);
  } catch (err) {
    console.error('Places details error', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

export default router;

