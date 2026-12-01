import { NextResponse } from 'next/server';
import fs from 'fs';
import os from 'os';
import path from 'path';
import crypto from 'crypto';
import { analyzeEvidenceDocument } from '@/services/visionForensics';

export const dynamic = 'force-dynamic';
export const maxDuration = 30;

const ALLOWED_EXTENSIONS = ['.png', '.jpg', '.jpeg', '.webp', '.pdf', '.mp3', '.wav', '.m4a', '.ogg'];
const MAX_FILE_SIZE = 15 * 1024 * 1024; // 15 MB

export async function POST(request) {
  try {
    const formData = await request.formData();
    const file = formData.get('file');
    const clientOcrText = formData.get('ocrText');

    if (!file) {
      return NextResponse.json({ error: 'No file uploaded' }, { status: 400 });
    }

    if (file.size > MAX_FILE_SIZE) {
      return NextResponse.json({ error: 'File size exceeds maximum permitted limit (15MB).' }, { status: 400 });
    }

    const rawFilename = file.name || 'evidence_file';
    const ext = path.extname(rawFilename).toLowerCase();

    if (!ALLOWED_EXTENSIONS.includes(ext)) {
      return NextResponse.json({
        error: `Unsupported file format (${ext}). Allowed: PNG, JPG, WEBP, PDF, MP3, WAV, M4A.`,
      }, { status: 400 });
    }

    // Sanitize filename and prevent directory traversal
    const safeBase = path.basename(rawFilename, ext).replace(/[^a-zA-Z0-9_-]/g, '_');
    const uniqueId = crypto.randomBytes(6).toString('hex');
    const safeFilename = `${safeBase}_${uniqueId}${ext}`;

    const arrayBuffer = await file.arrayBuffer();
    const buffer = Buffer.from(arrayBuffer);

    // Use /tmp on serverless runtimes (Vercel root filesystem is read-only) and keep disk persistence non-fatal
    const isServerless = Boolean(process.env.VERCEL || process.env.AWS_LAMBDA_FUNCTION_NAME);
    const uploadsDir = isServerless
      ? path.join(os.tmpdir(), 'cybershield_uploads')
      : path.join(process.cwd(), 'uploads');

    try {
      if (!fs.existsSync(uploadsDir)) {
        fs.mkdirSync(uploadsDir, { recursive: true });
      }
      const filePath = path.join(uploadsDir, safeFilename);
      fs.writeFileSync(filePath, buffer);
    } catch (fsErr) {
      console.warn('Non-fatal evidence disk persistence skipped:', fsErr.message);
    }

    // Perform Multimodal Vision OCR / Tesseract OCR, Document Classification & Tamper Analysis
    const forensic = await analyzeEvidenceDocument({
      buffer,
      rawFilename,
      mimetype: file.type || `image/${ext.replace('.', '')}`,
      clientOcrText: typeof clientOcrText === 'string' ? clientOcrText : '',
    });

    return NextResponse.json({
      success: true,
      file: {
        filename: safeFilename,
        originalName: rawFilename,
        fileType: file.type || ext.replace('.', '').toUpperCase(),
        fileSize: file.size,
        url: `/uploads/${safeFilename}`,
        uploadedAt: new Date().toISOString(),
        forensic,
      },
    });
  } catch (err) {
    console.error('Evidence upload error:', err);
    return NextResponse.json({
      error: `Evidence upload processing failed: ${err.message || 'Unknown error'}`,
    }, { status: 500 });
  }
}
