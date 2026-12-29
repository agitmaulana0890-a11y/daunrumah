import 'package:equatable/equatable.dart';
import '../../../../core/widgets/recent_photos_strip.dart';
import 'user_plant_entity.dart';

class TimelineEventEntity extends Equatable {
  final int id;
  final String eventType; // 'growth_photo' | 'care_log'
  final DateTime eventTime;
  final int actorId;
  final String actorNama;
  final String? fotoUrl;
  final String? localFilePath;
  final String? caption;
  final String? statusKesehatan;
  final double? tinggiCm;
  final String? jenisPerawatan;
  final String? catatan;
  final String? fotoBuktiUrl;
  final bool isPendingSync;

  const TimelineEventEntity({
    required this.id,
    required this.eventType,
    required this.eventTime,
    required this.actorId,
    required this.actorNama,
    this.fotoUrl,
    this.localFilePath,
    this.caption,
    this.statusKesehatan,
    this.tinggiCm,
    this.jenisPerawatan,
    this.catatan,
    this.fotoBuktiUrl,
    this.isPendingSync = false,
  });

  bool get isGrowthPhoto => eventType == 'growth_photo';
  bool get isCareLog => eventType == 'care_log';

  String? get displayImageSource =>
      (localFilePath != null && localFilePath!.isNotEmpty) ? localFilePath : fotoUrl;

  @override
  List<Object?> get props => [
        id,
        eventType,
        eventTime,
        actorId,
        actorNama,
        fotoUrl,
        localFilePath,
        caption,
        statusKesehatan,
        tinggiCm,
        jenisPerawatan,
        catatan,
        fotoBuktiUrl,
        isPendingSync,
      ];
}

class PlantDetailBundle extends Equatable {
  final int plantId;
  final String namaPanggilan;
  final String speciesNamaUmum;
  final String speciesNamaLatin;
  final String statusKesehatan;
  final DateTime tanggalAdopsi;
  final TimelineEventEntity? beforePhoto;
  final TimelineEventEntity? afterPhoto;
  final List<TimelineEventEntity> timeline;

  const PlantDetailBundle({
    required this.plantId,
    required this.namaPanggilan,
    required this.speciesNamaUmum,
    required this.speciesNamaLatin,
    required this.statusKesehatan,
    required this.tanggalAdopsi,
    this.beforePhoto,
    this.afterPhoto,
    required this.timeline,
  });

  List<TimelineEventEntity> get growthPhotos =>
      timeline.where((e) => e.isGrowthPhoto && e.displayImageSource != null).toList();

  @override
  List<Object?> get props => [
        plantId,
        namaPanggilan,
        speciesNamaUmum,
        speciesNamaLatin,
        statusKesehatan,
        tanggalAdopsi,
        beforePhoto,
        afterPhoto,
        timeline,
      ];
}

class MyPlantsHomeData extends Equatable {
  final List<UserPlantEntity> plants;
  final List<RecentPhotoItem> recentPhotos;
  final bool isFromCache;

  const MyPlantsHomeData({
    required this.plants,
    required this.recentPhotos,
    this.isFromCache = false,
  });

  @override
  List<Object?> get props => [plants, recentPhotos, isFromCache];
}
