import 'package:equatable/equatable.dart';

class NurseryEntity extends Equatable {
  final int id;
  final int userId;
  final String namaNursery;
  final String kota;
  final String alamatLengkap;
  final String noKontak;
  final double rating;

  const NurseryEntity({
    required this.id,
    required this.userId,
    required this.namaNursery,
    required this.kota,
    required this.alamatLengkap,
    required this.noKontak,
    this.rating = 5.0,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        namaNursery,
        kota,
        alamatLengkap,
        noKontak,
        rating,
      ];
}

class UserEntity extends Equatable {
  final int id;
  final String firebaseUid;
  final String nama;
  final String email;
  final String role; // 'customer' | 'nursery'
  final String? kota;
  final double? latitude;
  final double? longitude;
  final NurseryEntity? nursery;

  const UserEntity({
    required this.id,
    required this.firebaseUid,
    required this.nama,
    required this.email,
    required this.role,
    this.kota,
    this.latitude,
    this.longitude,
    this.nursery,
  });

  bool get isNursery => role == 'nursery';
  bool get isCustomer => role == 'customer';

  @override
  List<Object?> get props => [
        id,
        firebaseUid,
        nama,
        email,
        role,
        kota,
        latitude,
        longitude,
        nursery,
      ];
}

class NurseryRegistrationParams extends Equatable {
  final String namaNursery;
  final String kota;
  final String alamatLengkap;
  final String noKontak;

  const NurseryRegistrationParams({
    required this.namaNursery,
    required this.kota,
    required this.alamatLengkap,
    required this.noKontak,
  });

  Map<String, dynamic> toJson() => {
        'nama_nursery': namaNursery,
        'kota': kota,
        'alamat_lengkap': alamatLengkap,
        'no_kontak': noKontak,
      };

  @override
  List<Object?> get props => [namaNursery, kota, alamatLengkap, noKontak];
}

class OnboardingRecommendationEntity extends Equatable {
  final String estimasiCahaya;
  final String analisisRuangan;
  final List<Map<String, dynamic>> recommendedSpecies;
  final List<Map<String, dynamic>> availableListings;

  const OnboardingRecommendationEntity({
    required this.estimasiCahaya,
    required this.analisisRuangan,
    required this.recommendedSpecies,
    required this.availableListings,
  });

  @override
  List<Object?> get props => [
        estimasiCahaya,
        analisisRuangan,
        recommendedSpecies,
        availableListings,
      ];
}
