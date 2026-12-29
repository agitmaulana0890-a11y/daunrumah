import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/ai_scan_entities.dart';
import '../../domain/repositories/ai_scanner_repository.dart';
import '../datasources/ai_scanner_remote_datasource.dart';

class AiScannerRepositoryImpl implements AiScannerRepository {
  final AiScannerRemoteDataSource remoteDataSource;

  AiScannerRepositoryImpl({required this.remoteDataSource});

  Failure _mapError(Object e) {
    if (e is NetworkException) return NetworkFailure(message: e.message);
    if (e is ServerException) {
      return ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code);
    }
    return ServerFailure(message: e.toString());
  }

  @override
  Future<Either<Failure, PlantIdentificationResultEntity>> identifyPlant(
    String localPhotoPath,
  ) async {
    try {
      final res = await remoteDataSource.identifyPlant(localPhotoPath);
      return Right(res);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, LeafDiagnosisResultEntity>> diagnoseLeaf({
    required String localPhotoPath,
    int? userPlantId,
    bool updatePlantStatus = false,
  }) async {
    try {
      final res = await remoteDataSource.diagnoseLeaf(
        localPhotoPath: localPhotoPath,
        userPlantId: userPlantId,
        updatePlantStatus: updatePlantStatus,
      );
      return Right(res);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, List<ScanHistoryItemEntity>>> getScanHistory() async {
    try {
      final list = await remoteDataSource.getScanHistory();
      return Right(list);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, String>> sharePlantWithFamily(int plantId) async {
    try {
      final code = await remoteDataSource.sharePlantWithFamily(plantId);
      return Right(code);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> joinPlantByFamilyCode(
    String familyShareCode,
  ) async {
    try {
      final res = await remoteDataSource.joinPlantByFamilyCode(familyShareCode);
      return Right(res);
    } catch (e) {
      return Left(_mapError(e));
    }
  }

  @override
  Stream<FamilyPlantRealtimeEntity?> watchFamilyPlant(String familyShareCode) {
    return remoteDataSource.watchFamilyPlant(familyShareCode);
  }
}
