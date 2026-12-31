# Bagian Kontribusi: Care Calendar & Care Logs

Folder ini adalah batas fitur khusus untuk modul kalender dan pencatatan perawatan. Struktur mengikuti Feature-First Clean Architecture:

- `data/datasources/`: komunikasi REST API dan cache SQLite.
- `data/models/`: konversi JSON ke model.
- `data/repositories/`: pemilihan sumber online/offline.
- `domain/`: entity, kontrak repository, dan use case.
- `presentation/bloc/`: state dan event BLoC.
- `presentation/pages/`: halaman kalender bulanan.
- `presentation/widgets/`: dialog QR Label Pot untuk pratinjau dan cetak.

## Cakupan fitur

1. `GET /api/care/calendar` menampilkan jadwal perawatan pada rentang tanggal dan jenis perawatan.
2. `GET /api/care/logs` menampilkan riwayat perawatan dengan filter opsional.
3. `POST /api/care/logs` menyimpan aksi perawatan, memperbarui jadwal berikutnya, dan mengunggah foto bukti opsional.
4. Open-Meteo dipanggil backend untuk tanaman semi-outdoor saat jadwal penyiraman dihitung. Jika tanggal target berada di luar prakiraan 14 hari, sistem tidak memakai cuaca hari ini sebagai pengganti.
5. Pencatatan offline disimpan ke SQLite `offline_sync_queue` dan dikirim ulang oleh `OfflineSyncService` ketika koneksi tersedia.
6. `WaterFillIndicator` berada di `lib/core/widgets/` karena merupakan widget visual bersama; digunakan pada kartu tanaman.
7. QR Label Pot berada pada `presentation/widgets/qr_pot_label_dialog.dart`; dipanggil dari halaman detail tanaman dan mendukung pratinjau, cetak PDF, serta pemindaian melalui halaman QR scanner yang sudah ada.

## Endpoint

Semua endpoint `/api/care/*` membutuhkan header `Authorization: Bearer <Firebase ID Token>` dan profil pengguna yang sudah tersinkronisasi ke MySQL.

### Kalender

`GET /api/care/calendar?start_date=2026-12-01&end_date=2026-12-31`

Filter opsional: `jenis_perawatan=watering|fertilizing|pruning|repotting`.

### Riwayat log

`GET /api/care/logs?user_plant_id=1&limit=100`

Filter opsional: `user_plant_id`, `jenis_perawatan`, `start_date`, `end_date`, `limit` (maksimal 200).

### Tambah log

`POST /api/care/logs` sebagai `multipart/form-data`:

- `user_plant_id` (wajib)
- `jenis_perawatan` (wajib: `watering`, `fertilizing`, `pruning`, `repotting`)
- `catatan` (opsional)
- `foto_bukti` (opsional, file gambar)

## Integrasi

Backend route sudah didaftarkan di `backend/server.js` melalui `/api/care`. Dependensi dan BLoC fitur didaftarkan di `mobile/lib/injection_container.dart`, sedangkan `CareLogBloc` global disediakan oleh `main.dart`.

Jalankan `npm install` di folder `backend`, siapkan `.env` dan kredensial Firebase milik tim, lalu `npm run dev`. Di folder `mobile`, jalankan `flutter pub get` kemudian `flutter analyze` dan `flutter run`.
