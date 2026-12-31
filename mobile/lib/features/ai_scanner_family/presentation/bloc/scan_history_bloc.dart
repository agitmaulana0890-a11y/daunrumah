import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/ai_scan_entities.dart';
import '../../domain/usecases/ai_scanner_usecases.dart';

abstract class ScanHistoryEvent extends Equatable {
  const ScanHistoryEvent();

  @override
  List<Object?> get props => [];
}

class ScanHistoryLoadRequested extends ScanHistoryEvent {
  const ScanHistoryLoadRequested();
}

abstract class ScanHistoryState extends Equatable {
  const ScanHistoryState();

  @override
  List<Object?> get props => [];
}

class ScanHistoryInitial extends ScanHistoryState {
  const ScanHistoryInitial();
}

class ScanHistoryLoading extends ScanHistoryState {
  const ScanHistoryLoading();
}

class ScanHistoryLoaded extends ScanHistoryState {
  final List<ScanHistoryItemEntity> items;

  const ScanHistoryLoaded(this.items);

  @override
  List<Object?> get props => [items];
}

class ScanHistoryError extends ScanHistoryState {
  final String message;

  const ScanHistoryError(this.message);

  @override
  List<Object?> get props => [message];
}

class ScanHistoryBloc extends Bloc<ScanHistoryEvent, ScanHistoryState> {
  final GetAiScanHistory _getAiScanHistory;

  ScanHistoryBloc({required this._getAiScanHistory}) : super(const ScanHistoryInitial()) {
    on<ScanHistoryLoadRequested>(_onLoad);
  }

  Future<void> _onLoad(
    ScanHistoryLoadRequested event,
    Emitter<ScanHistoryState> emit,
  ) async {
    emit(const ScanHistoryLoading());
    final res = await _getAiScanHistory(const NoParams());
    res.fold(
      (failure) => emit(ScanHistoryError(failure.message)),
      (items) => emit(ScanHistoryLoaded(items)),
    );
  }
}
