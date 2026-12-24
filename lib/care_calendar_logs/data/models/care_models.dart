import '../../domain/entities/care_entities.dart';

class CareScheduleModel extends CareScheduleEntity {
  const CareScheduleModel({
    required super.scheduleId,
    required super.userPlantId,
    required super.jenisPerawatan,
    required super.frekuensiHari,
    required super.jadwalBerikutnya,
    super.isActive,
    required super.namaPanggilan,
    super.fotoTerbaruUrl,
    super.statusKesehatan,
    super.speciesNamaUmum,
    super.spotNamaLokasi,
    super.isSemiOutdoor,
  });

  factory CareScheduleModel.fromJson(Map<String, dynamic> json) {
    return CareScheduleModel(
      scheduleId: (json['schedule_id'] as num?)?.toInt() ?? 0,
      userPlantId: (json['user_plant_id'] as num).toInt(),
      jenisPerawatan: (json['jenis_perawatan'] as String?) ?? 'watering',
      frekuensiHari: (json['frekuensi_hari'] as num?)?.toInt() ?? 5,
      jadwalBerikutnya:
          DateTime.tryParse(json['jadwal_berikutnya']?.toString() ?? '') ?? DateTime.now(),
      isActive: json['is_active'] == true || json['is_active'] == 1 || json['is_active'] == null,
      namaPanggilan: (json['nama_panggilan'] as String?) ?? 'Tanaman',
      fotoTerbaruUrl: json['foto_terbaru_url'] as String?,
      statusKesehatan: (json['status_kesehatan'] as String?) ?? 'Healthy',
      speciesNamaUmum: (json['species_nama_umum'] as String?) ?? '',
      spotNamaLokasi: json['spot_nama_lokasi'] as String?,
      isSemiOutdoor: json['is_semi_outdoor'] == true || json['is_semi_outdoor'] == 1,
    );
  }
}

class WeatherAdjustmentModel extends WeatherAdjustmentEntity {
  const WeatherAdjustmentModel({
    required super.checked,
    required super.shouldDelay,
    required super.delayDays,
    super.forecastDate,
    required super.reason,
  });

  factory WeatherAdjustmentModel.fromJson(Map<String, dynamic> json) {
    return WeatherAdjustmentModel(
      checked: json['checked'] == true,
      shouldDelay: json['shouldDelay'] == true,
      delayDays: (json['delayDays'] as num?)?.toInt() ?? 0,
      forecastDate: json['forecastDate'] as String?,
      reason: (json['reason'] as String?) ?? '',
    );
  }
}
