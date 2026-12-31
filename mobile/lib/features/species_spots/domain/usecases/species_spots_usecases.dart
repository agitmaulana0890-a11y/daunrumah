import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/house_spot_entity.dart';
import '../entities/species_entity.dart';
import '../repositories/species_spots_repository.dart';

class GetSpeciesParams extends Equatable {
  final String? query;
  final String? lightLevel;
  final String? difficulty;
  final bool? petSafe;

  const GetSpeciesParams({
    this.query,
    this.lightLevel,
    this.difficulty,
    this.petSafe,
  });

  @override
  List<Object?> get props => [query, lightLevel, difficulty, petSafe];
}

class GetSpeciesList implements UseCase<SpeciesQueryResult, GetSpeciesParams> {
  final SpeciesSpotsRepository repository;
  GetSpeciesList(this.repository);

  @override
  Future<Either<Failure, SpeciesQueryResult>> call(GetSpeciesParams params) {
    return repository.getSpecies(
      query: params.query,
      lightLevel: params.lightLevel,
      difficulty: params.difficulty,
      petSafe: params.petSafe,
    );
  }
}

class GenerateSpeciesProfile implements UseCase<SpeciesEntity, String> {
  final SpeciesSpotsRepository repository;
  GenerateSpeciesProfile(this.repository);

  @override
  Future<Either<Failure, SpeciesEntity>> call(String namaTanaman) {
    return repository.generateSpeciesProfile(namaTanaman);
  }
}

class GetHouseSpots implements UseCase<List<HouseSpotEntity>, NoParams> {
  final SpeciesSpotsRepository repository;
  GetHouseSpots(this.repository);

  @override
  Future<Either<Failure, List<HouseSpotEntity>>> call(NoParams params) {
    return repository.getHouseSpots();
  }
}

class CreateHouseSpotParams extends Equatable {
  final String namaLokasi;
  final String tingkatCahaya;
  final bool isSemiOutdoor;

  const CreateHouseSpotParams({
    required this.namaLokasi,
    required this.tingkatCahaya,
    required this.isSemiOutdoor,
  });

  @override
  List<Object?> get props => [namaLokasi, tingkatCahaya, isSemiOutdoor];
}

class CreateHouseSpot implements UseCase<HouseSpotEntity, CreateHouseSpotParams> {
  final SpeciesSpotsRepository repository;
  CreateHouseSpot(this.repository);

  @override
  Future<Either<Failure, HouseSpotEntity>> call(CreateHouseSpotParams params) {
    return repository.createHouseSpot(
      namaLokasi: params.namaLokasi,
      tingkatCahaya: params.tingkatCahaya,
      isSemiOutdoor: params.isSemiOutdoor,
    );
  }
}

class DeleteHouseSpot implements UseCase<void, int> {
  final SpeciesSpotsRepository repository;
  DeleteHouseSpot(this.repository);

  @override
  Future<Either<Failure, void>> call(int spotId) {
    return repository.deleteHouseSpot(spotId);
  }
}
