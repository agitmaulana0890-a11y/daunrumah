import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/plant_timeline_entity.dart';
import '../entities/user_plant_entity.dart';
import '../repositories/plants_repository.dart';

class GetMyPlantsAndRecentPhotos implements UseCase<MyPlantsHomeData, NoParams> {
  final PlantsRepository repository;
  GetMyPlantsAndRecentPhotos(this.repository);

  @override
  Future<Either<Failure, MyPlantsHomeData>> call(NoParams params) {
    return repository.getMyPlantsAndRecentPhotos();
  }
}

class CreatePlantParams extends Equatable {
  final int speciesId;
  final int? spotId;
  final String namaPanggilan;
  final String? tanggalAdopsi;
  final String statusKesehatan;
  final String? caption;
  final double? tinggiCm;
  final String? localPhotoPath;

  const CreatePlantParams({
    required this.speciesId,
    this.spotId,
    required this.namaPanggilan,
    this.tanggalAdopsi,
    this.statusKesehatan = 'Healthy',
    this.caption,
    this.tinggiCm,
    this.localPhotoPath,
  });

  @override
  List<Object?> get props => [
        speciesId,
        spotId,
        namaPanggilan,
        tanggalAdopsi,
        statusKesehatan,
        caption,
        tinggiCm,
        localPhotoPath,
      ];
}

class CreateUserPlant implements UseCase<UserPlantEntity, CreatePlantParams> {
  final PlantsRepository repository;
  CreateUserPlant(this.repository);

  @override
  Future<Either<Failure, UserPlantEntity>> call(CreatePlantParams params) {
    return repository.createPlant(
      speciesId: params.speciesId,
      spotId: params.spotId,
      namaPanggilan: params.namaPanggilan,
      tanggalAdopsi: params.tanggalAdopsi,
      statusKesehatan: params.statusKesehatan,
      caption: params.caption,
      tinggiCm: params.tinggiCm,
      localPhotoPath: params.localPhotoPath,
    );
  }
}

class GetPlantTimeline implements UseCase<PlantDetailBundle, int> {
  final PlantsRepository repository;
  GetPlantTimeline(this.repository);

  @override
  Future<Either<Failure, PlantDetailBundle>> call(int plantId) {
    return repository.getPlantTimeline(plantId);
  }
}

class UploadGrowthPhotoParams extends Equatable {
  final int userPlantId;
  final String localPhotoPath;
  final String? caption;
  final String statusKesehatan;
  final double? tinggiCm;

  const UploadGrowthPhotoParams({
    required this.userPlantId,
    required this.localPhotoPath,
    this.caption,
    this.statusKesehatan = 'Healthy',
    this.tinggiCm,
  });

  @override
  List<Object?> get props => [
        userPlantId,
        localPhotoPath,
        caption,
        statusKesehatan,
        tinggiCm,
      ];
}

class UploadGrowthPhoto implements UseCase<TimelineEventEntity, UploadGrowthPhotoParams> {
  final PlantsRepository repository;
  UploadGrowthPhoto(this.repository);

  @override
  Future<Either<Failure, TimelineEventEntity>> call(UploadGrowthPhotoParams params) {
    return repository.uploadGrowthPhoto(
      userPlantId: params.userPlantId,
      localPhotoPath: params.localPhotoPath,
      caption: params.caption,
      statusKesehatan: params.statusKesehatan,
      tinggiCm: params.tinggiCm,
    );
  }
}

class SharePlantWithFamily implements UseCase<String, int> {
  final PlantsRepository repository;
  SharePlantWithFamily(this.repository);

  @override
  Future<Either<Failure, String>> call(int plantId) {
    return repository.sharePlantWithFamily(plantId);
  }
}
