import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/care_entities.dart';
import '../../domain/usecases/care_usecases.dart';

// -----------------------------------------------------------------------------
// Events
// -----------------------------------------------------------------------------

abstract class CareLogEvent extends Equatable {
  const CareLogEvent();

  @override
  List<Object?> get props => [];
}

class CareLogSubmitted extends CareLogEvent {
  final int userPlantId;
  final String jenisPerawatan;
  final String? catatan;
  final String? localProofPhotoPath;
  final int fallbackIntervalDays;

  const CareLogSubmitted({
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

// -----------------------------------------------------------------------------
// States
// -----------------------------------------------------------------------------

abstract class CareLogState extends Equatable {
  const CareLogState();

  @override
  List<Object?> get props => [];
}

class CareLogInitial extends CareLogState {
  const CareLogInitial();
}

class CareLogSubmitting extends CareLogState {
  final int userPlantId;
  final String jenisPerawatan;

  const CareLogSubmitting({
    required this.userPlantId,
    required this.jenisPerawatan,
  });

  @override
  List<Object?> get props => [userPlantId, jenisPerawatan];
}

class CareLogSuccess extends CareLogState {
  final CareLogResultEntity result;

  const CareLogSuccess(this.result);

  @override
  List<Object?> get props => [result];
}

class CareLogError extends CareLogState {
  final String message;

  const CareLogError(this.message);

  @override
  List<Object?> get props => [message];
}

// -----------------------------------------------------------------------------
// BLoC
// -----------------------------------------------------------------------------

class CareLogBloc extends Bloc<CareLogEvent, CareLogState> {
  final LogCareAction _logCareAction;

  CareLogBloc({required this._logCareAction}) : super(const CareLogInitial()) {
    on<CareLogSubmitted>(_onSubmit);
  }

  Future<void> _onSubmit(
    CareLogSubmitted event,
    Emitter<CareLogState> emit,
  ) async {
    emit(
      CareLogSubmitting(
        userPlantId: event.userPlantId,
        jenisPerawatan: event.jenisPerawatan,
      ),
    );

    try {
      final res = await _logCareAction(
        LogCareActionParams(
          userPlantId: event.userPlantId,
          jenisPerawatan: event.jenisPerawatan,
          catatan: event.catatan,
          localProofPhotoPath: event.localProofPhotoPath,
          fallbackIntervalDays: event.fallbackIntervalDays,
        ),
      );

      res.fold(
        (failure) => emit(CareLogError(failure.message)),
        (data) => emit(CareLogSuccess(data)),
      );
    } catch (e) {
      emit(CareLogError('Gagal mencatat perawatan: $e'));
    }
  }
}
