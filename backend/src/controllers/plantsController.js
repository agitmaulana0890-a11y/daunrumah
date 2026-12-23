import crypto from 'crypto';
import pool, { withTransaction } from '../config/db.js';
import { removeUploadedFileSafe, toPublicUploadUrl } from '../config/upload.js';
import { AppError, asyncHandler } from '../middlewares/errorHandler.js';
import { addFamilyMemberToFirestore, syncFamilyPlantShare } from '../services/firestoreService.js';
import {
  assertPlantAccess,
  createInitialCareSchedules,
  getUserFamilyShareCodesFromFirestore
} from '../services/plantService.js';

const VALID_HEALTH_STATUSES = ['Healthy', 'Wilting', 'Pest'];

/**
 * GET /api/plants
 * Fetches the user's plants plus plants shared with them via family_share_code,
 * enriched with nearest upcoming watering schedule.
 */
export const listUserPlants = asyncHandler(async (req, res) => {
  const queryCodes = typeof req.query.family_codes === 'string'
    ? req.query.family_codes.split(',').map((c) => c.trim()).filter(Boolean)
    : [];

  const firestoreCodes = await getUserFamilyShareCodesFromFirestore(req.user.id);
  const allFamilyCodes = [...new Set([...queryCodes, ...firestoreCodes])];

  let ownershipClause = 'up.user_id = ?';
  const params = [req.user.id];

  if (allFamilyCodes.length > 0) {
    ownershipClause = '(up.user_id = ? OR up.family_share_code IN (?))';
    params.push(allFamilyCodes);
  }

  const [rows] = await pool.query(
    `SELECT up.id, up.user_id, up.species_id, up.spot_id, up.nama_panggilan,
            up.tanggal_adopsi, up.foto_terbaru_url, up.status_kesehatan,
            up.family_share_code, up.created_at,
            CASE WHEN up.user_id = ? THEN TRUE ELSE FALSE END AS is_owner,
            owner.nama AS owner_nama,
            ps.nama_umum AS species_nama_umum,
            ps.nama_latin AS species_nama_latin,
            ps.kebutuhan_cahaya,
            ps.is_pet_safe,
            hs.nama_lokasi AS spot_nama_lokasi,
            hs.tingkat_cahaya AS spot_tingkat_cahaya,
            hs.is_semi_outdoor AS spot_is_semi_outdoor,
            (
              SELECT cs.jadwal_berikutnya
              FROM care_schedules cs
              WHERE cs.user_plant_id = up.id
                AND cs.jenis_perawatan = 'watering'
                AND cs.is_active = TRUE
              ORDER BY cs.jadwal_berikutnya ASC
              LIMIT 1
            ) AS jadwal_siram_terdekat
     FROM user_plants up
     JOIN plant_species ps ON ps.id = up.species_id
     JOIN users owner ON owner.id = up.user_id
     LEFT JOIN house_spots hs ON hs.id = up.spot_id
     WHERE ${ownershipClause}
     ORDER BY up.created_at DESC`,
    [req.user.id, ...params]
  );

  res.status(200).json({
    success: true,
    count: rows.length,
    data: rows
  });
});

/**
 * GET /api/plants/recent-photos
 * Returns the 15 latest growth photos across the user's plant collection for the home Recent Photos widget.
 */
export const getRecentPhotos = asyncHandler(async (req, res) => {
  const firestoreCodes = await getUserFamilyShareCodesFromFirestore(req.user.id);
  let ownershipClause = 'up.user_id = ?';
  const params = [req.user.id];

  if (firestoreCodes.length > 0) {
    ownershipClause = '(up.user_id = ? OR up.family_share_code IN (?))';
    params.push(firestoreCodes);
  }

  const [rows] = await pool.query(
    `SELECT pgp.id, pgp.user_plant_id, pgp.uploaded_by_user_id, pgp.foto_url,
            pgp.caption, pgp.status_kesehatan, pgp.tinggi_cm, pgp.taken_at,
            up.nama_panggilan,
            ps.nama_umum AS species_nama_umum,
            u.nama AS uploaded_by_nama
     FROM plant_growth_photos pgp
     JOIN user_plants up ON up.id = pgp.user_plant_id
     JOIN plant_species ps ON ps.id = up.species_id
     JOIN users u ON u.id = pgp.uploaded_by_user_id
     WHERE ${ownershipClause}
     ORDER BY pgp.taken_at DESC
     LIMIT 15`,
    params
  );

  res.status(200).json({
    success: true,
    count: rows.length,
    data: rows
  });
});

/**
 * POST /api/plants
 * Adds a new plant with initial photo upload, first growth photo entry, and initial watering/fertilizing schedules.
 */
export const createUserPlant = asyncHandler(async (req, res) => {
  const {
    species_id,
    spot_id = null,
    nama_panggilan,
    tanggal_adopsi,
    status_kesehatan = 'Healthy',
    caption = null,
    tinggi_cm = null
  } = req.body;

  const speciesIdNum = Number(species_id);
  if (!Number.isInteger(speciesIdNum) || speciesIdNum <= 0) {
    removeUploadedFileSafe(req.file);
    throw new AppError(400, 'species_id wajib diisi dengan ID spesies yang valid.', 'INVALID_SPECIES_ID');
  }
  if (!nama_panggilan || !String(nama_panggilan).trim()) {
    removeUploadedFileSafe(req.file);
    throw new AppError(400, 'nama_panggilan tanaman wajib diisi.', 'NICKNAME_REQUIRED');
  }
  if (!VALID_HEALTH_STATUSES.includes(status_kesehatan)) {
    removeUploadedFileSafe(req.file);
    throw new AppError(400, `status_kesehatan harus salah satu dari: ${VALID_HEALTH_STATUSES.join(', ')}`, 'INVALID_HEALTH_STATUS');
  }

  const adoptionDate = tanggal_adopsi || new Date().toLocaleDateString('en-CA', { timeZone: 'Asia/Jakarta' });
  const parsedSpotId = spot_id ? Number(spot_id) : null;
  const parsedHeight = tinggi_cm !== null && tinggi_cm !== undefined && tinggi_cm !== '' ? Number(tinggi_cm) : null;
  const fotoUrl = toPublicUploadUrl(req.file, 'plants');

  try {
    const result = await withTransaction(async (conn) => {
      const [speciesRows] = await conn.query(
        'SELECT id, interval_siram_hari, interval_pupuk_hari FROM plant_species WHERE id = ? LIMIT 1',
        [speciesIdNum]
      );
      if (speciesRows.length === 0) {
        throw new AppError(404, 'Spesies tanaman tidak ditemukan.', 'SPECIES_NOT_FOUND');
      }
      const species = speciesRows[0];

      if (parsedSpotId) {
        const [spotRows] = await conn.query(
          'SELECT id FROM house_spots WHERE id = ? AND user_id = ? LIMIT 1',
          [parsedSpotId, req.user.id]
        );
        if (spotRows.length === 0) {
          throw new AppError(404, 'Lokasi rumah (spot_id) tidak ditemukan pada akun Anda.', 'SPOT_NOT_FOUND');
        }
      }

      const [plantInsert] = await conn.query(
        `INSERT INTO user_plants (
           user_id, species_id, spot_id, nama_panggilan,
           tanggal_adopsi, foto_terbaru_url, status_kesehatan
         ) VALUES (?, ?, ?, ?, ?, ?, ?)`,
        [
          req.user.id,
          species.id,
          parsedSpotId,
          String(nama_panggilan).trim(),
          adoptionDate,
          fotoUrl,
          status_kesehatan
        ]
      );
      const userPlantId = plantInsert.insertId;

      if (fotoUrl) {
        await conn.query(
          `INSERT INTO plant_growth_photos (
             user_plant_id, uploaded_by_user_id, foto_url, caption, status_kesehatan, tinggi_cm
           ) VALUES (?, ?, ?, ?, ?, ?)`,
          [
            userPlantId,
            req.user.id,
            fotoUrl,
            caption ? String(caption).trim() : 'Foto awal adopsi tanaman',
            status_kesehatan,
            parsedHeight
          ]
        );
      }

      const schedules = await createInitialCareSchedules(conn, {
        userPlantId,
        wateringDays: species.interval_siram_hari,
        fertilizingDays: species.interval_pupuk_hari
      });

      const [plantRows] = await conn.query('SELECT * FROM user_plants WHERE id = ? LIMIT 1', [userPlantId]);
      return { plant: plantRows[0], schedules };
    });

    res.status(201).json({
      success: true,
      message: 'Tanaman berhasil ditambahkan ke koleksi beserta jadwal perawatan otomatis.',
      data: result
    });
  } catch (err) {
    removeUploadedFileSafe(req.file);
    throw err;
  }
});

/**
 * POST /api/plants/:id/growth-photos
 * Uploads a new growth progress photo and updates the plant's latest photo & health status.
 */
export const addGrowthPhoto = asyncHandler(async (req, res) => {
  const plantId = Number(req.params.id);
  if (!Number.isInteger(plantId) || plantId <= 0) {
    removeUploadedFileSafe(req.file);
    throw new AppError(400, 'ID tanaman tidak valid.', 'INVALID_PLANT_ID');
  }
  if (!req.file) {
    throw new AppError(400, 'Foto progres pertumbuhan wajib diunggah.', 'PHOTO_REQUIRED');
  }

  const { caption = null, status_kesehatan, tinggi_cm = null } = req.body;
  const familyCodeHeader = req.headers['x-family-share-code'] || null;

  try {
    const { plant } = await assertPlantAccess(plantId, req.user.id, familyCodeHeader);

    const nextStatus = status_kesehatan || plant.status_kesehatan || 'Healthy';
    if (!VALID_HEALTH_STATUSES.includes(nextStatus)) {
      throw new AppError(400, `status_kesehatan harus salah satu dari: ${VALID_HEALTH_STATUSES.join(', ')}`, 'INVALID_HEALTH_STATUS');
    }

    const parsedHeight = tinggi_cm !== null && tinggi_cm !== undefined && tinggi_cm !== '' ? Number(tinggi_cm) : null;
    if (parsedHeight !== null && (!Number.isFinite(parsedHeight) || parsedHeight < 0)) {
      throw new AppError(400, 'tinggi_cm harus berupa angka positif.', 'INVALID_HEIGHT');
    }

    const fotoUrl = toPublicUploadUrl(req.file, 'plants');

    const insertedPhoto = await withTransaction(async (conn) => {
      const [insertRes] = await conn.query(
        `INSERT INTO plant_growth_photos (
           user_plant_id, uploaded_by_user_id, foto_url, caption, status_kesehatan, tinggi_cm
         ) VALUES (?, ?, ?, ?, ?, ?)`,
        [plantId, req.user.id, fotoUrl, caption ? String(caption).trim() : null, nextStatus, parsedHeight]
      );

      await conn.query(
        `UPDATE user_plants
         SET foto_terbaru_url = ?, status_kesehatan = ?
         WHERE id = ?`,
        [fotoUrl, nextStatus, plantId]
      );

      const [rows] = await conn.query('SELECT * FROM plant_growth_photos WHERE id = ? LIMIT 1', [
        insertRes.insertId
      ]);
      return rows[0];
    });

    if (plant.family_share_code) {
      await syncFamilyPlantShare({
        plantId: plant.id,
        familyShareCode: plant.family_share_code,
        ownerUserId: plant.user_id,
        ownerName: plant.owner_nama,
        namaPanggilan: plant.nama_panggilan,
        speciesName: plant.species_nama_umum,
        statusKesehatan: nextStatus,
        fotoTerbaruUrl: fotoUrl
      }).catch((err) => console.warn('[Firestore] Failed to sync growth photo:', err.message));
    }

    res.status(201).json({
      success: true,
      message: 'Foto pertumbuhan berhasil diunggah.',
      data: insertedPhoto
    });
  } catch (err) {
    removeUploadedFileSafe(req.file);
    throw err;
  }
});

/**
 * GET /api/plants/:id/timeline
 * Merges plant_growth_photos and care_logs chronologically for Growth Timeline & Before-After Slider.
 */
export const getPlantTimeline = asyncHandler(async (req, res) => {
  const plantId = Number(req.params.id);
  if (!Number.isInteger(plantId) || plantId <= 0) {
    throw new AppError(400, 'ID tanaman tidak valid.', 'INVALID_PLANT_ID');
  }

  const familyCodeHeader = req.headers['x-family-share-code'] || req.query.family_code || null;
  const { plant } = await assertPlantAccess(plantId, req.user.id, familyCodeHeader);

  const [photos] = await pool.query(
    `SELECT pgp.id, 'growth_photo' AS event_type, pgp.foto_url, pgp.caption,
            pgp.status_kesehatan, pgp.tinggi_cm, pgp.taken_at AS event_time,
            u.id AS actor_id, u.nama AS actor_nama
     FROM plant_growth_photos pgp
     JOIN users u ON u.id = pgp.uploaded_by_user_id
     WHERE pgp.user_plant_id = ?
     ORDER BY pgp.taken_at ASC`,
    [plantId]
  );

  const [logs] = await pool.query(
    `SELECT cl.id, 'care_log' AS event_type, cl.jenis_perawatan, cl.catatan,
            cl.foto_bukti_url, cl.waktu_selesai AS event_time,
            u.id AS actor_id, u.nama AS actor_nama
     FROM care_logs cl
     JOIN users u ON u.id = cl.performed_by_user_id
     WHERE cl.user_plant_id = ?
     ORDER BY cl.waktu_selesai ASC`,
    [plantId]
  );

  const timeline = [...photos, ...logs].sort(
    (a, b) => new Date(b.event_time).getTime() - new Date(a.event_time).getTime()
  );

  const beforeAfter = {
    before_photo: photos.length > 0 ? photos[0] : null,
    after_photo: photos.length > 0 ? photos[photos.length - 1] : null,
    total_photos: photos.length
  };

  res.status(200).json({
    success: true,
    data: {
      plant: {
        id: plant.id,
        nama_panggilan: plant.nama_panggilan,
        species_nama_umum: plant.species_nama_umum,
        species_nama_latin: plant.species_nama_latin,
        status_kesehatan: plant.status_kesehatan,
        tanggal_adopsi: plant.tanggal_adopsi
      },
      before_after: beforeAfter,
      timeline
    }
  });
});

/**
 * POST /api/plants/:id/share-family
 * Generates a unique family_share_code and syncs the collaboration document to Cloud Firestore.
 */
export const sharePlantWithFamily = asyncHandler(async (req, res) => {
  const plantId = Number(req.params.id);
  if (!Number.isInteger(plantId) || plantId <= 0) {
    throw new AppError(400, 'ID tanaman tidak valid.', 'INVALID_PLANT_ID');
  }

  const { regenerate = false } = req.body || {};

  const [rows] = await pool.query(
    `SELECT up.*, ps.nama_umum AS species_nama_umum, u.nama AS owner_nama,
            u.firebase_uid AS owner_firebase_uid
     FROM user_plants up
     JOIN plant_species ps ON ps.id = up.species_id
     JOIN users u ON u.id = up.user_id
     WHERE up.id = ? AND up.user_id = ?
     LIMIT 1`,
    [plantId, req.user.id]
  );

  if (rows.length === 0) {
    throw new AppError(404, 'Tanaman tidak ditemukan pada akun Anda.', 'PLANT_NOT_FOUND');
  }

  const plant = rows[0];
  let shareCode = plant.family_share_code;

  if (!shareCode || regenerate) {
    shareCode = `DR-${crypto.randomBytes(4).toString('hex').toUpperCase()}`;
    await pool.query('UPDATE user_plants SET family_share_code = ? WHERE id = ?', [shareCode, plantId]);
  }

  const firestoreRef = await syncFamilyPlantShare({
    plantId: plant.id,
    familyShareCode: shareCode,
    ownerUserId: plant.user_id,
    ownerFirebaseUid: plant.owner_firebase_uid,
    ownerName: plant.owner_nama,
    namaPanggilan: plant.nama_panggilan,
    speciesName: plant.species_nama_umum,
    statusKesehatan: plant.status_kesehatan,
    fotoTerbaruUrl: plant.foto_terbaru_url
  });

  res.status(200).json({
    success: true,
    message: 'Kode kolaborasi keluarga berhasil dibuat dan disinkronkan ke Firestore.',
    data: {
      user_plant_id: plant.id,
      family_share_code: shareCode,
      firestore_sync: firestoreRef
    }
  });
});

/**
 * POST /api/plants/join-family
 * Allows a family member to join a shared plant by entering its family_share_code.
 */
export const joinPlantByFamilyCode = asyncHandler(async (req, res) => {
  const { family_share_code } = req.body || {};
  if (!family_share_code || typeof family_share_code !== 'string' || !family_share_code.trim()) {
    throw new AppError(400, 'family_share_code wajib diisi.', 'SHARE_CODE_REQUIRED');
  }

  const normalizedCode = family_share_code.trim().toUpperCase();

  const [rows] = await pool.query(
    `SELECT up.*, ps.nama_umum AS species_nama_umum, u.nama AS owner_nama,
            u.firebase_uid AS owner_firebase_uid
     FROM user_plants up
     JOIN plant_species ps ON ps.id = up.species_id
     JOIN users u ON u.id = up.user_id
     WHERE up.family_share_code = ?
     LIMIT 1`,
    [normalizedCode]
  );

  if (rows.length === 0) {
    throw new AppError(404, 'Kode berbagi keluarga tidak ditemukan.', 'SHARE_CODE_NOT_FOUND');
  }

  const plant = rows[0];
  await syncFamilyPlantShare({
    plantId: plant.id,
    familyShareCode: normalizedCode,
    ownerUserId: plant.user_id,
    ownerFirebaseUid: plant.owner_firebase_uid,
    ownerName: plant.owner_nama,
    namaPanggilan: plant.nama_panggilan,
    speciesName: plant.species_nama_umum,
    statusKesehatan: plant.status_kesehatan,
    fotoTerbaruUrl: plant.foto_terbaru_url
  });

  await addFamilyMemberToFirestore({
    familyShareCode: normalizedCode,
    memberUserId: req.user.id,
    memberFirebaseUid: req.firebaseUser.uid
  });

  res.status(200).json({
    success: true,
    message: `Berhasil bergabung merawat "${plant.nama_panggilan}".`,
    data: {
      user_plant_id: plant.id,
      family_share_code: normalizedCode,
      nama_panggilan: plant.nama_panggilan
    }
  });
});
