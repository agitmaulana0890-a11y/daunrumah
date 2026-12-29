import 'package:dartz/dartz.dart';
import '../../../../core/database/offline_sync_service.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/widgets/recent_photos_strip.dart';
import '../../domain/entities/plant_timeline_entity.dart';
import '../../domain/entities/user_plant_entity.dart';
import '../../domain/repositories/plants_repository.dart';
import '../datasources/plants_local_datasource.dart';
import '../datasources/plants_remote_datasource.dart';
import '../models/plant_timeline_model.dart';

class PlantsRepositoryImpl implements PlantsRepository {
  final PlantsRemoteDataSource remoteDataSource;
  final PlantsLocalDataSource localDataSource;
  final NetworkInfo networkInfo;
  final OfflineSyncService offlineSyncService;

  PlantsRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
    required this.offlineSyncService,
  });

  @override
  Future<Either<Failure, MyPlantsHomeData>> getMyPlantsAndRecentPhotos() async {
    final online = await networkInfo.isConnected;
    if (online) {
      try {
        final results = await Future.wait([
          remoteDataSource.getMyPlants(),
          remoteDataSource.getRecentPhotos(),
        ]);
        final plants = results[0] as List<dynamic>;
        final recentPhotos = results[1] as List<RecentPhotoItem>;

        await localDataSource.cacheUserPlants(plants.cast());
        return Right(
          MyPlantsHomeData(
            plants: plants.cast<UserPlantEntity>(),
            recentPhotos: recentPhotos,
            isFromCache: false,
          ),
        );
      } on NetworkException {
        // Fallback to SQLite cache below
      } on ServerException catch (e) {
        return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
      } catch (e) {
        return Left(ServerFailure(message: e.toString()));
      }
    }

    try {
      final cachedPlants = await localDataSource.getCachedUserPlants();
      return Right(
        MyPlantsHomeData(
          plants: cachedPlants,
          recentPhotos: const [],
          isFromCache: true,
        ),
      );
    } catch (e) {
      return Left(CacheFailure(message: 'Gagal memuat cache tanaman lokal: $e'));
    }
  }

  @override
  Future<Either<Failure, UserPlantEntity>> createPlant({
    required int speciesId,
    int? spotId,
    required String namaPanggilan,
    String? tanggalAdopsi,
    String statusKesehatan = 'Healthy',
    String? caption,
    double? tinggiCm,
    String? localPhotoPath,
  }) async {
    try {
      final plant = await remoteDataSource.createPlant(
        speciesId: speciesId,
        spotId: spotId,
        namaPanggilan: namaPanggilan,
        tanggalAdopsi: tanggalAdopsi,
        statusKesehatan: statusKesehatan,
        caption: caption,
        tinggiCm: tinggiCm,
        localPhotoPath: localPhotoPath,
      );
      return Right(plant);
    } on NetworkException catch (e) {
      return Left(NetworkFailure(message: e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, PlantDetailBundle>> getPlantTimeline(int plantId) async {
    final online = await networkInfo.isConnected;
    if (online) {
      try {
        final bundle = await remoteDataSource.getPlantTimeline(plantId);
        return Right(bundle);
      } on NetworkException {
        // Fallback to cached plant summary
      } on ServerException catch (e) {
        return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
      } catch (e) {
        return Left(ServerFailure(message: e.toString()));
      }
    }

    try {
      final cached = await localDataSource.getCachedUserPlants();
      final match = cached.where((p) => p.id == plantId).toList();
      if (match.isEmpty) {
        return const Left(NetworkFailure(message: 'Detail tanaman tidak tersedia secara offline.'));
      }
      final plant = match.first;
      return Right(
        PlantDetailBundle(
          plantId: plant.id,
          namaPanggilan: plant.namaPanggilan,
          speciesNamaUmum: plant.speciesNamaUmum,
          speciesNamaLatin: plant.speciesNamaLatin,
          statusKesehatan: plant.statusKesehatan,
          tanggalAdopsi: plant.tanggalAdopsi,
          timeline: const [],
        ),
      );
    } catch (e) {
      return Left(CacheFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, TimelineEventEntity>> uploadGrowthPhoto({
    required int userPlantId,
    required String localPhotoPath,
    String? caption,
    String statusKesehatan = 'Healthy',
    double? tinggiCm,
  }) async {
    final online = await networkInfo.isConnected;
    if (online) {
      try {
        final event = await remoteDataSource.uploadGrowthPhoto(
          userPlantId: userPlantId,
          localPhotoPath: localPhotoPath,
          caption: caption,
          statusKesehatan: statusKesehatan,
          tinggiCm: tinggiCm,
        );
        await localDataSource.updateCachedPlantStatusAndPhoto(
          plantId: userPlantId,
          localPhotoPath: localPhotoPath,
          statusKesehatan: statusKesehatan,
        );
        return Right(event);
      } on NetworkException {
        // Enqueue offline below
      } on ServerException catch (e) {
        return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
      } catch (e) {
        return Left(ServerFailure(message: e.toString()));
      }
    }

    // Offline-first fallback: queue photo for automatic sync & update local UI immediately
    try {
      final queueId = await offlineSyncService.enqueueGrowthPhoto(
        userPlantId: userPlantId,
        localPhotoPath: localPhotoPath,
        caption: caption,
        statusKesehatan: statusKesehatan,
        tinggiCm: tinggiCm,
      );
      await localDataSource.updateCachedPlantStatusAndPhoto(
        plantId: userPlantId,
        localPhotoPath: localPhotoPath,
        statusKesehatan: statusKesehatan,
      );

      return Right(
        TimelineEventModel(
          id: -queueId,
          eventType: 'growth_photo',
          eventTime: DateTime.now(),
          actorId: 0,
          actorNama: 'Anda (Menunggu Sync)',
          localFilePath: localPhotoPath,
          caption: caption,
          statusKesehatan: statusKesehatan,
          tinggiCm: tinggiCm,
          isPendingSync: true,
        ),
      );
    } catch (e) {
      return Left(CacheFailure(message: 'Gagal menyimpan foto ke antrean offline: $e'));
    }
  }

  @override
  Future<Either<Failure, String>> sharePlantWithFamily(int plantId) async {
    try {
      final code = await remoteDataSource.sharePlantWithFamily(plantId);
      return Right(code);
    } on NetworkException catch (e) {
      return Left(NetworkFailure(message: e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
