import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/ai_scan_entities.dart';
import '../models/ai_scan_models.dart';

abstract class AiScannerRemoteDataSource {
  Future<PlantIdentificationResultModel> identifyPlant(String localPhotoPath);

  Future<LeafDiagnosisResultModel> diagnoseLeaf({
    required String localPhotoPath,
    int? userPlantId,
    bool updatePlantStatus = false,
  });

  Future<List<ScanHistoryItemModel>> getScanHistory();

  Future<String> sharePlantWithFamily(int plantId);

  Future<Map<String, dynamic>> joinPlantByFamilyCode(String familyShareCode);

  Stream<FamilyPlantRealtimeEntity?> watchFamilyPlant(String familyShareCode);
}

class AiScannerRemoteDataSourceImpl implements AiScannerRemoteDataSource {
  final DioClient _dioClient;

  AiScannerRemoteDataSourceImpl({required this._dioClient});

  @override
  Future<PlantIdentificationResultModel> identifyPlant(String localPhotoPath) async {
    final formData = FormData.fromMap({
      'foto': await DioClient.multipartFromPath(localPhotoPath),
    });

    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.aiIdentifyPlant,
      data: formData,
    );

    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ServerException(message: 'Respons identifikasi tanaman AI tidak valid.');
    }
    return PlantIdentificationResultModel.fromJson(data, localPhotoPath);
  }

  @override
  Future<LeafDiagnosisResultModel> diagnoseLeaf({
    required String localPhotoPath,
    int? userPlantId,
    bool updatePlantStatus = false,
  }) async {
    final formData = FormData.fromMap({
      'foto': await DioClient.multipartFromPath(localPhotoPath),
      if (userPlantId != null) 'user_plant_id': userPlantId.toString(),
      'update_plant_status': updatePlantStatus.toString(),
    });

    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.aiDiagnoseLeaf,
      data: formData,
    );

    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ServerException(message: 'Respons diagnosa daun AI tidak valid.');
    }
    return LeafDiagnosisResultModel.fromJson(data, localPhotoPath);
  }

  @override
  Future<List<ScanHistoryItemModel>> getScanHistory() async {
    final response = await _dioClient.get<Map<String, dynamic>>(ApiConstants.aiHistory);
    final items = response.data?['data'] as List<dynamic>? ?? const [];
    return items.whereType<Map<String, dynamic>>().map(ScanHistoryItemModel.fromJson).toList();
  }

  @override
  Future<String> sharePlantWithFamily(int plantId) async {
    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.plantShareFamily(plantId),
    );
    final data = response.data?['data'] as Map<String, dynamic>?;
    final code = data?['family_share_code'] as String?;
    if (code == null || code.isEmpty) {
      throw const ServerException(message: 'Gagal membuat kode berbagi keluarga.');
    }
    return code;
  }

  @override
  Future<Map<String, dynamic>> joinPlantByFamilyCode(String familyShareCode) async {
    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.plantsJoinFamily,
      data: {'family_share_code': familyShareCode.trim().toUpperCase()},
    );
    return (response.data?['data'] as Map<String, dynamic>?) ?? {};
  }

  @override
  Stream<FamilyPlantRealtimeEntity?> watchFamilyPlant(String familyShareCode) {
    if (Firebase.apps.isEmpty || familyShareCode.trim().isEmpty) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('family_plants')
        .doc(familyShareCode.trim().toUpperCase())
        .snapshots()
        .map((snap) {
      if (!snap.exists) return null;
      final data = snap.data();
      if (data == null) return null;

      final lastCare = data['lastCareEvent'] as Map<String, dynamic>?;
      final schedules = data['schedules'] as Map<String, dynamic>?;

      return FamilyPlantRealtimeEntity(
        plantId: (data['plantId'] as num?)?.toInt() ?? 0,
        familyShareCode: (data['familyShareCode'] as String?) ?? familyShareCode,
        ownerName: (data['ownerName'] as String?) ?? '',
        namaPanggilan: (data['namaPanggilan'] as String?) ?? 'Tanaman Keluarga',
        speciesName: (data['speciesName'] as String?) ?? '',
        statusKesehatan: (data['statusKesehatan'] as String?) ?? 'Healthy',
        lastCareType: lastCare?['jenisPerawatan'] as String?,
        lastCareBy: lastCare?['performedByName'] as String?,
        lastCareAt: lastCare?['waktuSelesai'] != null
            ? DateTime.tryParse(lastCare!['waktuSelesai'].toString())
            : null,
        nextWateringAt: schedules?['watering'] != null
            ? DateTime.tryParse(schedules!['watering'].toString())
            : null,
      );
    });
  }
}
