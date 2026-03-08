import mongoose from 'mongoose';

const userSchema = new mongoose.Schema(
  {
    firebaseUid: { type: String, unique: true, required: true },
    phone: { type: String, required: true },
    role: { type: String, enum: ['passenger', 'driver'], default: 'passenger' },
    name: { type: String },
    email: { type: String },
    age: { type: Number },
    gender: { type: String },
    address: { type: String },
    city: { type: String },
  },
  { timestamps: { createdAt: 'createdAt', updatedAt: 'updatedAt' } }
);

export const User = mongoose.model('User', userSchema);

