import { NextResponse } from 'next/server';
import { connectDB, getDBStatus } from '@/lib/db';

export const dynamic = 'force-dynamic';

export async function GET() {
  await connectDB();
  const db = getDBStatus();

  return NextResponse.json({
    status: 'online',
    system: 'CYBERSHIELD AI Intelligence Backend',
    version: '1.0.0',
    timestamp: new Date().toISOString(),
    services: {
      ai_engine: 'ready',
      ocr_service: 'ready',
      timeline_synthesizer: 'ready',
      database: db.connected ? 'mongodb_connected' : 'memory_fallback',
    },
    databaseDetail: db,
  });
}
