import '../../../../core/database/sqlite_helper.dart';
import '../../../my_plants_growth/data/datasources/plants_local_datasource.dart';
import '../models/care_models.dart';

abstract class CareLocalDataSource {
  Future<List<CareScheduleModel>> getOfflineCalendarSchedules();
  Future<void> updateLocalWateringSchedule({
    required int userPlantId,
    required DateTime nextWatering,
  });
}

class CareLocalDataSourceImpl implements CareLocalDataSource {
  final SqliteHelper _sqliteHelper;
  final PlantsLocalDataSource _plantsLocalDataSource;

  CareLocalDataSourceImpl({
    required this._sqliteHelper,
    required this._plantsLocalDataSource,
  });

  @override
  Future<List<CareScheduleModel>> getOfflineCalendarSchedules() async {
    final rows = await _sqliteHelper.getCachedUserPlants();
    final schedules = <CareScheduleModel>[];

    for (final p in rows) {
      final nextStr = p['jadwal_siram_terdekat']?.toString();
      if (nextStr == null || nextStr.isEmpty) continue;
      final parsed = DateTime.tryParse(nextStr);
      if (parsed == null) continue;

      schedules.add(
        CareScheduleModel(
          scheduleId: -((p['id'] as num).toInt()),
          userPlantId: (p['id'] as num).toInt(),
          jenisPerawatan: 'watering',
          frekuensiHari: 5,
          jadwalBerikutnya: parsed,
          namaPanggilan: (p['nama_panggilan'] as String?) ?? 'Tanaman',
          fotoTerbaruUrl: p['foto_terbaru_url'] as String?,
          statusKesehatan: (p['status_kesehatan'] as String?) ?? 'Healthy',
          speciesNamaUmum: (p['species_nama_umum'] as String?) ?? '',
          spotNamaLokasi: p['spot_nama_lokasi'] as String?,
          isSemiOutdoor: p['spot_is_semi_outdoor'] == true || p['spot_is_semi_outdoor'] == 1,
        ),
      );
    }

    schedules.sort((a, b) => a.jadwalBerikutnya.compareTo(b.jadwalBerikutnya));
    return schedules;
  }

  @override
  Future<void> updateLocalWateringSchedule({
    required int userPlantId,
    required DateTime nextWatering,
  }) async {
    await _plantsLocalDataSource.updateCachedPlantStatusAndPhoto(
      plantId: userPlantId,
      nextWateringDate: nextWatering,
    );
  }
}
