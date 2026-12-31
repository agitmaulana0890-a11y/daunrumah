import '../../../../core/utils/json_utils.dart';
import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.id,
    required super.firebaseUid,
    required super.nama,
    required super.email,
    required super.role,
    super.kota,
    super.latitude,
    super.longitude,
    super.plantCount,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: toInt(j['id']),
        firebaseUid: j['firebase_uid'] ?? '',
        nama: j['nama'] ?? '',
        email: j['email'] ?? '',
        role: j['role'] ?? 'customer',
        kota: j['kota'],
        latitude: j['latitude'] == null ? null : toDouble(j['latitude']),
        longitude: j['longitude'] == null ? null : toDouble(j['longitude']),
        plantCount: toInt(j['plant_count']),
      );
}
