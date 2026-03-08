import express from 'express';
import { authMiddleware } from '../middleware/authMiddleware.js';
import { User } from '../models/User.js';

const router = express.Router();

router.post('/sync', authMiddleware, async (req, res) => {
  try {
    const decoded = req.user;
    const firebaseUid = decoded.uid;
    const phone = decoded.phone_number || decoded.phoneNumber;
    const name = decoded.name || '';

    if (!phone) {
      return res.status(400).json({ message: 'Phone number missing in token' });
    }

    let user = await User.findOne({ firebaseUid });
    if (!user) {
      user = await User.create({ firebaseUid, phone, name });
    }

    return res.json(user);
  } catch (err) {
    console.error('Sync error', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

router.post('/role', authMiddleware, async (req, res) => {
  try {
    const { role } = req.body;
    if (!['passenger', 'driver'].includes(role)) {
      return res.status(400).json({ message: 'Invalid role' });
    }

    const firebaseUid = req.user.uid;
    const user = await User.findOneAndUpdate(
      { firebaseUid },
      { role },
      { new: true }
    );

    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }

    return res.json(user);
  } catch (err) {
    console.error('Role update error', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

router.get('/me', authMiddleware, async (req, res) => {
  try {
    const firebaseUid = req.user.uid;
    const user = await User.findOne({ firebaseUid });
    if (!user) {
      return res.status(404).json({ message: 'User not found' });
    }
    return res.json(user);
  } catch (err) {
    console.error('Get profile error', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

router.put('/profile', authMiddleware, async (req, res) => {
  try {
    const firebaseUid = req.user.uid;
    const { name, email, age, gender, address, city, phone } = req.body;
    const update = { name, email, gender, address, city };
    if (age !== undefined) update.age = age;
    if (phone) update.phone = phone;

    const user = await User.findOneAndUpdate(
      { firebaseUid },
      { $set: update },
      { new: true, upsert: true, setDefaultsOnInsert: true }
    );

    return res.json(user);
  } catch (err) {
    console.error('Profile update error', err);
    return res.status(500).json({ message: 'Server error' });
  }
});

export default router;
