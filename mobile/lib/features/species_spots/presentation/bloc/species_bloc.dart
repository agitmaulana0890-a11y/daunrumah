import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/species_entity.dart';
import '../../domain/usecases/species_spots_usecases.dart';

// -----------------------------------------------------------------------------
// Events
// -----------------------------------------------------------------------------

abstract class SpeciesEvent extends Equatable {
  const SpeciesEvent();

  @override
  List<Object?> get props => [];
}

class SpeciesLoadRequested extends SpeciesEvent {
  final String? query;
  final String? lightLevel;
  final String? difficulty;
  final bool? petSafe;

  const SpeciesLoadRequested({
    this.query,
    this.lightLevel,
    this.difficulty,
    this.petSafe,
  });

  @override
  List<Object?> get props => [query, lightLevel, difficulty, petSafe];
}

class SpeciesGenerateProfileRequested extends SpeciesEvent {
  final String namaTanaman;

  const SpeciesGenerateProfileRequested(this.namaTanaman);

  @override
  List<Object?> get props => [namaTanaman];
}

class SpeciesResetGeneratedState extends SpeciesEvent {
  const SpeciesResetGeneratedState();
}

// -----------------------------------------------------------------------------
// States
// -----------------------------------------------------------------------------

abstract class SpeciesState extends Equatable {
  const SpeciesState();

  @override
  List<Object?> get props => [];
}

class SpeciesInitial extends SpeciesState {
  const SpeciesInitial();
}

class SpeciesLoading extends SpeciesState {
  final String? message;

  const SpeciesLoading({this.message});

  @override
  List<Object?> get props => [message];
}

class SpeciesLoaded extends SpeciesState {
  final List<SpeciesEntity> species;
  final bool isFromCache;

  const SpeciesLoaded({
    required this.species,
    required this.isFromCache,
  });

  @override
  List<Object?> get props => [species, isFromCache];
}

class SpeciesProfileGenerated extends SpeciesState {
  final SpeciesEntity generatedSpecies;

  const SpeciesProfileGenerated(this.generatedSpecies);

  @override
  List<Object?> get props => [generatedSpecies];
}

class SpeciesError extends SpeciesState {
  final String message;

  const SpeciesError(this.message);

  @override
  List<Object?> get props => [message];
}

// -----------------------------------------------------------------------------
// BLoC
// -----------------------------------------------------------------------------

class SpeciesBloc extends Bloc<SpeciesEvent, SpeciesState> {
  final GetSpeciesList _getSpeciesList;
  final GenerateSpeciesProfile _generateSpeciesProfile;

  SpeciesBloc({
    required this._getSpeciesList,
    required this._generateSpeciesProfile,
  }) : super(const SpeciesInitial()) {
    on<SpeciesLoadRequested>(_onLoadSpecies);
    on<SpeciesGenerateProfileRequested>(_onGenerateProfile);
    on<SpeciesResetGeneratedState>(_onResetGenerated);
  }

  Future<void> _onLoadSpecies(
    SpeciesLoadRequested event,
    Emitter<SpeciesState> emit,
  ) async {
    emit(const SpeciesLoading());
    final result = await _getSpeciesList(
      GetSpeciesParams(
        query: event.query,
        lightLevel: event.lightLevel,
        difficulty: event.difficulty,
        petSafe: event.petSafe,
      ),
    );

    result.fold(
      (failure) => emit(SpeciesError(failure.message)),
      (data) => emit(SpeciesLoaded(species: data.items, isFromCache: data.isFromCache)),
    );
  }

  Future<void> _onGenerateProfile(
    SpeciesGenerateProfileRequested event,
    Emitter<SpeciesState> emit,
  ) async {
    emit(const SpeciesLoading(message: 'Gemini AI sedang menyusun profil perawatan...'));
    final result = await _generateSpeciesProfile(event.namaTanaman);

    result.fold(
      (failure) => emit(SpeciesError(failure.message)),
      (species) => emit(SpeciesProfileGenerated(species)),
    );
  }

  void _onResetGenerated(
    SpeciesResetGeneratedState event,
    Emitter<SpeciesState> emit,
  ) {
    emit(const SpeciesInitial());
  }
}
