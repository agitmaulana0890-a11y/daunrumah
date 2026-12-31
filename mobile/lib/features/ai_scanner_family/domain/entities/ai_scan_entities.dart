import 'package:equatable/equatable.dart';
import '../../../species_spots/domain/entities/species_entity.dart';

class PlantIdentificationResultEntity extends Equatable {
  final int id;
  final int? speciesId;
  final String fotoScanUrl;
  final String localPhotoPath;
  final String namaUmum;
  final String namaLatin;
  final double confidenceScore;
  final String tingkatKesulitan;
  final String kebutuhanCahaya;
  final int intervalSiramHari;
  final bool isPetSafe;
  final String tipsPerawatan;
  final SpeciesEntity? matchedSpecies;
  final List<Map<String, dynamic>> matchingSeedlings;

  const PlantIdentificationResultEntity({
    required this.id,
    this.speciesId,
    required this.fotoScanUrl,
    required this.localPhotoPath,
    required this.namaUmum,
    required this.namaLatin,
    required this.confidenceScore,
    required this.tingkatKesulitan,
    required this.kebutuhanCahaya,
    required this.intervalSiramHari,
    required this.isPetSafe,
    required this.tipsPerawatan,
    this.matchedSpecies,
    this.matchingSeedlings = const [],
  });

  @override
  List<Object?> get props => [
        id,
        speciesId,
        fotoScanUrl,
        localPhotoPath,
        namaUmum,
        namaLatin,
        confidenceScore,
        tingkatKesulitan,
        kebutuhanCahaya,
        intervalSiramHari,
        isPetSafe,
        tipsPerawatan,
        matchedSpecies,
        matchingSeedlings,
      ];
}

class LeafDiagnosisResultEntity extends Equatable {
  final int id;
  final int? userPlantId;
  final String fotoDaunUrl;
  final String localPhotoPath;
  final String hasilDiagnosa;
  final double tingkatKeyakinan;
  final String statusKesehatanDisarankan;
  final String saranPenanganan;

  const LeafDiagnosisResultEntity({
    required this.id,
    this.userPlantId,
    required this.fotoDaunUrl,
    required this.localPhotoPath,
    required this.hasilDiagnosa,
    required this.tingkatKeyakinan,
    required this.statusKesehatanDisarankan,
    required this.saranPenanganan,
  });

  @override
  List<Object?> get props => [
        id,
        userPlantId,
        fotoDaunUrl,
        localPhotoPath,
        hasilDiagnosa,
        tingkatKeyakinan,
        statusKesehatanDisarankan,
        saranPenanganan,
      ];
}

class ScanHistoryItemEntity extends Equatable {
  final int id;
  final String scanMode; // 'identify' | 'diagnose'
  final int? relatedId;
  final String fotoUrl;
  final String title;
  final String? subtitle;
  final double score;
  final String detailText;
  final DateTime createdAt;

  const ScanHistoryItemEntity({
    required this.id,
    required this.scanMode,
    this.relatedId,
    required this.fotoUrl,
    required this.title,
    this.subtitle,
    required this.score,
    required this.detailText,
    required this.createdAt,
  });

  bool get isIdentify => scanMode == 'identify';

  @override
  List<Object?> get props => [
        id,
        scanMode,
        relatedId,
        fotoUrl,
        title,
        subtitle,
        score,
        detailText,
        createdAt,
      ];
}

class FamilyPlantRealtimeEntity extends Equatable {
  final int plantId;
  final String familyShareCode;
  final String ownerName;
  final String namaPanggilan;
  final String speciesName;
  final String statusKesehatan;
  final String? lastCareType;
  final String? lastCareBy;
  final DateTime? lastCareAt;
  final DateTime? nextWateringAt;

  const FamilyPlantRealtimeEntity({
    required this.plantId,
    required this.familyShareCode,
    required this.ownerName,
    required this.namaPanggilan,
    required this.speciesName,
    required this.statusKesehatan,
    this.lastCareType,
    this.lastCareBy,
    this.lastCareAt,
    this.nextWateringAt,
  });

  @override
  List<Object?> get props => [
        plantId,
        familyShareCode,
        ownerName,
        namaPanggilan,
        speciesName,
        statusKesehatan,
        lastCareType,
        lastCareBy,
        lastCareAt,
        nextWateringAt,
      ];
}
