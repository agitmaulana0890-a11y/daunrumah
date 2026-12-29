import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/plant_timeline_entity.dart';
import '../entities/user_plant_entity.dart';

abstract class PlantsRepository {
  Future<Either<Failure, MyPlantsHomeData>> getMyPlantsAndRecentPhotos();

  Future<Either<Failure, UserPlantEntity>> createPlant({
    required int speciesId,
    int? spotId,
    required String namaPanggilan,
    String? tanggalAdopsi,
    String statusKesehatan = 'Healthy',
    String? caption,
    double? tinggiCm,
    String? localPhotoPath,
  });

  Future<Either<Failure, PlantDetailBundle>> getPlantTimeline(int plantId);

  Future<Either<Failure, TimelineEventEntity>> uploadGrowthPhoto({
    required int userPlantId,
    required String localPhotoPath,
    String? caption,
    String statusKesehatan = 'Healthy',
    double? tinggiCm,
  });

  Future<Either<Failure, String>> sharePlantWithFamily(int plantId);
}
