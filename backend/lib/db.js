import mongoose from 'mongoose';

let cached = global.mongoose;

if (!cached) {
  cached = global.mongoose = { conn: null, promise: null, lastFailedAt: 0, lastError: null };
}

export async function connectDB() {
  const uri = process.env.MONGODB_URI || 'mongodb://localhost:27017/cybershield';

  // If in production without a valid remote mongodb:// string (e.g. Atlas), skip attempting localhost
  if (!process.env.MONGODB_URI || process.env.MONGODB_URI.includes('localhost') || process.env.MONGODB_URI.includes('127.0.0.1')) {
    if (process.env.NODE_ENV === 'production') {
      cached.lastError = !process.env.MONGODB_URI ? 'MONGODB_URI not set in environment' : 'Localhost URI skipped in production';
      return null;
    }
  }

  if (cached.conn && mongoose.connection.readyState === 1) {
    return cached.conn;
  }

  // Cooldown 30s after a failed local/remote connection attempt so API turns stay fast
  if (cached.lastFailedAt && Date.now() - cached.lastFailedAt < 30000) {
    return null;
  }

  if (!cached.promise) {
    const opts = {
      bufferCommands: false,
      serverSelectionTimeoutMS: 4000,
    };

    cached.promise = mongoose.connect(uri, opts).then((mongooseInstance) => {
      cached.lastFailedAt = 0;
      cached.lastError = null;
      return mongooseInstance;
    }).catch((err) => {
      // In development or when MongoDB isn't running locally, log warning and allow fallback
      console.warn('MongoDB connection warning:', err.message);
      cached.promise = null;
      cached.lastFailedAt = Date.now();
      cached.lastError = err.message;
      return null;
    });
  }

  try {
    cached.conn = await cached.promise;
  } catch (e) {
    cached.promise = null;
    cached.lastError = e.message;
    return null;
  }

  return cached.conn;
}

export function getDBStatus() {
  return {
    connected: mongoose.connection.readyState === 1,
    readyState: mongoose.connection.readyState,
    hasMongoUri: Boolean(process.env.MONGODB_URI),
    error: cached.lastError || null,
  };
}

export default connectDB;
