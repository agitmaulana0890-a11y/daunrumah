import 'package:dio/dio.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/care_entities.dart';
import '../models/care_models.dart';

abstract class CareRemoteDataSource {
  Future<List<CareScheduleModel>> getCareCalendar({
    required DateTime startDate,
    required DateTime endDate,
    String? jenisPerawatan,
  });

  Future<CareLogResultEntity> logCareAction({
    required int userPlantId,
    required String jenisPerawatan,
    String? catatan,
    String? localProofPhotoPath,
  });
}

class CareRemoteDataSourceImpl implements CareRemoteDataSource {
  final DioClient _dioClient;

  CareRemoteDataSourceImpl({required this._dioClient});

  @override
  Future<List<CareScheduleModel>> getCareCalendar({
    required DateTime startDate,
    required DateTime endDate,
    String? jenisPerawatan,
  }) async {
    final df = DateFormat('yyyy-MM-dd');
    final response = await _dioClient.get<Map<String, dynamic>>(
      ApiConstants.careCalendar,
      queryParameters: {
        'start_date': df.format(startDate),
        'end_date': df.format(endDate),
        if (jenisPerawatan != null && jenisPerawatan.isNotEmpty)
          'jenis_perawatan': jenisPerawatan,
      },
    );

    final items = response.data?['data'] as List<dynamic>? ?? const [];
    return items.whereType<Map<String, dynamic>>().map(CareScheduleModel.fromJson).toList();
  }

  @override
  Future<CareLogResultEntity> logCareAction({
    required int userPlantId,
    required String jenisPerawatan,
    String? catatan,
    String? localProofPhotoPath,
  }) async {
    final formMap = <String, dynamic>{
      'user_plant_id': userPlantId.toString(),
      'jenis_perawatan': jenisPerawatan,
      if (catatan != null && catatan.trim().isNotEmpty) 'catatan': catatan.trim(),
    };

    if (localProofPhotoPath != null && localProofPhotoPath.isNotEmpty) {
      formMap['foto_bukti'] = await DioClient.multipartFromPath(localProofPhotoPath);
    }

    final response = await _dioClient.post<Map<String, dynamic>>(
      ApiConstants.careLogs,
      data: FormData.fromMap(formMap),
    );

    final data = response.data?['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const ServerException(message: 'Respons pencatatan perawatan tidak valid.');
    }

    final scheduleJson = (data['schedule'] as Map<String, dynamic>?) ?? {};
    final weatherJson = data['weather_adjustment'] as Map<String, dynamic>?;

    final nextSchedule =
        DateTime.tryParse(scheduleJson['jadwal_berikutnya']?.toString() ?? '') ??
            DateTime.now().add(const Duration(days: 5));

    return CareLogResultEntity(
      userPlantId: userPlantId,
      jenisPerawatan: jenisPerawatan,
      nextSchedule: nextSchedule,
      weatherAdjustment:
          weatherJson != null ? WeatherAdjustmentModel.fromJson(weatherJson) : null,
      isQueuedOffline: false,
    );
  }
}
