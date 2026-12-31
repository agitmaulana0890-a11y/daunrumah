import '../../../species_spots/data/models/species_model.dart';
import '../../domain/entities/ai_scan_entities.dart';

class PlantIdentificationResultModel extends PlantIdentificationResultEntity {
  const PlantIdentificationResultModel({
    required super.id,
    super.speciesId,
    required super.fotoScanUrl,
    required super.localPhotoPath,
    required super.namaUmum,
    required super.namaLatin,
    required super.confidenceScore,
    required super.tingkatKesulitan,
    required super.kebutuhanCahaya,
    required super.intervalSiramHari,
    required super.isPetSafe,
    required super.tipsPerawatan,
    super.matchedSpecies,
    super.matchingSeedlings,
  });

  factory PlantIdentificationResultModel.fromJson(
    Map<String, dynamic> data,
    String localPhotoPath,
  ) {
    final ident = (data['identification'] as Map<String, dynamic>?) ?? {};
    final meta = (data['ai_metadata'] as Map<String, dynamic>?) ?? {};
    final matchedJson = data['matched_species'] as Map<String, dynamic>?;
    final matchedSpecies = matchedJson != null ? SpeciesModel.fromJson(matchedJson) : null;
    final seedlings = (data['matching_seedlings'] as List<dynamic>?) ?? const [];

    return PlantIdentificationResultModel(
      id: (ident['id'] as num?)?.toInt() ?? 0,
      speciesId: (ident['species_id'] as num?)?.toInt() ?? matchedSpecies?.id,
      fotoScanUrl: (ident['foto_scan_url'] as String?) ?? '',
      localPhotoPath: localPhotoPath,
      namaUmum: (ident['nama_umum'] as String?) ?? '',
      namaLatin: (ident['nama_latin'] as String?) ?? '',
      confidenceScore: (ident['confidence_score'] as num?)?.toDouble() ?? 0.0,
      tingkatKesulitan:
          (meta['tingkat_kesulitan'] as String?) ?? matchedSpecies?.tingkatKesulitan ?? 'mudah',
      kebutuhanCahaya: (meta['kebutuhan_cahaya'] as String?) ??
          matchedSpecies?.kebutuhanCahaya ??
          'cahaya_tidak_langsung',
      intervalSiramHari: (meta['interval_siram_hari'] as num?)?.toInt() ??
          matchedSpecies?.intervalSiramHari ??
          5,
      isPetSafe: meta['is_pet_safe'] == true || (matchedSpecies?.isPetSafe ?? false),
      tipsPerawatan: (ident['tips_perawatan'] as String?) ?? '',
      matchedSpecies: matchedSpecies,
      matchingSeedlings: seedlings.whereType<Map<String, dynamic>>().toList(),
    );
  }
}

class LeafDiagnosisResultModel extends LeafDiagnosisResultEntity {
  const LeafDiagnosisResultModel({
    required super.id,
    super.userPlantId,
    required super.fotoDaunUrl,
    required super.localPhotoPath,
    required super.hasilDiagnosa,
    required super.tingkatKeyakinan,
    required super.statusKesehatanDisarankan,
    required super.saranPenanganan,
  });

  factory LeafDiagnosisResultModel.fromJson(
    Map<String, dynamic> data,
    String localPhotoPath,
  ) {
    final diag = (data['diagnosis'] as Map<String, dynamic>?) ?? {};
    return LeafDiagnosisResultModel(
      id: (diag['id'] as num?)?.toInt() ?? 0,
      userPlantId: (diag['user_plant_id'] as num?)?.toInt(),
      fotoDaunUrl: (diag['foto_daun_url'] as String?) ?? '',
      localPhotoPath: localPhotoPath,
      hasilDiagnosa: (diag['hasil_diagnosa'] as String?) ?? '',
      tingkatKeyakinan: (diag['tingkat_keyakinan'] as num?)?.toDouble() ?? 0.0,
      statusKesehatanDisarankan:
          (data['status_kesehatan_disarankan'] as String?) ?? 'Wilting',
      saranPenanganan: (diag['saran_penanganan'] as String?) ?? '',
    );
  }
}

class ScanHistoryItemModel extends ScanHistoryItemEntity {
  const ScanHistoryItemModel({
    required super.id,
    required super.scanMode,
    super.relatedId,
    required super.fotoUrl,
    required super.title,
    super.subtitle,
    required super.score,
    required super.detailText,
    required super.createdAt,
  });

  factory ScanHistoryItemModel.fromJson(Map<String, dynamic> json) {
    return ScanHistoryItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      scanMode: (json['scan_mode'] as String?) ?? 'identify',
      relatedId: ((json['species_id'] ?? json['user_plant_id']) as num?)?.toInt(),
      fotoUrl: (json['foto_url'] as String?) ?? '',
      title: (json['nama_umum'] as String?) ?? '',
      subtitle: json['nama_latin'] as String?,
      score: (json['score'] as num?)?.toDouble() ?? 0.0,
      detailText: (json['detail_text'] as String?) ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
