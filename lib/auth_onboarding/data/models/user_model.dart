import '../../domain/entities/user_entity.dart';

class NurseryModel extends NurseryEntity {
  const NurseryModel({
    required super.id,
    required super.userId,
    required super.namaNursery,
    required super.kota,
    required super.alamatLengkap,
    required super.noKontak,
    super.rating,
  });

  factory NurseryModel.fromJson(Map<String, dynamic> json) {
    return NurseryModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      namaNursery: (json['nama_nursery'] as String?) ?? '',
      kota: (json['kota'] as String?) ?? '',
      alamatLengkap: (json['alamat_lengkap'] as String?) ?? '',
      noKontak: (json['no_kontak'] as String?) ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'nama_nursery': namaNursery,
        'kota': kota,
        'alamat_lengkap': alamatLengkap,
        'no_kontak': noKontak,
        'rating': rating,
      };
}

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
    super.nursery,
  });

  factory UserModel.fromSyncResponse(Map<String, dynamic> data) {
    final userJson = (data['user'] is Map<String, dynamic>)
        ? data['user'] as Map<String, dynamic>
        : data;
    final nurseryJson = data['nursery'] as Map<String, dynamic>?;

    return UserModel(
      id: (userJson['id'] as num).toInt(),
      firebaseUid: (userJson['firebase_uid'] as String?) ?? '',
      nama: (userJson['nama'] as String?) ?? '',
      email: (userJson['email'] as String?) ?? '',
      role: (userJson['role'] as String?) ?? 'customer',
      kota: userJson['kota'] as String?,
      latitude: (userJson['latitude'] as num?)?.toDouble(),
      longitude: (userJson['longitude'] as num?)?.toDouble(),
      nursery: nurseryJson != null ? NurseryModel.fromJson(nurseryJson) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'user': {
          'id': id,
          'firebase_uid': firebaseUid,
          'nama': nama,
          'email': email,
          'role': role,
          'kota': kota,
          'latitude': latitude,
          'longitude': longitude,
        },
        if (nursery != null && nursery is NurseryModel)
          'nursery': (nursery as NurseryModel).toJson(),
      };
}

class OnboardingRecommendationModel extends OnboardingRecommendationEntity {
  const OnboardingRecommendationModel({
    required super.estimasiCahaya,
    required super.analisisRuangan,
    required super.recommendedSpecies,
    required super.availableListings,
  });

  factory OnboardingRecommendationModel.fromJson(Map<String, dynamic> data) {
    final aiAnalysis = (data['ai_analysis'] as Map<String, dynamic>?) ?? {};
    final speciesList = (data['recommended_catalog_species'] as List<dynamic>?) ?? const [];
    final listings = (data['available_nursery_seedlings'] as List<dynamic>?) ?? const [];

    return OnboardingRecommendationModel(
      estimasiCahaya: (aiAnalysis['estimasi_cahaya'] as String?) ?? 'cahaya_tidak_langsung',
      analisisRuangan: (aiAnalysis['analisis_ruangan'] as String?) ?? '',
      recommendedSpecies: speciesList.whereType<Map<String, dynamic>>().toList(),
      availableListings: listings.whereType<Map<String, dynamic>>().toList(),
    );
  }
}
