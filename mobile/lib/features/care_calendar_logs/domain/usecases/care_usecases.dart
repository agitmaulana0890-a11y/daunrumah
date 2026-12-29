import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/care_entities.dart';
import '../repositories/care_repository.dart';

class GetCareCalendarParams extends Equatable {
  final DateTime startDate;
  final DateTime endDate;
  final String? jenisPerawatan;

  const GetCareCalendarParams({
    required this.startDate,
    required this.endDate,
    this.jenisPerawatan,
  });

  @override
  List<Object?> get props => [startDate, endDate, jenisPerawatan];
}

class GetCareCalendar implements UseCase<List<CareScheduleEntity>, GetCareCalendarParams> {
  final CareRepository repository;
  GetCareCalendar(this.repository);

  @override
  Future<Either<Failure, List<CareScheduleEntity>>> call(GetCareCalendarParams params) {
    return repository.getCareCalendar(
      startDate: params.startDate,
      endDate: params.endDate,
      jenisPerawatan: params.jenisPerawatan,
    );
  }
}

class LogCareActionParams extends Equatable {
  final int userPlantId;
  final String jenisPerawatan;
  final String? catatan;
  final String? localProofPhotoPath;
  final int fallbackIntervalDays;

  const LogCareActionParams({
    required this.userPlantId,
    required this.jenisPerawatan,
    this.catatan,
    this.localProofPhotoPath,
    this.fallbackIntervalDays = 5,
  });

  @override
  List<Object?> get props => [
        userPlantId,
        jenisPerawatan,
        catatan,
        localProofPhotoPath,
        fallbackIntervalDays,
      ];
}

class LogCareAction implements UseCase<CareLogResultEntity, LogCareActionParams> {
  final CareRepository repository;
  LogCareAction(this.repository);

  @override
  Future<Either<Failure, CareLogResultEntity>> call(LogCareActionParams params) {
    return repository.logCareAction(
      userPlantId: params.userPlantId,
      jenisPerawatan: params.jenisPerawatan,
      catatan: params.catatan,
      localProofPhotoPath: params.localProofPhotoPath,
      fallbackIntervalDays: params.fallbackIntervalDays,
    );
  }
}
