import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '../../domain/entities/house_spot_entity.dart';
import '../../domain/usecases/species_spots_usecases.dart';

// -----------------------------------------------------------------------------
// Events
// -----------------------------------------------------------------------------

abstract class SpotsEvent extends Equatable {
  const SpotsEvent();

  @override
  List<Object?> get props => [];
}

class SpotsLoadRequested extends SpotsEvent {
  const SpotsLoadRequested();
}

class SpotCreateRequested extends SpotsEvent {
  final String namaLokasi;
  final String tingkatCahaya;
  final bool isSemiOutdoor;

  const SpotCreateRequested({
    required this.namaLokasi,
    required this.tingkatCahaya,
    required this.isSemiOutdoor,
  });

  @override
  List<Object?> get props => [namaLokasi, tingkatCahaya, isSemiOutdoor];
}

class SpotDeleteRequested extends SpotsEvent {
  final int spotId;

  const SpotDeleteRequested(this.spotId);

  @override
  List<Object?> get props => [spotId];
}

// -----------------------------------------------------------------------------
// States
// -----------------------------------------------------------------------------

abstract class SpotsState extends Equatable {
  const SpotsState();

  @override
  List<Object?> get props => [];
}

class SpotsInitial extends SpotsState {
  const SpotsInitial();
}

class SpotsLoading extends SpotsState {
  const SpotsLoading();
}

class SpotsLoaded extends SpotsState {
  final List<HouseSpotEntity> spots;
  final String? feedbackMessage;

  const SpotsLoaded(this.spots, {this.feedbackMessage});

  @override
  List<Object?> get props => [spots, feedbackMessage];
}

class SpotsError extends SpotsState {
  final String message;

  const SpotsError(this.message);

  @override
  List<Object?> get props => [message];
}

// -----------------------------------------------------------------------------
// BLoC
// -----------------------------------------------------------------------------

class SpotsBloc extends Bloc<SpotsEvent, SpotsState> {
  final GetHouseSpots _getHouseSpots;
  final CreateHouseSpot _createHouseSpot;
  final DeleteHouseSpot _deleteHouseSpot;

  SpotsBloc({
    required this._getHouseSpots,
    required this._createHouseSpot,
    required this._deleteHouseSpot,
  }) : super(const SpotsInitial()) {
    on<SpotsLoadRequested>(_onLoadSpots);
    on<SpotCreateRequested>(_onCreateSpot);
    on<SpotDeleteRequested>(_onDeleteSpot);
  }

  Future<void> _onLoadSpots(
    SpotsLoadRequested event,
    Emitter<SpotsState> emit,
  ) async {
    emit(const SpotsLoading());
    final res = await _getHouseSpots(const NoParams());
    res.fold(
      (failure) => emit(SpotsError(failure.message)),
      (spots) => emit(SpotsLoaded(spots)),
    );
  }

  Future<void> _onCreateSpot(
    SpotCreateRequested event,
    Emitter<SpotsState> emit,
  ) async {
    final currentSpots = state is SpotsLoaded ? (state as SpotsLoaded).spots : <HouseSpotEntity>[];
    emit(const SpotsLoading());

    final res = await _createHouseSpot(
      CreateHouseSpotParams(
        namaLokasi: event.namaLokasi,
        tingkatCahaya: event.tingkatCahaya,
        isSemiOutdoor: event.isSemiOutdoor,
      ),
    );

    await res.fold(
      (failure) async => emit(SpotsError(failure.message)),
      (created) async {
        final refreshed = await _getHouseSpots(const NoParams());
        refreshed.fold(
          (_) => emit(SpotsLoaded([created, ...currentSpots], feedbackMessage: 'Lokasi ditambahkan.')),
          (list) => emit(SpotsLoaded(list, feedbackMessage: 'Lokasi "${created.namaLokasi}" ditambahkan.')),
        );
      },
    );
  }

  Future<void> _onDeleteSpot(
    SpotDeleteRequested event,
    Emitter<SpotsState> emit,
  ) async {
    final currentSpots = state is SpotsLoaded ? (state as SpotsLoaded).spots : <HouseSpotEntity>[];
    final res = await _deleteHouseSpot(event.spotId);
    res.fold(
      (failure) => emit(SpotsError(failure.message)),
      (_) => emit(
        SpotsLoaded(
          currentSpots.where((s) => s.id != event.spotId).toList(),
          feedbackMessage: 'Lokasi berhasil dihapus.',
        ),
      ),
    );
  }
}
