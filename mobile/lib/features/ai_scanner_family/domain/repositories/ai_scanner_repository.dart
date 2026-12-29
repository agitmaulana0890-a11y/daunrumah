import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/ai_scan_entities.dart';

abstract class AiScannerRepository {
  Future<Either<Failure, PlantIdentificationResultEntity>> identifyPlant(String localPhotoPath);

  Future<Either<Failure, LeafDiagnosisResultEntity>> diagnoseLeaf({
    required String localPhotoPath,
    int? userPlantId,
    bool updatePlantStatus = false,
  });

  Future<Either<Failure, List<ScanHistoryItemEntity>>> getScanHistory();

  Future<Either<Failure, String>> sharePlantWithFamily(int plantId);

  Future<Either<Failure, Map<String, dynamic>>> joinPlantByFamilyCode(String familyShareCode);

  Stream<FamilyPlantRealtimeEntity?> watchFamilyPlant(String familyShareCode);
}
