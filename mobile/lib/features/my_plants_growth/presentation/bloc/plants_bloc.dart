import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecases/usecase.dart';
import '../../../../core/widgets/recent_photos_strip.dart';
import '../../domain/entities/user_plant_entity.dart';
import '../../domain/usecases/plants_usecases.dart';

// -----------------------------------------------------------------------------
// Events
// -----------------------------------------------------------------------------

abstract class PlantsEvent extends Equatable {
  const PlantsEvent();

  @override
  List<Object?> get props => [];
}

class PlantsHomeLoadRequested extends PlantsEvent {
  const PlantsHomeLoadRequested();
}

class PlantCreateRequested extends PlantsEvent {
  final int speciesId;
  final int? spotId;
  final String namaPanggilan;
  final String? tanggalAdopsi;
  final String statusKesehatan;
  final String? caption;
  final double? tinggiCm;
  final String? localPhotoPath;

  const PlantCreateRequested({
    required this.speciesId,
    this.spotId,
    required this.namaPanggilan,
    this.tanggalAdopsi,
    this.statusKesehatan = 'Healthy',
    this.caption,
    this.tinggiCm,
    this.localPhotoPath,
  });

  @override
  List<Object?> get props => [
        speciesId,
        spotId,
        namaPanggilan,
        tanggalAdopsi,
        statusKesehatan,
        caption,
        tinggiCm,
        localPhotoPath,
      ];
}

class PlantWaterScheduleUpdated extends PlantsEvent {
  final int userPlantId;
  final DateTime nextWatering;

  const PlantWaterScheduleUpdated({
    required this.userPlantId,
    required this.nextWatering,
  });

  @override
  List<Object?> get props => [userPlantId, nextWatering];
}

// -----------------------------------------------------------------------------
// States
// -----------------------------------------------------------------------------

abstract class PlantsState extends Equatable {
  const PlantsState();

  @override
  List<Object?> get props => [];
}

class PlantsInitial extends PlantsState {
  const PlantsInitial();
}

class PlantsLoading extends PlantsState {
  const PlantsLoading();
}

class PlantsLoaded extends PlantsState {
  final List<UserPlantEntity> plants;
  final List<RecentPhotoItem> recentPhotos;
  final bool isFromCache;

  const PlantsLoaded({
    required this.plants,
    required this.recentPhotos,
    this.isFromCache = false,
  });

  @override
  List<Object?> get props => [plants, recentPhotos, isFromCache];
}

class PlantCreatedSuccess extends PlantsState {
  final UserPlantEntity plant;

  const PlantCreatedSuccess(this.plant);

  @override
  List<Object?> get props => [plant];
}

class PlantsError extends PlantsState {
  final String message;

  const PlantsError(this.message);

  @override
  List<Object?> get props => [message];
}

// -----------------------------------------------------------------------------
// BLoC
// -----------------------------------------------------------------------------

class PlantsBloc extends Bloc<PlantsEvent, PlantsState> {
  final GetMyPlantsAndRecentPhotos _getMyPlantsAndRecentPhotos;
  final CreateUserPlant _createUserPlant;

  PlantsBloc({
    required this._getMyPlantsAndRecentPhotos,
    required this._createUserPlant,
  }) : super(const PlantsInitial()) {
    on<PlantsHomeLoadRequested>(_onLoadHome);
    on<PlantCreateRequested>(_onCreatePlant);
    on<PlantWaterScheduleUpdated>(_onWaterScheduleUpdated);
  }

  Future<void> _onLoadHome(
    PlantsHomeLoadRequested event,
    Emitter<PlantsState> emit,
  ) async {
    emit(const PlantsLoading());
    final res = await _getMyPlantsAndRecentPhotos(const NoParams());
    res.fold(
      (failure) => emit(PlantsError(failure.message)),
      (data) => emit(
        PlantsLoaded(
          plants: data.plants,
          recentPhotos: data.recentPhotos,
          isFromCache: data.isFromCache,
        ),
      ),
    );
  }

  Future<void> _onCreatePlant(
    PlantCreateRequested event,
    Emitter<PlantsState> emit,
  ) async {
    emit(const PlantsLoading());
    final res = await _createUserPlant(
      CreatePlantParams(
        speciesId: event.speciesId,
        spotId: event.spotId,
        namaPanggilan: event.namaPanggilan,
        tanggalAdopsi: event.tanggalAdopsi,
        statusKesehatan: event.statusKesehatan,
        caption: event.caption,
        tinggiCm: event.tinggiCm,
        localPhotoPath: event.localPhotoPath,
      ),
    );

    res.fold(
      (failure) => emit(PlantsError(failure.message)),
      (plant) => emit(PlantCreatedSuccess(plant)),
    );
  }

  void _onWaterScheduleUpdated(
    PlantWaterScheduleUpdated event,
    Emitter<PlantsState> emit,
  ) {
    final current = state;
    if (current is! PlantsLoaded) return;

    final updatedList = current.plants.map((plant) {
      if (plant.id != event.userPlantId) return plant;
      return plant.copyWith(jadwalSiramTerdekat: event.nextWatering);
    }).toList();

    emit(
      PlantsLoaded(
        plants: updatedList,
        recentPhotos: current.recentPhotos,
        isFromCache: current.isFromCache,
      ),
    );
  }
}
