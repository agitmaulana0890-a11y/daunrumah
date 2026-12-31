import '../../domain/entities/plant_timeline_entity.dart';

class TimelineEventModel extends TimelineEventEntity {
  const TimelineEventModel({
    required super.id,
    required super.eventType,
    required super.eventTime,
    required super.actorId,
    required super.actorNama,
    super.fotoUrl,
    super.localFilePath,
    super.caption,
    super.statusKesehatan,
    super.tinggiCm,
    super.jenisPerawatan,
    super.catatan,
    super.fotoBuktiUrl,
    super.isPendingSync,
  });

  factory TimelineEventModel.fromJson(Map<String, dynamic> json) {
    return TimelineEventModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      eventType: (json['event_type'] as String?) ?? 'growth_photo',
      eventTime: DateTime.tryParse(json['event_time']?.toString() ?? '') ?? DateTime.now(),
      actorId: (json['actor_id'] as num?)?.toInt() ?? 0,
      actorNama: (json['actor_nama'] as String?) ?? 'Pengguna',
      fotoUrl: json['foto_url'] as String?,
      caption: json['caption'] as String?,
      statusKesehatan: json['status_kesehatan'] as String?,
      tinggiCm: (json['tinggi_cm'] as num?)?.toDouble(),
      jenisPerawatan: json['jenis_perawatan'] as String?,
      catatan: json['catatan'] as String?,
      fotoBuktiUrl: json['foto_bukti_url'] as String?,
    );
  }
}

class PlantDetailBundleModel extends PlantDetailBundle {
  const PlantDetailBundleModel({
    required super.plantId,
    required super.namaPanggilan,
    required super.speciesNamaUmum,
    required super.speciesNamaLatin,
    required super.statusKesehatan,
    required super.tanggalAdopsi,
    super.beforePhoto,
    super.afterPhoto,
    required super.timeline,
  });

  factory PlantDetailBundleModel.fromJson(Map<String, dynamic> data) {
    final plantJson = (data['plant'] as Map<String, dynamic>?) ?? {};
    final beforeAfterJson = (data['before_after'] as Map<String, dynamic>?) ?? {};
    final timelineList = (data['timeline'] as List<dynamic>?) ?? const [];

    final beforeJson = beforeAfterJson['before_photo'] as Map<String, dynamic>?;
    final afterJson = beforeAfterJson['after_photo'] as Map<String, dynamic>?;

    return PlantDetailBundleModel(
      plantId: (plantJson['id'] as num?)?.toInt() ?? 0,
      namaPanggilan: (plantJson['nama_panggilan'] as String?) ?? 'Tanaman',
      speciesNamaUmum: (plantJson['species_nama_umum'] as String?) ?? '',
      speciesNamaLatin: (plantJson['species_nama_latin'] as String?) ?? '',
      statusKesehatan: (plantJson['status_kesehatan'] as String?) ?? 'Healthy',
      tanggalAdopsi:
          DateTime.tryParse(plantJson['tanggal_adopsi']?.toString() ?? '') ?? DateTime.now(),
      beforePhoto: beforeJson != null ? TimelineEventModel.fromJson(beforeJson) : null,
      afterPhoto: afterJson != null ? TimelineEventModel.fromJson(afterJson) : null,
      timeline: timelineList
          .whereType<Map<String, dynamic>>()
          .map(TimelineEventModel.fromJson)
          .toList(),
    );
  }
}
