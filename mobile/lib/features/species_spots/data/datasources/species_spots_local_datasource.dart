import '../../../../core/database/sqlite_helper.dart';
import '../models/species_model.dart';

abstract class SpeciesSpotsLocalDataSource {
  Future<void> cacheSpecies(List<SpeciesModel> species);

  Future<List<SpeciesModel>> getCachedSpecies({
    String? query,
    String? lightLevel,
    String? difficulty,
    bool? petSafe,
  });
}

class SpeciesSpotsLocalDataSourceImpl implements SpeciesSpotsLocalDataSource {
  final SqliteHelper _sqliteHelper;

  SpeciesSpotsLocalDataSourceImpl({required this._sqliteHelper});

  @override
  Future<void> cacheSpecies(List<SpeciesModel> species) async {
    await _sqliteHelper.cacheSpecies(species.map((s) => s.toJson()).toList());
  }

  @override
  Future<List<SpeciesModel>> getCachedSpecies({
    String? query,
    String? lightLevel,
    String? difficulty,
    bool? petSafe,
  }) async {
    final rawRows = await _sqliteHelper.getCachedSpecies(
      query: query,
      lightLevel: lightLevel,
      petSafe: petSafe,
    );

    var models = rawRows.map(SpeciesModel.fromJson).toList();
    if (difficulty != null && difficulty.isNotEmpty) {
      models = models.where((s) => s.tingkatKesulitan == difficulty).toList();
    }
    return models;
  }
}
