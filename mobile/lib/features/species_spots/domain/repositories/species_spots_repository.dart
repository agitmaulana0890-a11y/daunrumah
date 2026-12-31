import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/house_spot_entity.dart';
import '../entities/species_entity.dart';

abstract class SpeciesSpotsRepository {
  Future<Either<Failure, SpeciesQueryResult>> getSpecies({
    String? query,
    String? lightLevel,
    String? difficulty,
    bool? petSafe,
  });

  Future<Either<Failure, SpeciesEntity>> generateSpeciesProfile(String namaTanaman);

  Future<Either<Failure, List<HouseSpotEntity>>> getHouseSpots();

  Future<Either<Failure, HouseSpotEntity>> createHouseSpot({
    required String namaLokasi,
    required String tingkatCahaya,
    required bool isSemiOutdoor,
  });

  Future<Either<Failure, void>> deleteHouseSpot(int spotId);
}
