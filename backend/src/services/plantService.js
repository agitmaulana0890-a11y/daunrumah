import pool from '../config/db.js';
import { getFirestoreDb } from '../config/firebase.js';
import { AppError } from '../middlewares/errorHandler.js';

/**
 * Checks Firestore for family_plants documents where the user is listed in memberUserIds.
 * Returns an array of family_share_code strings. Fails softly if Firestore is unavailable.
 */
export async function getUserFamilyShareCodesFromFirestore(userId) {
  try {
    const db = getFirestoreDb();
    const snapshot = await db
      .collection('family_plants')
      .where('memberUserIds', 'array-contains', userId)
      .get();

    const codes = [];
    snapshot.forEach((doc) => {
      if (doc.id) codes.push(doc.id);
    });
    return codes;
  } catch (err) {
    console.warn('[PlantService] Firestore family lookup skipped:', err.message);
    return [];
  }
}

/**
 * Verifies that `userId` owns the plant or has family collaboration access via `family_share_code`.
 * Returns the plant row enriched with species and spot metadata.
 */
export async function assertPlantAccess(plantId, userId, suppliedFamilyCode = null) {
  const [rows] = await pool.query(
    `SELECT up.*,
            ps.nama_umum AS species_nama_umum,
            ps.nama_latin AS species_nama_latin,
            ps.interval_siram_hari,
            ps.interval_pupuk_hari,
            hs.nama_lokasi AS spot_nama_lokasi,
            hs.tingkat_cahaya AS spot_tingkat_cahaya,
            hs.is_semi_outdoor AS spot_is_semi_outdoor,
            owner.latitude AS owner_latitude,
            owner.longitude AS owner_longitude,
            owner.nama AS owner_nama
     FROM user_plants up
     JOIN plant_species ps ON ps.id = up.species_id
     JOIN users owner ON owner.id = up.user_id
     LEFT JOIN house_spots hs ON hs.id = up.spot_id
     WHERE up.id = ?
     LIMIT 1`,
    [plantId]
  );

  if (rows.length === 0) {
    throw new AppError(404, 'Tanaman tidak ditemukan.', 'PLANT_NOT_FOUND');
  }

  const plant = rows[0];
  if (plant.user_id === userId) {
    return { plant, accessRole: 'owner' };
  }

  if (plant.family_share_code) {
    if (suppliedFamilyCode && suppliedFamilyCode === plant.family_share_code) {
      return { plant, accessRole: 'family' };
    }

    const memberCodes = await getUserFamilyShareCodesFromFirestore(userId);
    if (memberCodes.includes(plant.family_share_code)) {
      return { plant, accessRole: 'family' };
    }
  }

  throw new AppError(403, 'Anda tidak memiliki akses ke tanaman ini.', 'PLANT_ACCESS_DENIED');
}

/**
 * Formats a JS Date into MySQL DATETIME string ('YYYY-MM-DD HH:MM:SS').
 */
export function toMysqlDatetime(date) {
  const d = new Date(date);
  const pad = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())} ${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`;
}

/**
 * Creates the initial active watering & fertilizing schedules for a newly added/imported plant.
 */
export async function createInitialCareSchedules(conn, { userPlantId, wateringDays, fertilizingDays }) {
  const now = Date.now();
  const nextWatering = toMysqlDatetime(now + Number(wateringDays) * 86400000);
  const nextFertilizing = toMysqlDatetime(now + Number(fertilizingDays) * 86400000);

  await conn.query(
    `INSERT INTO care_schedules (user_plant_id, jenis_perawatan, frekuensi_hari, jadwal_berikutnya, is_active)
     VALUES (?, 'watering', ?, ?, TRUE),
            (?, 'fertilizing', ?, ?, TRUE)`,
    [userPlantId, wateringDays, nextWatering, userPlantId, fertilizingDays, nextFertilizing]
  );

  const [schedules] = await conn.query(
    `SELECT id, user_plant_id, jenis_perawatan, frekuensi_hari, jadwal_berikutnya, is_active
     FROM care_schedules
     WHERE user_plant_id = ? AND is_active = TRUE`,
    [userPlantId]
  );

  return schedules;
}

/**
 * Finds matching species in MySQL by Latin or common name and retrieves active nursery listings in stock.
 */
export async function findSpeciesAndMatchingListings({ namaLatin, namaUmum, limit = 10 }) {
  const latinPattern = namaLatin ? `%${namaLatin.trim()}%` : null;
  const umumPattern = namaUmum ? `%${namaUmum.trim()}%` : null;

  let matchedSpecies = [];
  if (latinPattern || umumPattern) {
    const [speciesRows] = await pool.query(
      `SELECT id, nama_umum, nama_latin, tingkat_kesulitan, kebutuhan_cahaya,
              interval_siram_hari, interval_pupuk_hari, is_pet_safe, panduan_perawatan
       FROM plant_species
       WHERE (nama_latin LIKE ? OR nama_umum LIKE ?)
       LIMIT 5`,
      [latinPattern || umumPattern, umumPattern || latinPattern]
    );
    matchedSpecies = speciesRows;
  }

  let matchingSeedlings = [];
  if (matchedSpecies.length > 0) {
    const speciesIds = matchedSpecies.map((s) => s.id);
    const [listingRows] = await pool.query(
      `SELECT sl.id, sl.judul_bibit, sl.tipe_bibit, sl.tinggi_cm, sl.harga, sl.stok,
              sl.foto_url, sl.deskripsi, sl.species_id,
              ps.nama_umum, ps.nama_latin,
              n.id AS nursery_id, n.nama_nursery, n.kota AS nursery_kota, n.rating AS nursery_rating
       FROM seedling_listings sl
       JOIN plant_species ps ON ps.id = sl.species_id
       JOIN nurseries n ON n.id = sl.nursery_id
       WHERE sl.is_active = TRUE
         AND sl.stok > 0
         AND sl.species_id IN (?)
       ORDER BY n.rating DESC, sl.harga ASC
       LIMIT ?`,
      [speciesIds, limit]
    );
    matchingSeedlings = listingRows;
  }

  return { matchedSpecies, matchingSeedlings };
}
