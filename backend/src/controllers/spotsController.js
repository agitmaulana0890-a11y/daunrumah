import pool from '../config/db.js';
import { AppError, asyncHandler } from '../middlewares/errorHandler.js';

const VALID_LIGHT_LEVELS = ['teduh', 'cahaya_tidak_langsung', 'matahari_penuh'];

/**
 * GET /api/spots
 * Lists all house spots belonging to the authenticated user.
 */
export const listSpots = asyncHandler(async (req, res) => {
  const [rows] = await pool.query(
    `SELECT hs.id, hs.user_id, hs.nama_lokasi, hs.tingkat_cahaya, hs.is_semi_outdoor, hs.created_at,
            COUNT(up.id) AS total_tanaman
     FROM house_spots hs
     LEFT JOIN user_plants up ON up.spot_id = hs.id
     WHERE hs.user_id = ?
     GROUP BY hs.id
     ORDER BY hs.created_at DESC`,
    [req.user.id]
  );

  res.status(200).json({
    success: true,
    count: rows.length,
    data: rows
  });
});

/**
 * POST /api/spots
 * Creates a new placement spot in the user's home.
 */
export const createSpot = asyncHandler(async (req, res) => {
  const { nama_lokasi, tingkat_cahaya, is_semi_outdoor = false } = req.body;

  if (!nama_lokasi || typeof nama_lokasi !== 'string' || !nama_lokasi.trim()) {
    throw new AppError(400, 'nama_lokasi wajib diisi.', 'SPOT_NAME_REQUIRED');
  }
  if (!VALID_LIGHT_LEVELS.includes(tingkat_cahaya)) {
    throw new AppError(
      400,
      `tingkat_cahaya harus salah satu dari: ${VALID_LIGHT_LEVELS.join(', ')}`,
      'INVALID_LIGHT_LEVEL'
    );
  }

  const [result] = await pool.query(
    `INSERT INTO house_spots (user_id, nama_lokasi, tingkat_cahaya, is_semi_outdoor)
     VALUES (?, ?, ?, ?)`,
    [req.user.id, nama_lokasi.trim(), tingkat_cahaya, Boolean(is_semi_outdoor)]
  );

  const [rows] = await pool.query('SELECT * FROM house_spots WHERE id = ? LIMIT 1', [result.insertId]);

  res.status(201).json({
    success: true,
    message: 'Lokasi penempatan tanaman berhasil ditambahkan.',
    data: rows[0]
  });
});

/**
 * DELETE /api/spots/:id
 * Deletes a house spot owned by the authenticated user.
 */
export const deleteSpot = asyncHandler(async (req, res) => {
  const spotId = Number(req.params.id);
  if (!Number.isInteger(spotId) || spotId <= 0) {
    throw new AppError(400, 'ID lokasi tidak valid.', 'INVALID_SPOT_ID');
  }

  const [result] = await pool.query(
    'DELETE FROM house_spots WHERE id = ? AND user_id = ?',
    [spotId, req.user.id]
  );

  if (result.affectedRows === 0) {
    throw new AppError(404, 'Lokasi tidak ditemukan.', 'SPOT_NOT_FOUND');
  }

  res.status(200).json({
    success: true,
    message: 'Lokasi berhasil dihapus.'
  });
});
