import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/plant_timeline_entity.dart';
import '../../domain/usecases/plants_usecases.dart';

// -----------------------------------------------------------------------------
// Events
// -----------------------------------------------------------------------------

abstract class PlantDetailEvent extends Equatable {
  const PlantDetailEvent();

  @override
  List<Object?> get props => [];
}

class PlantDetailLoadRequested extends PlantDetailEvent {
  final int plantId;

  const PlantDetailLoadRequested(this.plantId);

  @override
  List<Object?> get props => [plantId];
}

class PlantGrowthPhotoUploadRequested extends PlantDetailEvent {
  final int userPlantId;
  final String localPhotoPath;
  final String? caption;
  final String statusKesehatan;
  final double? tinggiCm;

  const PlantGrowthPhotoUploadRequested({
    required this.userPlantId,
    required this.localPhotoPath,
    this.caption,
    this.statusKesehatan = 'Healthy',
    this.tinggiCm,
  });

  @override
  List<Object?> get props => [
        userPlantId,
        localPhotoPath,
        caption,
        statusKesehatan,
        tinggiCm,
      ];
}

class PlantShareFamilyRequested extends PlantDetailEvent {
  final int plantId;

  const PlantShareFamilyRequested(this.plantId);

  @override
  List<Object?> get props => [plantId];
}

// -----------------------------------------------------------------------------
// States
// -----------------------------------------------------------------------------

abstract class PlantDetailState extends Equatable {
  const PlantDetailState();

  @override
  List<Object?> get props => [];
}

class PlantDetailInitial extends PlantDetailState {
  const PlantDetailInitial();
}

class PlantDetailLoading extends PlantDetailState {
  const PlantDetailLoading();
}

class PlantDetailLoaded extends PlantDetailState {
  final PlantDetailBundle bundle;
  final bool isUploadingPhoto;
  final String? sharedFamilyCode;
  final String? feedbackMessage;

  const PlantDetailLoaded({
    required this.bundle,
    this.isUploadingPhoto = false,
    this.sharedFamilyCode,
    this.feedbackMessage,
  });

  PlantDetailLoaded copyWith({
    PlantDetailBundle? bundle,
    bool? isUploadingPhoto,
    String? sharedFamilyCode,
    String? feedbackMessage,
  }) {
    return PlantDetailLoaded(
      bundle: bundle ?? this.bundle,
      isUploadingPhoto: isUploadingPhoto ?? this.isUploadingPhoto,
      sharedFamilyCode: sharedFamilyCode ?? this.sharedFamilyCode,
      feedbackMessage: feedbackMessage,
    );
  }

  @override
  List<Object?> get props => [bundle, isUploadingPhoto, sharedFamilyCode, feedbackMessage];
}

class PlantDetailError extends PlantDetailState {
  final String message;

  const PlantDetailError(this.message);

  @override
  List<Object?> get props => [message];
}

// -----------------------------------------------------------------------------
// BLoC
// -----------------------------------------------------------------------------

class PlantDetailBloc extends Bloc<PlantDetailEvent, PlantDetailState> {
  final GetPlantTimeline _getPlantTimeline;
  final UploadGrowthPhoto _uploadGrowthPhoto;
  final SharePlantWithFamily _sharePlantWithFamily;

  PlantDetailBloc({
    required this._getPlantTimeline,
    required this._uploadGrowthPhoto,
    required this._sharePlantWithFamily,
  }) : super(const PlantDetailInitial()) {
    on<PlantDetailLoadRequested>(_onLoadDetail);
    on<PlantGrowthPhotoUploadRequested>(_onUploadGrowthPhoto);
    on<PlantShareFamilyRequested>(_onShareFamily);
  }

  Future<void> _onLoadDetail(
    PlantDetailLoadRequested event,
    Emitter<PlantDetailState> emit,
  ) async {
    emit(const PlantDetailLoading());
    final res = await _getPlantTimeline(event.plantId);
    res.fold(
      (failure) => emit(PlantDetailError(failure.message)),
      (bundle) => emit(PlantDetailLoaded(bundle: bundle)),
    );
  }

  Future<void> _onUploadGrowthPhoto(
    PlantGrowthPhotoUploadRequested event,
    Emitter<PlantDetailState> emit,
  ) async {
    final current = state;
    if (current is! PlantDetailLoaded) return;

    emit(current.copyWith(isUploadingPhoto: true));

    final res = await _uploadGrowthPhoto(
      UploadGrowthPhotoParams(
        userPlantId: event.userPlantId,
        localPhotoPath: event.localPhotoPath,
        caption: event.caption,
        statusKesehatan: event.statusKesehatan,
        tinggiCm: event.tinggiCm,
      ),
    );

    res.fold(
      (failure) => emit(
        current.copyWith(
          isUploadingPhoto: false,
          feedbackMessage: failure.message,
        ),
      ),
      (newEvent) {
        final updatedTimeline = [newEvent, ...current.bundle.timeline];
        final updatedBundle = PlantDetailBundle(
          plantId: current.bundle.plantId,
          namaPanggilan: current.bundle.namaPanggilan,
          speciesNamaUmum: current.bundle.speciesNamaUmum,
          speciesNamaLatin: current.bundle.speciesNamaLatin,
          statusKesehatan: event.statusKesehatan,
          tanggalAdopsi: current.bundle.tanggalAdopsi,
          beforePhoto: current.bundle.beforePhoto ?? newEvent,
          afterPhoto: newEvent,
          timeline: updatedTimeline,
        );

        emit(
          current.copyWith(
            bundle: updatedBundle,
            isUploadingPhoto: false,
            feedbackMessage: newEvent.isPendingSync
                ? 'Foto tersimpan lokal & akan otomatis diunggah saat online.'
                : 'Foto pertumbuhan berhasil ditambahkan!',
          ),
        );
      },
    );
  }

  Future<void> _onShareFamily(
    PlantShareFamilyRequested event,
    Emitter<PlantDetailState> emit,
  ) async {
    final current = state;
    if (current is! PlantDetailLoaded) return;

    final res = await _sharePlantWithFamily(event.plantId);
    res.fold(
      (failure) => emit(current.copyWith(feedbackMessage: failure.message)),
      (code) => emit(
        current.copyWith(
          sharedFamilyCode: code,
          feedbackMessage: 'Kode kolaborasi keluarga siap: $code',
        ),
      ),
    );
  }
}
