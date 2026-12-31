import '../../../../core/database/sqlite_helper.dart';
import '../models/user_plant_model.dart';

abstract class PlantsLocalDataSource {
  Future<void> cacheUserPlants(List<UserPlantModel> plants);
  Future<List<UserPlantModel>> getCachedUserPlants();
  Future<void> updateCachedPlantStatusAndPhoto({
    required int plantId,
    String? localPhotoPath,
    String? statusKesehatan,
    DateTime? nextWateringDate,
  });
}

class PlantsLocalDataSourceImpl implements PlantsLocalDataSource {
  final SqliteHelper _sqliteHelper;

  PlantsLocalDataSourceImpl({required this._sqliteHelper});

  @override
  Future<void> cacheUserPlants(List<UserPlantModel> plants) async {
    await _sqliteHelper.cacheUserPlants(plants.map((p) => p.toJson()).toList());
  }

  @override
  Future<List<UserPlantModel>> getCachedUserPlants() async {
    final rows = await _sqliteHelper.getCachedUserPlants();
    return rows.map(UserPlantModel.fromJson).toList();
  }

  @override
  Future<void> updateCachedPlantStatusAndPhoto({
    required int plantId,
    String? localPhotoPath,
    String? statusKesehatan,
    DateTime? nextWateringDate,
  }) async {
    final existing = await getCachedUserPlants();
    final updated = existing.map((plant) {
      if (plant.id != plantId) return plant;
      final copy = plant.copyWith(
        localPhotoPath: localPhotoPath ?? plant.localPhotoPath,
        statusKesehatan: statusKesehatan ?? plant.statusKesehatan,
        jadwalSiramTerdekat: nextWateringDate ?? plant.jadwalSiramTerdekat,
      );
      return UserPlantModel(
        id: copy.id,
        userId: copy.userId,
        speciesId: copy.speciesId,
        spotId: copy.spotId,
        namaPanggilan: copy.namaPanggilan,
        tanggalAdopsi: copy.tanggalAdopsi,
        fotoTerbaruUrl: copy.fotoTerbaruUrl,
        localPhotoPath: copy.localPhotoPath,
        statusKesehatan: copy.statusKesehatan,
        familyShareCode: copy.familyShareCode,
        isOwner: copy.isOwner,
        ownerNama: copy.ownerNama,
        speciesNamaUmum: copy.speciesNamaUmum,
        speciesNamaLatin: copy.speciesNamaLatin,
        kebutuhanCahaya: copy.kebutuhanCahaya,
        isPetSafe: copy.isPetSafe,
        spotNamaLokasi: copy.spotNamaLokasi,
        spotTingkatCahaya: copy.spotTingkatCahaya,
        spotIsSemiOutdoor: copy.spotIsSemiOutdoor,
        jadwalSiramTerdekat: copy.jadwalSiramTerdekat,
      );
    }).toList();

    await cacheUserPlants(updated);
  }
}
