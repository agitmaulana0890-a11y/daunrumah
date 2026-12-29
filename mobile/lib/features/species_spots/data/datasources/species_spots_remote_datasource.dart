import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../models/house_spot_model.dart';
import '../models/species_model.dart';

abstract class SpeciesSpotsRemoteDataSource {
  Future<List<SpeciesModel>> getSpecies({
    String? query,
    String? lightLevel,
    String? difficulty,
    bool? petSafe,
  });

  Future<SpeciesModel> generateSpeciesProfile(String namaTanaman);

  Future<List<HouseSpotModel>> getHouseSpots();

  Future<HouseSpotModel> createHouseSpot({
    required String namaLokasi,
    required String tingkatCahaya,
    required bool isSemiOutdoor,
  });

  Future<void> deleteHouseSpot(int spotId);
}

class SpeciesSpotsRemoteDataSourceImpl implements SpeciesSpotsRemoteDataSource {
  final DioClient _dioClient;

  SpeciesSpotsRemoteDataSourceImpl({required this._dioClient});

  @override
  Future<List<SpeciesModel>> getSpecies({
    String? query,
    String? lightLevel,
    String? difficulty,
    bool? petSafe,
  }) async {
    final params = <String, dynamic>{
      'limit': 100,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (lightLevel != null && lightLevel.isNotEmpty) 'kebutuhan_cahaya': lightLevel,
      if (difficulty != null && difficulty.isNotEmpty) 'tingkat_kesulitan': difficulty,
      if (petSafe != null) 'is_pet_safe': petSafe.toString(),
    };

    final response = await _dioClient.get<Map<String, dynamic>>(
      ApiConstants.species,
      queryParameters: params,
    );

    final list = response.data?['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(SpeciesModel.fromJson)
        .toList();
  }

  @override
  Future<SpeciesModel> generateSpeciesProfile(String namaTanaman) async {
    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.speciesGenerateProfile,
      data: {'nama_tanaman': namaTanaman.trim()},
    );

    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ServerException(message: 'Respons pembuatan profil spesies AI tidak valid.');
    }
    return SpeciesModel.fromJson(data);
  }

  @override
  Future<List<HouseSpotModel>> getHouseSpots() async {
    final response = await _dioClient.get<Map<String, dynamic>>(ApiConstants.spots);
    final list = response.data?['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(HouseSpotModel.fromJson)
        .toList();
  }

  @override
  Future<HouseSpotModel> createHouseSpot({
    required String namaLokasi,
    required String tingkatCahaya,
    required bool isSemiOutdoor,
  }) async {
    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.spots,
      data: {
        'nama_lokasi': namaLokasi.trim(),
        'tingkat_cahaya': tingkatCahaya,
        'is_semi_outdoor': isSemiOutdoor,
      },
    );

    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ServerException(message: 'Respons pembuatan lokasi rumah tidak valid.');
    }
    return HouseSpotModel.fromJson(data);
  }

  @override
  Future<void> deleteHouseSpot(int spotId) async {
    await _dioClient.delete('${ApiConstants.spots}/$spotId');
  }
}
