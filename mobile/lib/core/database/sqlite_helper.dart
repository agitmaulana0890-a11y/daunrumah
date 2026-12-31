import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class SqliteHelper {
  static const String _dbName = 'daunrumah_offline.db';
  static const int _dbVersion = 1;

  static const String tableSpecies = 'cached_species';
  static const String tableUserPlants = 'cached_user_plants';
  static const String tableOrderReceipts = 'cached_order_receipts';
  static const String tableSyncQueue = 'offline_sync_queue';

  Database? _database;

  // In-memory fallback store for Flutter Web (sqflite is native mobile/desktop only)
  final Map<int, Map<String, dynamic>> _webSpecies = {};
  final Map<int, Map<String, dynamic>> _webUserPlants = {};
  final Map<int, Map<String, dynamic>> _webOrderReceipts = {};
  final List<Map<String, dynamic>> _webSyncQueue = [];
  int _webQueueAutoId = 1;

  Future<Database> get database async {
    if (kIsWeb) {
      throw UnsupportedError('SQLite database object is not used on Flutter Web.');
    }
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await initDatabase();
    return _database!;
  }

  Future<Database?> initDatabase() async {
    if (kIsWeb) {
      return null;
    }
    final dbDir = await getDatabasesPath();
    final dbPath = p.join(dbDir, _dbName);

    final db = await openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $tableSpecies (
            id INTEGER PRIMARY KEY,
            nama_umum TEXT NOT NULL,
            nama_latin TEXT NOT NULL,
            tingkat_kesulitan TEXT NOT NULL,
            kebutuhan_cahaya TEXT NOT NULL,
            interval_siram_hari INTEGER NOT NULL,
            interval_pupuk_hari INTEGER NOT NULL,
            is_pet_safe INTEGER NOT NULL DEFAULT 1,
            panduan_perawatan TEXT NOT NULL,
            raw_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE $tableUserPlants (
            id INTEGER PRIMARY KEY,
            user_id INTEGER NOT NULL,
            species_id INTEGER NOT NULL,
            spot_id INTEGER,
            nama_panggilan TEXT NOT NULL,
            species_nama_umum TEXT,
            species_nama_latin TEXT,
            spot_nama_lokasi TEXT,
            foto_terbaru_url TEXT,
            status_kesehatan TEXT NOT NULL DEFAULT 'Healthy',
            jadwal_siram_terdekat TEXT,
            family_share_code TEXT,
            raw_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE $tableOrderReceipts (
            order_id INTEGER PRIMARY KEY,
            kode_nota TEXT NOT NULL UNIQUE,
            listing_id INTEGER NOT NULL,
            judul_bibit TEXT NOT NULL,
            nama_nursery TEXT NOT NULL,
            alamat_nursery TEXT,
            no_kontak_nursery TEXT,
            jumlah INTEGER NOT NULL,
            total_harga REAL NOT NULL,
            metode_ambil TEXT NOT NULL,
            status_pesanan TEXT NOT NULL,
            raw_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE $tableSyncQueue (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            action_type TEXT NOT NULL CHECK(action_type IN ('CARE_LOG', 'GROWTH_PHOTO')),
            payload_json TEXT NOT NULL,
            local_file_path TEXT,
            status TEXT NOT NULL DEFAULT 'PENDING' CHECK(status IN ('PENDING', 'FAILED')),
            retry_count INTEGER NOT NULL DEFAULT 0,
            last_error TEXT,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_sync_queue_status ON $tableSyncQueue(status, created_at)',
        );
      },
    );
    _database = db;
    return db;
  }

  // ---------------------------------------------------------------------------
  // Species Cache
  // ---------------------------------------------------------------------------

  Future<void> cacheSpecies(List<Map<String, dynamic>> speciesList) async {
    if (kIsWeb) {
      for (final item in speciesList) {
        final id = (item['id'] as num?)?.toInt();
        if (id != null) _webSpecies[id] = Map<String, dynamic>.from(item);
      }
      return;
    }

    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final item in speciesList) {
        batch.insert(
          tableSpecies,
          {
            'id': item['id'],
            'nama_umum': item['nama_umum'] ?? '',
            'nama_latin': item['nama_latin'] ?? '',
            'tingkat_kesulitan': item['tingkat_kesulitan'] ?? 'mudah',
            'kebutuhan_cahaya': item['kebutuhan_cahaya'] ?? 'cahaya_tidak_langsung',
            'interval_siram_hari': item['interval_siram_hari'] ?? 5,
            'interval_pupuk_hari': item['interval_pupuk_hari'] ?? 30,
            'is_pet_safe': (item['is_pet_safe'] == true || item['is_pet_safe'] == 1) ? 1 : 0,
            'panduan_perawatan': item['panduan_perawatan'] ?? '',
            'raw_json': jsonEncode(item),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Map<String, dynamic>>> getCachedSpecies({
    String? query,
    String? lightLevel,
    bool? petSafe,
  }) async {
    if (kIsWeb) {
      return _webSpecies.values.where((item) {
        if (query != null && query.trim().isNotEmpty) {
          final q = query.trim().toLowerCase();
          final umum = (item['nama_umum']?.toString() ?? '').toLowerCase();
          final latin = (item['nama_latin']?.toString() ?? '').toLowerCase();
          if (!umum.contains(q) && !latin.contains(q)) return false;
        }
        if (lightLevel != null && lightLevel.isNotEmpty) {
          if (item['kebutuhan_cahaya'] != lightLevel) return false;
        }
        if (petSafe != null) {
          final itemSafe = item['is_pet_safe'] == true || item['is_pet_safe'] == 1;
          if (itemSafe != petSafe) return false;
        }
        return true;
      }).toList();
    }

    final db = await database;
    final whereClauses = <String>[];
    final args = <dynamic>[];

    if (query != null && query.trim().isNotEmpty) {
      whereClauses.add('(nama_umum LIKE ? OR nama_latin LIKE ?)');
      final pattern = '%${query.trim()}%';
      args.addAll([pattern, pattern]);
    }
    if (lightLevel != null && lightLevel.isNotEmpty) {
      whereClauses.add('kebutuhan_cahaya = ?');
      args.add(lightLevel);
    }
    if (petSafe != null) {
      whereClauses.add('is_pet_safe = ?');
      args.add(petSafe ? 1 : 0);
    }

    final rows = await db.query(
      tableSpecies,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'nama_umum ASC',
    );

    return rows
        .map((r) => jsonDecode(r['raw_json'] as String) as Map<String, dynamic>)
        .toList();
  }

  // ---------------------------------------------------------------------------
  // User Plants Cache
  // ---------------------------------------------------------------------------

  Future<void> cacheUserPlants(List<Map<String, dynamic>> plants) async {
    if (kIsWeb) {
      _webUserPlants.clear();
      for (final pItem in plants) {
        final id = (pItem['id'] as num?)?.toInt();
        if (id != null) _webUserPlants[id] = Map<String, dynamic>.from(pItem);
      }
      return;
    }

    final db = await database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.delete(tableUserPlants);
      final batch = txn.batch();
      for (final plant in plants) {
        batch.insert(
          tableUserPlants,
          {
            'id': plant['id'],
            'user_id': plant['user_id'] ?? 0,
            'species_id': plant['species_id'] ?? 0,
            'spot_id': plant['spot_id'],
            'nama_panggilan': plant['nama_panggilan'] ?? '',
            'species_nama_umum': plant['species_nama_umum'],
            'species_nama_latin': plant['species_nama_latin'],
            'spot_nama_lokasi': plant['spot_nama_lokasi'],
            'foto_terbaru_url': plant['foto_terbaru_url'],
            'status_kesehatan': plant['status_kesehatan'] ?? 'Healthy',
            'jadwal_siram_terdekat': plant['jadwal_siram_terdekat']?.toString(),
            'family_share_code': plant['family_share_code'],
            'raw_json': jsonEncode(plant),
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Map<String, dynamic>>> getCachedUserPlants() async {
    if (kIsWeb) {
      return _webUserPlants.values.toList();
    }

    final db = await database;
    final rows = await db.query(tableUserPlants, orderBy: 'id DESC');
    return rows
        .map((r) => jsonDecode(r['raw_json'] as String) as Map<String, dynamic>)
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Offline Order Receipts Cache
  // ---------------------------------------------------------------------------

  Future<void> cacheOrderReceipt(Map<String, dynamic> receipt) async {
    if (kIsWeb) {
      final id = (receipt['order_id'] ?? receipt['id'] as num?)?.toInt() ?? 0;
      _webOrderReceipts[id] = Map<String, dynamic>.from(receipt);
      return;
    }

    final db = await database;
    await db.insert(
      tableOrderReceipts,
      {
        'order_id': receipt['order_id'] ?? receipt['id'],
        'kode_nota': receipt['kode_nota'] ?? '',
        'listing_id': receipt['listing_id'] ?? 0,
        'judul_bibit': receipt['judul_bibit'] ?? '',
        'nama_nursery': receipt['nama_nursery'] ?? '',
        'alamat_nursery': receipt['alamat_nursery'],
        'no_kontak_nursery': receipt['no_kontak_nursery'],
        'jumlah': receipt['jumlah'] ?? 1,
        'total_harga': (receipt['total_harga'] as num?)?.toDouble() ?? 0.0,
        'metode_ambil': receipt['metode_ambil'] ?? 'ambil_di_nursery',
        'status_pesanan': receipt['status_pesanan'] ?? 'menunggu_konfirmasi',
        'raw_json': jsonEncode(receipt),
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getCachedOrderReceipts() async {
    if (kIsWeb) {
      return _webOrderReceipts.values.toList();
    }

    final db = await database;
    final rows = await db.query(tableOrderReceipts, orderBy: 'updated_at DESC');
    return rows
        .map((r) => jsonDecode(r['raw_json'] as String) as Map<String, dynamic>)
        .toList();
  }

  Future<Map<String, dynamic>?> getCachedReceiptByCode(String kodeNota) async {
    if (kIsWeb) {
      for (final item in _webOrderReceipts.values) {
        if (item['kode_nota'] == kodeNota) return item;
      }
      return null;
    }

    final db = await database;
    final rows = await db.query(
      tableOrderReceipts,
      where: 'kode_nota = ?',
      whereArgs: [kodeNota],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['raw_json'] as String) as Map<String, dynamic>;
  }

  // ---------------------------------------------------------------------------
  // Offline Sync Queue
  // ---------------------------------------------------------------------------

  Future<int> enqueueOfflineAction({
    required String actionType,
    required Map<String, dynamic> payload,
    String? localFilePath,
  }) async {
    if (kIsWeb) {
      final id = _webQueueAutoId++;
      _webSyncQueue.add({
        'id': id,
        'action_type': actionType,
        'payload_json': jsonEncode(payload),
        'local_file_path': localFilePath,
        'status': 'PENDING',
        'retry_count': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
      return id;
    }

    final db = await database;
    return db.insert(tableSyncQueue, {
      'action_type': actionType,
      'payload_json': jsonEncode(payload),
      'local_file_path': localFilePath,
      'status': 'PENDING',
      'retry_count': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getPendingQueueItems() async {
    if (kIsWeb) {
      return _webSyncQueue.where((i) => i['status'] == 'PENDING').toList();
    }

    final db = await database;
    return db.query(
      tableSyncQueue,
      where: 'status = ?',
      whereArgs: ['PENDING'],
      orderBy: 'id ASC',
    );
  }

  Future<int> getUnsyncedCount() async {
    if (kIsWeb) {
      return _webSyncQueue
          .where((i) => i['status'] == 'PENDING' || i['status'] == 'FAILED')
          .length;
    }

    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) AS cnt FROM $tableSyncQueue WHERE status IN ('PENDING', 'FAILED')",
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getPendingCount() async {
    if (kIsWeb) {
      return _webSyncQueue.where((i) => i['status'] == 'PENDING').length;
    }

    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) AS cnt FROM $tableSyncQueue WHERE status = 'PENDING'",
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> markQueueItemFailed(int id, String errorMessage) async {
    if (kIsWeb) {
      for (final item in _webSyncQueue) {
        if (item['id'] == id) {
          item['status'] = 'FAILED';
          item['retry_count'] = ((item['retry_count'] as int?) ?? 0) + 1;
          item['last_error'] = errorMessage;
        }
      }
      return;
    }

    final db = await database;
    await db.rawUpdate(
      '''
      UPDATE $tableSyncQueue
      SET status = 'FAILED',
          retry_count = retry_count + 1,
          last_error = ?
      WHERE id = ?
      ''',
      [errorMessage, id],
    );
  }

  Future<void> resetFailedItemsToPending() async {
    if (kIsWeb) {
      for (final item in _webSyncQueue) {
        if (item['status'] == 'FAILED') item['status'] = 'PENDING';
      }
      return;
    }

    final db = await database;
    await db.update(
      tableSyncQueue,
      {'status': 'PENDING'},
      where: 'status = ?',
      whereArgs: ['FAILED'],
    );
  }

  Future<void> removeQueueItem(int id) async {
    if (kIsWeb) {
      _webSyncQueue.removeWhere((i) => i['id'] == id);
      return;
    }

    final db = await database;
    await db.delete(tableSyncQueue, where: 'id = ?', whereArgs: [id]);
  }
}

