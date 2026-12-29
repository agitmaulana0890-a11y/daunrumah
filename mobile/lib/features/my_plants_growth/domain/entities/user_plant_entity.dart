import 'package:equatable/equatable.dart';

class UserPlantEntity extends Equatable {
  final int id;
  final int userId;
  final int speciesId;
  final int? spotId;
  final String namaPanggilan;
  final DateTime tanggalAdopsi;
  final String? fotoTerbaruUrl;
  final String? localPhotoPath;
  final String statusKesehatan; // 'Healthy' | 'Wilting' | 'Pest'
  final String? familyShareCode;
  final bool isOwner;
  final String ownerNama;
  final String speciesNamaUmum;
  final String speciesNamaLatin;
  final String kebutuhanCahaya;
  final bool isPetSafe;
  final String? spotNamaLokasi;
  final String? spotTingkatCahaya;
  final bool spotIsSemiOutdoor;
  final DateTime? jadwalSiramTerdekat;

  const UserPlantEntity({
    required this.id,
    required this.userId,
    required this.speciesId,
    this.spotId,
    required this.namaPanggilan,
    required this.tanggalAdopsi,
    this.fotoTerbaruUrl,
    this.localPhotoPath,
    required this.statusKesehatan,
    this.familyShareCode,
    this.isOwner = true,
    this.ownerNama = '',
    required this.speciesNamaUmum,
    required this.speciesNamaLatin,
    this.kebutuhanCahaya = 'cahaya_tidak_langsung',
    this.isPetSafe = true,
    this.spotNamaLokasi,
    this.spotTingkatCahaya,
    this.spotIsSemiOutdoor = false,
    this.jadwalSiramTerdekat,
  });

  int get daysUntilWatering {
    if (jadwalSiramTerdekat == null) return 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(
      jadwalSiramTerdekat!.year,
      jadwalSiramTerdekat!.month,
      jadwalSiramTerdekat!.day,
    );
    return target.difference(today).inDays;
  }

  double get hydrationLevel {
    if (jadwalSiramTerdekat == null) return 0.75;
    final days = daysUntilWatering;
    if (days <= 0) return 0.14;
    if (days >= 7) return 0.96;
    return (0.2 + (days / 7.0) * 0.75).clamp(0.12, 0.98);
  }

  String get wateringCountdownLabel {
    if (jadwalSiramTerdekat == null) return 'Terjadwal';
    final days = daysUntilWatering;
    if (days < 0) return 'Telat ${days.abs()}h';
    if (days == 0) return 'Hari ini';
    return '${days}h lagi';
  }

  UserPlantEntity copyWith({
    String? fotoTerbaruUrl,
    String? localPhotoPath,
    String? statusKesehatan,
    String? familyShareCode,
    DateTime? jadwalSiramTerdekat,
  }) {
    return UserPlantEntity(
      id: id,
      userId: userId,
      speciesId: speciesId,
      spotId: spotId,
      namaPanggilan: namaPanggilan,
      tanggalAdopsi: tanggalAdopsi,
      fotoTerbaruUrl: fotoTerbaruUrl ?? this.fotoTerbaruUrl,
      localPhotoPath: localPhotoPath ?? this.localPhotoPath,
      statusKesehatan: statusKesehatan ?? this.statusKesehatan,
      familyShareCode: familyShareCode ?? this.familyShareCode,
      isOwner: isOwner,
      ownerNama: ownerNama,
      speciesNamaUmum: speciesNamaUmum,
      speciesNamaLatin: speciesNamaLatin,
      kebutuhanCahaya: kebutuhanCahaya,
      isPetSafe: isPetSafe,
      spotNamaLokasi: spotNamaLokasi,
      spotTingkatCahaya: spotTingkatCahaya,
      spotIsSemiOutdoor: spotIsSemiOutdoor,
      jadwalSiramTerdekat: jadwalSiramTerdekat ?? this.jadwalSiramTerdekat,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        speciesId,
        spotId,
        namaPanggilan,
        tanggalAdopsi,
        fotoTerbaruUrl,
        localPhotoPath,
        statusKesehatan,
        familyShareCode,
        isOwner,
        ownerNama,
        speciesNamaUmum,
        speciesNamaLatin,
        kebutuhanCahaya,
        isPetSafe,
        spotNamaLokasi,
        spotTingkatCahaya,
        spotIsSemiOutdoor,
        jadwalSiramTerdekat,
      ];
}
