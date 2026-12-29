import '../../domain/entities/house_spot_entity.dart';

class HouseSpotModel extends HouseSpotEntity {
  const HouseSpotModel({
    required super.id,
    required super.userId,
    required super.namaLokasi,
    required super.tingkatCahaya,
    required super.isSemiOutdoor,
    super.totalTanaman,
  });

  factory HouseSpotModel.fromJson(Map<String, dynamic> json) {
    return HouseSpotModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      namaLokasi: (json['nama_lokasi'] as String?) ?? '',
      tingkatCahaya: (json['tingkat_cahaya'] as String?) ?? 'cahaya_tidak_langsung',
      isSemiOutdoor: json['is_semi_outdoor'] == true || json['is_semi_outdoor'] == 1,
      totalTanaman: (json['total_tanaman'] as num?)?.toInt() ?? 0,
    );
  }
}
