import 'package:dio/dio.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/widgets/recent_photos_strip.dart';
import '../models/plant_timeline_model.dart';
import '../models/user_plant_model.dart';

abstract class PlantsRemoteDataSource {
  Future<List<UserPlantModel>> getMyPlants();

  Future<List<RecentPhotoItem>> getRecentPhotos();

  Future<UserPlantModel> createPlant({
    required int speciesId,
    int? spotId,
    required String namaPanggilan,
    String? tanggalAdopsi,
    String statusKesehatan,
    String? caption,
    double? tinggiCm,
    String? localPhotoPath,
  });

  Future<PlantDetailBundleModel> getPlantTimeline(int plantId);

  Future<TimelineEventModel> uploadGrowthPhoto({
    required int userPlantId,
    required String localPhotoPath,
    String? caption,
    String statusKesehatan,
    double? tinggiCm,
  });

  Future<String> sharePlantWithFamily(int plantId);
}

class PlantsRemoteDataSourceImpl implements PlantsRemoteDataSource {
  final DioClient _dioClient;

  PlantsRemoteDataSourceImpl({required this._dioClient});

  @override
  Future<List<UserPlantModel>> getMyPlants() async {
    final response = await _dioClient.get<Map<String, dynamic>>(ApiConstants.plants);
    final items = response.data?['data'] as List<dynamic>? ?? const [];
    return items.whereType<Map<String, dynamic>>().map(UserPlantModel.fromJson).toList();
  }

  @override
  Future<List<RecentPhotoItem>> getRecentPhotos() async {
    final response = await _dioClient.get<Map<String, dynamic>>(ApiConstants.plantsRecentPhotos);
    final items = response.data?['data'] as List<dynamic>? ?? const [];
    return items.whereType<Map<String, dynamic>>().map(RecentPhotoItem.fromJson).toList();
  }

  @override
  Future<UserPlantModel> createPlant({
    required int speciesId,
    int? spotId,
    required String namaPanggilan,
    String? tanggalAdopsi,
    String statusKesehatan = 'Healthy',
    String? caption,
    double? tinggiCm,
    String? localPhotoPath,
  }) async {
    final formMap = <String, dynamic>{
      'species_id': speciesId.toString(),
      'nama_panggilan': namaPanggilan.trim(),
      'status_kesehatan': statusKesehatan,
      if (spotId != null) 'spot_id': spotId.toString(),
      'tanggal_adopsi': ?tanggalAdopsi,
      if (caption != null && caption.trim().isNotEmpty) 'caption': caption.trim(),
      if (tinggiCm != null) 'tinggi_cm': tinggiCm.toString(),
    };

    if (localPhotoPath != null && localPhotoPath.isNotEmpty) {
      formMap['foto'] = await DioClient.multipartFromPath(localPhotoPath);
    }

    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.plants,
      data: FormData.fromMap(formMap),
    );

    final data = response.data?['data'] as Map<String, dynamic>?;
    final plantJson = data?['plant'] as Map<String, dynamic>?;
    if (plantJson == null) {
      throw const ServerException(message: 'Respons penambahan tanaman tidak valid.');
    }
    return UserPlantModel.fromJson(plantJson);
  }

  @override
  Future<PlantDetailBundleModel> getPlantTimeline(int plantId) async {
    final response = await _dioClient.get<Map<String, dynamic>>(
      ApiConstants.plantTimeline(plantId),
    );
    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ServerException(message: 'Data timeline tanaman tidak ditemukan.');
    }
    return PlantDetailBundleModel.fromJson(data);
  }

  @override
  Future<TimelineEventModel> uploadGrowthPhoto({
    required int userPlantId,
    required String localPhotoPath,
    String? caption,
    String statusKesehatan = 'Healthy',
    double? tinggiCm,
  }) async {
    final formMap = <String, dynamic>{
      'foto': await DioClient.multipartFromPath(localPhotoPath),
      'status_kesehatan': statusKesehatan,
      if (caption != null && caption.trim().isNotEmpty) 'caption': caption.trim(),
      if (tinggiCm != null) 'tinggi_cm': tinggiCm.toString(),
    };

    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.plantGrowthPhotos(userPlantId),
      data: FormData.fromMap(formMap),
    );

    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ServerException(message: 'Respons unggah foto pertumbuhan tidak valid.');
    }

    return TimelineEventModel(
      id: (data['id'] as num?)?.toInt() ?? 0,
      eventType: 'growth_photo',
      eventTime: DateTime.tryParse(data['taken_at']?.toString() ?? '') ?? DateTime.now(),
      actorId: (data['uploaded_by_user_id'] as num?)?.toInt() ?? 0,
      actorNama: 'Anda',
      fotoUrl: data['foto_url'] as String?,
      caption: data['caption'] as String?,
      statusKesehatan: data['status_kesehatan'] as String?,
      tinggiCm: (data['tinggi_cm'] as num?)?.toDouble(),
    );
  }

  @override
  Future<String> sharePlantWithFamily(int plantId) async {
    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.plantShareFamily(plantId),
    );
    final data = response.data?['data'] as Map<String, dynamic>?;
    final code = data?['family_share_code'] as String?;
    if (code == null || code.isEmpty) {
      throw const ServerException(message: 'Gagal membuat kode kolaborasi keluarga.');
    }
    return code;
  }
}
