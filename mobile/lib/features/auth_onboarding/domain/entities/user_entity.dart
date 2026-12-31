import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final int id;
  final String firebaseUid, nama, email, role;
  final String? kota;
  final double? latitude, longitude;
  final int plantCount;

  const UserEntity({
    required this.id,
    required this.firebaseUid,
    required this.nama,
    required this.email,
    required this.role,
    this.kota,
    this.latitude,
    this.longitude,
    this.plantCount = 0,
  });

  bool get isNursery => role == 'nursery';
  bool get isCustomer => role == 'customer';

  @override
  List<Object?> get props => [id, firebaseUid, role, plantCount];
}

class RegisterParams extends Equatable {
  final String nama, email, role;
  final String? password; // null jika akun Firebase sudah ada (Google)
  final String kota;
  final double latitude, longitude;
  final String? namaNursery, alamatLengkap, noKontak;

  const RegisterParams({
    required this.nama,
    required this.email,
    required this.role,
    required this.kota,
    required this.latitude,
    required this.longitude,
    this.password,
    this.namaNursery,
    this.alamatLengkap,
    this.noKontak,
  });

  @override
  List<Object?> get props => [nama, email, role, kota];
}
