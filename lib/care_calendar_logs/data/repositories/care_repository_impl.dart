import 'package:dartz/dartz.dart';
import '../../../../core/database/offline_sync_service.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/care_entities.dart';
import '../../domain/repositories/care_repository.dart';
import '../datasources/care_local_datasource.dart';
import '../datasources/care_remote_datasource.dart';

class CareRepositoryImpl implements CareRepository {
  final CareRemoteDataSource remoteDataSource;
  final CareLocalDataSource localDataSource;
  final NetworkInfo networkInfo;
  final OfflineSyncService offlineSyncService;

  CareRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
    required this.offlineSyncService,
  });

  @override
  Future<Either<Failure, List<CareScheduleEntity>>> getCareCalendar({
    required DateTime startDate,
    required DateTime endDate,
    String? jenisPerawatan,
  }) async {
    final online = await networkInfo.isConnected;
    if (online) {
      try {
        final items = await remoteDataSource.getCareCalendar(
          startDate: startDate,
          endDate: endDate,
          jenisPerawatan: jenisPerawatan,
        );
        return Right(items);
      } on NetworkException catch (e) {
        // Server tidak terjangkau: pakai cache. Jika cache kosong, tampilkan
        // errornya, bukan kalender kosong yang menyesatkan.
        try {
          final cached = await localDataSource.getOfflineCalendarSchedules();
          if (cached.isNotEmpty) return Right(cached);
        } catch (_) {}
        return Left(ServerFailure(message: e.message));
      } on UnauthorizedException catch (e) {
        return Left(ServerFailure(message: e.message, statusCode: 401));
      } on ServerException catch (e) {
        return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
      } catch (e) {
        return Left(ServerFailure(message: e.toString()));
      }
    }

    try {
      final cached = await localDataSource.getOfflineCalendarSchedules();
      return Right(cached);
    } catch (e) {
      return Left(CacheFailure(message: 'Gagal memuat jadwal lokal: $e'));
    }
  }

  @override
  Future<Either<Failure, CareLogResultEntity>> logCareAction({
    required int userPlantId,
    required String jenisPerawatan,
    String? catatan,
    String? localProofPhotoPath,
    int fallbackIntervalDays = 5,
  }) async {
    final online = await networkInfo.isConnected;
    if (online) {
      try {
        final result = await remoteDataSource.logCareAction(
          userPlantId: userPlantId,
          jenisPerawatan: jenisPerawatan,
          catatan: catatan,
          localProofPhotoPath: localProofPhotoPath,
        );
        if (jenisPerawatan == 'watering') {
          // Server sudah menyimpan; gagal update cache tidak boleh dianggap gagal.
          try {
            await localDataSource.updateLocalWateringSchedule(
              userPlantId: userPlantId,
              nextWatering: result.nextSchedule,
            );
          } catch (_) {}
        }
        return Right(result);
      } on NetworkException {
        // Enqueue offline below
      } on UnauthorizedException catch (e) {
        return Left(ServerFailure(message: e.message, statusCode: 401));
      } on ServerException catch (e) {
        return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
      } catch (e) {
        return Left(ServerFailure(message: e.toString()));
      }
    }

    // Offline-first fallback: enqueue in SQLite & compute next schedule locally
    try {
      await offlineSyncService.enqueueCareLog(
        userPlantId: userPlantId,
        jenisPerawatan: jenisPerawatan,
        catatan: catatan,
        localPhotoPath: localProofPhotoPath,
      );

      final defaultDays = jenisPerawatan == 'watering'
          ? fallbackIntervalDays
          : jenisPerawatan == 'fertilizing'
              ? 30
              : jenisPerawatan == 'pruning'
                  ? 45
                  : 180;
      final localNext = DateTime.now().add(Duration(days: defaultDays));

      if (jenisPerawatan == 'watering') {
        await localDataSource.updateLocalWateringSchedule(
          userPlantId: userPlantId,
          nextWatering: localNext,
        );
      }

      return Right(
        CareLogResultEntity(
          userPlantId: userPlantId,
          jenisPerawatan: jenisPerawatan,
          nextSchedule: localNext,
          isQueuedOffline: true,
        ),
      );
    } catch (e) {
      return Left(CacheFailure(message: 'Gagal menyimpan catatan offline: $e'));
    }
  }
}
