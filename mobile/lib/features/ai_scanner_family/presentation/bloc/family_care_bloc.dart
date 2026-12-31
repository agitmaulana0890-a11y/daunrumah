import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/ai_scan_entities.dart';
import '../../domain/repositories/ai_scanner_repository.dart';
import '../../domain/usecases/ai_scanner_usecases.dart';

abstract class FamilyCareEvent extends Equatable {
  const FamilyCareEvent();

  @override
  List<Object?> get props => [];
}

class FamilyGenerateCodeRequested extends FamilyCareEvent {
  final int plantId;

  const FamilyGenerateCodeRequested(this.plantId);

  @override
  List<Object?> get props => [plantId];
}

class FamilyJoinCodeSubmitted extends FamilyCareEvent {
  final String code;

  const FamilyJoinCodeSubmitted(this.code);

  @override
  List<Object?> get props => [code];
}

class FamilyStreamWatchRequested extends FamilyCareEvent {
  final String code;

  const FamilyStreamWatchRequested(this.code);

  @override
  List<Object?> get props => [code];
}

class _FamilyRealtimeUpdated extends FamilyCareEvent {
  final FamilyPlantRealtimeEntity? realtimePlant;

  const _FamilyRealtimeUpdated(this.realtimePlant);

  @override
  List<Object?> get props => [realtimePlant];
}

class FamilyCareState extends Equatable {
  final bool isLoading;
  final String? activeShareCode;
  final FamilyPlantRealtimeEntity? realtimePlant;
  final String? feedbackMessage;
  final String? errorMessage;
  final bool joinedSuccess;

  const FamilyCareState({
    this.isLoading = false,
    this.activeShareCode,
    this.realtimePlant,
    this.feedbackMessage,
    this.errorMessage,
    this.joinedSuccess = false,
  });

  FamilyCareState copyWith({
    bool? isLoading,
    String? activeShareCode,
    FamilyPlantRealtimeEntity? realtimePlant,
    String? feedbackMessage,
    String? errorMessage,
    bool? joinedSuccess,
  }) {
    return FamilyCareState(
      isLoading: isLoading ?? this.isLoading,
      activeShareCode: activeShareCode ?? this.activeShareCode,
      realtimePlant: realtimePlant ?? this.realtimePlant,
      feedbackMessage: feedbackMessage,
      errorMessage: errorMessage,
      joinedSuccess: joinedSuccess ?? false,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        activeShareCode,
        realtimePlant,
        feedbackMessage,
        errorMessage,
        joinedSuccess,
      ];
}

class FamilyCareBloc extends Bloc<FamilyCareEvent, FamilyCareState> {
  final GenerateFamilyShareCode _generateCode;
  final JoinFamilyPlantByCode _joinCode;
  final AiScannerRepository _repository;
  StreamSubscription<FamilyPlantRealtimeEntity?>? _streamSub;

  FamilyCareBloc({
    required this._generateCode,
    required this._joinCode,
    required this._repository,
  }) : super(const FamilyCareState()) {
    on<FamilyGenerateCodeRequested>(_onGenerate);
    on<FamilyJoinCodeSubmitted>(_onJoin);
    on<FamilyStreamWatchRequested>(_onWatchStream);
    on<_FamilyRealtimeUpdated>(_onRealtimeUpdated);
  }

  Future<void> _onGenerate(
    FamilyGenerateCodeRequested event,
    Emitter<FamilyCareState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    final res = await _generateCode(event.plantId);
    res.fold(
      (failure) => emit(state.copyWith(isLoading: false, errorMessage: failure.message)),
      (code) {
        emit(
          state.copyWith(
            isLoading: false,
            activeShareCode: code,
            feedbackMessage: 'Kode berbagi siap: $code',
          ),
        );
        add(FamilyStreamWatchRequested(code));
      },
    );
  }

  Future<void> _onJoin(
    FamilyJoinCodeSubmitted event,
    Emitter<FamilyCareState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    final res = await _joinCode(event.code);
    res.fold(
      (failure) => emit(state.copyWith(isLoading: false, errorMessage: failure.message)),
      (data) {
        final code = (data['family_share_code'] as String?) ?? event.code.trim().toUpperCase();
        final plantName = (data['nama_panggilan'] as String?) ?? 'Tanaman';
        emit(
          state.copyWith(
            isLoading: false,
            activeShareCode: code,
            joinedSuccess: true,
            feedbackMessage: 'Berhasil bergabung merawat "$plantName"!',
          ),
        );
        add(FamilyStreamWatchRequested(code));
      },
    );
  }

  Future<void> _onWatchStream(
    FamilyStreamWatchRequested event,
    Emitter<FamilyCareState> emit,
  ) async {
    await _streamSub?.cancel();
    _streamSub = _repository.watchFamilyPlant(event.code).listen(
      (entity) => add(_FamilyRealtimeUpdated(entity)),
    );
  }

  void _onRealtimeUpdated(
    _FamilyRealtimeUpdated event,
    Emitter<FamilyCareState> emit,
  ) {
    emit(state.copyWith(realtimePlant: event.realtimePlant));
  }

  @override
  Future<void> close() {
    _streamSub?.cancel();
    return super.close();
  }
}
