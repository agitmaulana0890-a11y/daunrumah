import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/care_entities.dart';

abstract class CareRepository {
  Future<Either<Failure, List<CareScheduleEntity>>> getCareCalendar({
    required DateTime startDate,
    required DateTime endDate,
    String? jenisPerawatan,
  });

  Future<Either<Failure, CareLogResultEntity>> logCareAction({
    required int userPlantId,
    required String jenisPerawatan,
    String? catatan,
    String? localProofPhotoPath,
    int fallbackIntervalDays = 5,
  });
}
