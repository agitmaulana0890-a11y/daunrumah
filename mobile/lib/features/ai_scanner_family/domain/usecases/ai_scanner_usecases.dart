import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/ai_scan_entities.dart';
import '../repositories/ai_scanner_repository.dart';

class IdentifyPlantByPhoto implements UseCase<PlantIdentificationResultEntity, String> {
  final AiScannerRepository repository;
  IdentifyPlantByPhoto(this.repository);

  @override
  Future<Either<Failure, PlantIdentificationResultEntity>> call(String localPhotoPath) {
    return repository.identifyPlant(localPhotoPath);
  }
}

class DiagnoseLeafParams extends Equatable {
  final String localPhotoPath;
  final int? userPlantId;
  final bool updatePlantStatus;

  const DiagnoseLeafParams({
    required this.localPhotoPath,
    this.userPlantId,
    this.updatePlantStatus = false,
  });

  @override
  List<Object?> get props => [localPhotoPath, userPlantId, updatePlantStatus];
}

class DiagnoseLeafByPhoto implements UseCase<LeafDiagnosisResultEntity, DiagnoseLeafParams> {
  final AiScannerRepository repository;
  DiagnoseLeafByPhoto(this.repository);

  @override
  Future<Either<Failure, LeafDiagnosisResultEntity>> call(DiagnoseLeafParams params) {
    return repository.diagnoseLeaf(
      localPhotoPath: params.localPhotoPath,
      userPlantId: params.userPlantId,
      updatePlantStatus: params.updatePlantStatus,
    );
  }
}

class GetAiScanHistory implements UseCase<List<ScanHistoryItemEntity>, NoParams> {
  final AiScannerRepository repository;
  GetAiScanHistory(this.repository);

  @override
  Future<Either<Failure, List<ScanHistoryItemEntity>>> call(NoParams params) {
    return repository.getScanHistory();
  }
}

class GenerateFamilyShareCode implements UseCase<String, int> {
  final AiScannerRepository repository;
  GenerateFamilyShareCode(this.repository);

  @override
  Future<Either<Failure, String>> call(int plantId) {
    return repository.sharePlantWithFamily(plantId);
  }
}

class JoinFamilyPlantByCode implements UseCase<Map<String, dynamic>, String> {
  final AiScannerRepository repository;
  JoinFamilyPlantByCode(this.repository);

  @override
  Future<Either<Failure, Map<String, dynamic>>> call(String code) {
    return repository.joinPlantByFamilyCode(code);
  }
}
