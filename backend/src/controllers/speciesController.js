import pool from '../config/db.js';
import { generateStructuredJson, Type } from '../config/gemini.js';
import { AppError, asyncHandler } from '../middlewares/errorHandler.js';

const SPECIES_SCHEMA = {
  type: Type.OBJECT,
  properties: {
    nama_umum: {
      type: Type.STRING,
      description: 'Nama umum tanaman hias dalam Bahasa Indonesia'
    },
    nama_latin: {
      type: Type.STRING,
      description: 'Nama ilmiah/botani latin tanaman'
    },
    tingkat_kesulitan: {
      type: Type.STRING,
      enum: ['mudah', 'sedang', 'sulit']
    },
    kebutuhan_cahaya: {
      type: Type.STRING,
      enum: ['teduh', 'cahaya_tidak_langsung', 'matahari_penuh']
    },
    interval_siram_hari: {
      type: Type.INTEGER,
      description: 'Frekuensi penyiraman ideal dalam satuan hari (1-30)'
    },
    interval_pupuk_hari: {
      type: Type.INTEGER,
      description: 'Frekuensi pemupukan ideal dalam satuan hari (7-90)'
    },
    is_pet_safe: {
      type: Type.BOOLEAN,
      description: 'True jika aman untuk kucing dan anjing, false jika beracun'
    },
    panduan_perawatan: {
      type: Type.STRING,
      description: 'Panduan perawatan praktis untuk iklim tropis Indonesia (media, air, cahaya, kelembapan)'
    }
  },
  required: [
    'nama_umum',
    'nama_latin',
    'tingkat_kesulitan',
    'kebutuhan_cahaya',
    'interval_siram_hari',
    'interval_pupuk_hari',
    'is_pet_safe',
    'panduan_perawatan'
  ]
};

/**
 * GET /api/species
 * Searches and filters the plant species catalog.
 */
export const listSpecies = asyncHandler(async (req, res) => {
  const {
    q,
    search,
    kebutuhan_cahaya,
    is_pet_safe,
    tingkat_kesulitan,
    limit = 30,
    offset = 0
  } = req.query;

  const conditions = [];
  const params = [];

  const keyword = (q || search || '').trim();
  if (keyword) {
    conditions.push('(nama_umum LIKE ? OR nama_latin LIKE ?)');
    params.push(`%${keyword}%`, `%${keyword}%`);
  }

  if (kebutuhan_cahaya) {
    conditions.push('kebutuhan_cahaya = ?');
    params.push(kebutuhan_cahaya);
  }

  if (tingkat_kesulitan) {
    conditions.push('tingkat_kesulitan = ?');
    params.push(tingkat_kesulitan);
  }

  if (is_pet_safe !== undefined && is_pet_safe !== '') {
    const boolVal = is_pet_safe === 'true' || is_pet_safe === '1';
    conditions.push('is_pet_safe = ?');
    params.push(boolVal ? 1 : 0);
  }

  const whereClause = conditions.length > 0 ? `WHERE ${conditions.join(' AND ')}` : '';
  const safeLimit = Math.min(Math.max(Number(limit) || 30, 1), 100);
  const safeOffset = Math.max(Number(offset) || 0, 0);

  const [rows] = await pool.query(
    `SELECT id, nama_umum, nama_latin, tingkat_kesulitan, kebutuhan_cahaya,
            interval_siram_hari, interval_pupuk_hari, is_pet_safe, panduan_perawatan,
            created_by_user_id, created_at
     FROM plant_species
     ${whereClause}
     ORDER BY nama_umum ASC
     LIMIT ? OFFSET ?`,
    [...params, safeLimit, safeOffset]
  );

  res.status(200).json({
    success: true,
    count: rows.length,
    data: rows
  });
});

/**
 * POST /api/species/generate-profile
 * Generates a structured plant care profile via Gemini 2.5 Flash and saves it into plant_species.
 */
export const generateSpeciesProfile = asyncHandler(async (req, res) => {
  const { nama_tanaman } = req.body;
  if (!nama_tanaman || typeof nama_tanaman !== 'string' || nama_tanaman.trim().length < 2) {
    throw new AppError(400, 'nama_tanaman wajib diisi minimal 2 karakter.', 'PLANT_NAME_REQUIRED');
  }

  const cleanName = nama_tanaman.trim();

  const generated = await generateStructuredJson({
    prompt: `Buat profil perawatan tanaman hias lengkap untuk iklim tropis Indonesia berdasarkan nama tanaman: "${cleanName}".`,
    schema: SPECIES_SCHEMA,
    systemInstruction:
      'Anda adalah ahli botani dan hortikultura tanaman hias Indonesia. Berikan data akurat, realistis, dan aman.'
  });

  const intervalSiram = Math.max(1, Math.min(60, Number(generated.interval_siram_hari) || 5));
  const intervalPupuk = Math.max(7, Math.min(180, Number(generated.interval_pupuk_hari) || 30));

  const [insertResult] = await pool.query(
    `INSERT INTO plant_species (
       nama_umum, nama_latin, tingkat_kesulitan, kebutuhan_cahaya,
       interval_siram_hari, interval_pupuk_hari, is_pet_safe,
       panduan_perawatan, created_by_user_id
     ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
    [
      generated.nama_umum,
      generated.nama_latin,
      generated.tingkat_kesulitan,
      generated.kebutuhan_cahaya,
      intervalSiram,
      intervalPupuk,
      Boolean(generated.is_pet_safe),
      generated.panduan_perawatan,
      req.user.id
    ]
  );

  const [rows] = await pool.query('SELECT * FROM plant_species WHERE id = ? LIMIT 1', [
    insertResult.insertId
  ]);

  res.status(201).json({
    success: true,
    message: 'Profil spesies tanaman berhasil dibuat oleh AI dan disimpan ke katalog.',
    data: rows[0]
  });
});
