import multer from 'multer';
import fs from 'fs';
import path from 'path';
import crypto from 'crypto';
import dotenv from 'dotenv';
import { AppError } from '../middlewares/errorHandler.js';

dotenv.config();

const BASE_UPLOAD_DIR = path.resolve(process.cwd(), process.env.UPLOAD_DIR || 'uploads');
const MAX_UPLOAD_BYTES = Number(process.env.MAX_UPLOAD_SIZE_MB || 8) * 1024 * 1024;

const ALLOWED_MIME_TYPES = new Map([
  ['image/jpeg', '.jpg'],
  ['image/jpg', '.jpg'],
  ['image/png', '.png'],
  ['image/webp', '.webp'],
  ['image/heic', '.heic'],
  ['image/heif', '.heif']
]);

function ensureDir(dirPath) {
  if (!fs.existsSync(dirPath)) {
    fs.mkdirSync(dirPath, { recursive: true });
  }
}

ensureDir(BASE_UPLOAD_DIR);

export function createImageUploader(subdir = 'general') {
  const targetDir = path.join(BASE_UPLOAD_DIR, subdir);
  ensureDir(targetDir);

  const storage = multer.diskStorage({
    destination: (_req, _file, cb) => {
      ensureDir(targetDir);
      cb(null, targetDir);
    },
    filename: (_req, file, cb) => {
      const extFromMime = ALLOWED_MIME_TYPES.get(file.mimetype);
      const originalExt = path.extname(file.originalname || '').toLowerCase();
      const safeExt = extFromMime || (['.jpg', '.jpeg', '.png', '.webp'].includes(originalExt) ? originalExt : '.jpg');
      const uniqueName = `${Date.now()}-${crypto.randomUUID()}${safeExt}`;
      cb(null, uniqueName);
    }
  });

  const fileFilter = (_req, file, cb) => {
    if (!ALLOWED_MIME_TYPES.has(file.mimetype)) {
      return cb(
        new AppError(
          400,
          'Format file tidak didukung. Gunakan gambar JPEG, PNG, WEBP, atau HEIC.',
          'INVALID_FILE_TYPE'
        )
      );
    }
    cb(null, true);
  };

  return multer({
    storage,
    fileFilter,
    limits: {
      fileSize: MAX_UPLOAD_BYTES,
      files: 1
    }
  });
}

export function toPublicUploadUrl(file, subdir = 'general') {
  if (!file) return null;
  return `/uploads/${subdir}/${file.filename}`;
}

export function readUploadedFileBuffer(file) {
  if (!file || !file.path) {
    throw new AppError(400, 'File gambar wajib diunggah.', 'FILE_REQUIRED');
  }
  return fs.readFileSync(file.path);
}

export function removeUploadedFileSafe(file) {
  if (!file || !file.path) return;
  try {
    if (fs.existsSync(file.path)) {
      fs.unlinkSync(file.path);
    }
  } catch (err) {
    console.warn('Gagal menghapus file sementara:', file.path, err.message);
  }
}

export const uploadPlantPhoto = createImageUploader('plants');
export const uploadCarePhoto = createImageUploader('care');
export const uploadAiPhoto = createImageUploader('ai');
export const uploadListingPhoto = createImageUploader('listings');
export const UPLOAD_ROOT_DIR = BASE_UPLOAD_DIR;
