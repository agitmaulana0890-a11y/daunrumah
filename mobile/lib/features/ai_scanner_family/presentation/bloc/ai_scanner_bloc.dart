import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/ai_scan_entities.dart';
import '../../domain/usecases/ai_scanner_usecases.dart';

// -----------------------------------------------------------------------------
// Events
// -----------------------------------------------------------------------------

abstract class AiScannerEvent extends Equatable {
  const AiScannerEvent();

  @override
  List<Object?> get props => [];
}

class AiIdentifySubmitted extends AiScannerEvent {
  final String localPhotoPath;

  const AiIdentifySubmitted(this.localPhotoPath);

  @override
  List<Object?> get props => [localPhotoPath];
}

class AiDiagnoseSubmitted extends AiScannerEvent {
  final String localPhotoPath;
  final int? userPlantId;
  final bool updatePlantStatus;

  const AiDiagnoseSubmitted({
    required this.localPhotoPath,
    this.userPlantId,
    this.updatePlantStatus = false,
  });

  @override
  List<Object?> get props => [localPhotoPath, userPlantId, updatePlantStatus];
}

class AiScanReset extends AiScannerEvent {
  const AiScanReset();
}

// -----------------------------------------------------------------------------
// States
// -----------------------------------------------------------------------------

abstract class AiScannerState extends Equatable {
  const AiScannerState();

  @override
  List<Object?> get props => [];
}

class AiScannerInitial extends AiScannerState {
  const AiScannerInitial();
}

class AiScannerProcessing extends AiScannerState {
  final String message;

  const AiScannerProcessing(this.message);

  @override
  List<Object?> get props => [message];
}

class AiIdentifySuccess extends AiScannerState {
  final PlantIdentificationResultEntity result;

  const AiIdentifySuccess(this.result);

  @override
  List<Object?> get props => [result];
}

class AiDiagnoseSuccess extends AiScannerState {
  final LeafDiagnosisResultEntity result;

  const AiDiagnoseSuccess(this.result);

  @override
  List<Object?> get props => [result];
}

class AiScannerError extends AiScannerState {
  final String message;

  const AiScannerError(this.message);

  @override
  List<Object?> get props => [message];
}

// -----------------------------------------------------------------------------
// BLoC
// -----------------------------------------------------------------------------

class AiScannerBloc extends Bloc<AiScannerEvent, AiScannerState> {
  final IdentifyPlantByPhoto _identifyPlantByPhoto;
  final DiagnoseLeafByPhoto _diagnoseLeafByPhoto;

  AiScannerBloc({
    required this._identifyPlantByPhoto,
    required this._diagnoseLeafByPhoto,
  }) : super(const AiScannerInitial()) {
    on<AiIdentifySubmitted>(_onIdentify);
    on<AiDiagnoseSubmitted>(_onDiagnose);
    on<AiScanReset>((_, emit) => emit(const AiScannerInitial()));
  }

  Future<void> _onIdentify(
    AiIdentifySubmitted event,
    Emitter<AiScannerState> emit,
  ) async {
    emit(const AiScannerProcessing('Gemini Vision sedang mengenali tanaman...'));
    final res = await _identifyPlantByPhoto(event.localPhotoPath);
    res.fold(
      (failure) => emit(AiScannerError(failure.message)),
      (data) => emit(AiIdentifySuccess(data)),
    );
  }

  Future<void> _onDiagnose(
    AiDiagnoseSubmitted event,
    Emitter<AiScannerState> emit,
  ) async {
    emit(const AiScannerProcessing('Gemini Vision sedang mendiagnosa kondisi daun...'));
    final res = await _diagnoseLeafByPhoto(
      DiagnoseLeafParams(
        localPhotoPath: event.localPhotoPath,
        userPlantId: event.userPlantId,
        updatePlantStatus: event.updatePlantStatus,
      ),
    );
    res.fold(
      (failure) => emit(AiScannerError(failure.message)),
      (data) => emit(AiDiagnoseSuccess(data)),
    );
  }
}
