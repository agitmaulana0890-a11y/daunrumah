import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/house_spot_entity.dart';
import '../../domain/entities/species_entity.dart';
import '../../domain/repositories/species_spots_repository.dart';
import '../datasources/species_spots_local_datasource.dart';
import '../datasources/species_spots_remote_datasource.dart';

class SpeciesSpotsRepositoryImpl implements SpeciesSpotsRepository {
  final SpeciesSpotsRemoteDataSource remoteDataSource;
  final SpeciesSpotsLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  SpeciesSpotsRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, SpeciesQueryResult>> getSpecies({
    String? query,
    String? lightLevel,
    String? difficulty,
    bool? petSafe,
  }) async {
    final online = await networkInfo.isConnected;
    if (online) {
      try {
        final remoteList = await remoteDataSource.getSpecies(
          query: query,
          lightLevel: lightLevel,
          difficulty: difficulty,
          petSafe: petSafe,
        );
        // Only overwrite/warm full cache when unfiltered or merge via SQLite replace
        await localDataSource.cacheSpecies(remoteList);
        return Right(SpeciesQueryResult(items: remoteList, isFromCache: false));
      } on NetworkException {
        // Fall through to SQLite cache below
      } on ServerException catch (e) {
        return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
      } catch (e) {
        return Left(ServerFailure(message: e.toString()));
      }
    }

    try {
      final cached = await localDataSource.getCachedSpecies(
        query: query,
        lightLevel: lightLevel,
        difficulty: difficulty,
        petSafe: petSafe,
      );
      return Right(SpeciesQueryResult(items: cached, isFromCache: true));
    } catch (e) {
      return Left(CacheFailure(message: 'Gagal memuat cache spesies lokal: $e'));
    }
  }

  @override
  Future<Either<Failure, SpeciesEntity>> generateSpeciesProfile(String namaTanaman) async {
    if (!await networkInfo.isConnected) {
      return const Left(
        NetworkFailure(message: 'Diperlukan koneksi internet untuk membuat profil tanaman dengan Gemini AI.'),
      );
    }

    try {
      final created = await remoteDataSource.generateSpeciesProfile(namaTanaman);
      await localDataSource.cacheSpecies([created]);
      return Right(created);
    } on NetworkException catch (e) {
      return Left(NetworkFailure(message: e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<HouseSpotEntity>>> getHouseSpots() async {
    try {
      final spots = await remoteDataSource.getHouseSpots();
      return Right(spots);
    } on NetworkException catch (e) {
      return Left(NetworkFailure(message: e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, HouseSpotEntity>> createHouseSpot({
    required String namaLokasi,
    required String tingkatCahaya,
    required bool isSemiOutdoor,
  }) async {
    try {
      final spot = await remoteDataSource.createHouseSpot(
        namaLokasi: namaLokasi,
        tingkatCahaya: tingkatCahaya,
        isSemiOutdoor: isSemiOutdoor,
      );
      return Right(spot);
    } on NetworkException catch (e) {
      return Left(NetworkFailure(message: e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteHouseSpot(int spotId) async {
    try {
      await remoteDataSource.deleteHouseSpot(spotId);
      return const Right(null);
    } on NetworkException catch (e) {
      return Left(NetworkFailure(message: e.message));
    } on ServerException catch (e) {
      return Left(ServerFailure(message: e.message, statusCode: e.statusCode, code: e.code));
    } catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
