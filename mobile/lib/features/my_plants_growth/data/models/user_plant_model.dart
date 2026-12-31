import '../../domain/entities/user_plant_entity.dart';

class UserPlantModel extends UserPlantEntity {
  const UserPlantModel({
    required super.id,
    required super.userId,
    required super.speciesId,
    super.spotId,
    required super.namaPanggilan,
    required super.tanggalAdopsi,
    super.fotoTerbaruUrl,
    super.localPhotoPath,
    required super.statusKesehatan,
    super.familyShareCode,
    super.isOwner,
    super.ownerNama,
    required super.speciesNamaUmum,
    required super.speciesNamaLatin,
    super.kebutuhanCahaya,
    super.isPetSafe,
    super.spotNamaLokasi,
    super.spotTingkatCahaya,
    super.spotIsSemiOutdoor,
    super.jadwalSiramTerdekat,
  });

  factory UserPlantModel.fromJson(Map<String, dynamic> json) {
    return UserPlantModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      speciesId: (json['species_id'] as num?)?.toInt() ?? 0,
      spotId: (json['spot_id'] as num?)?.toInt(),
      namaPanggilan: (json['nama_panggilan'] as String?) ?? 'Tanaman',
      tanggalAdopsi:
          DateTime.tryParse(json['tanggal_adopsi']?.toString() ?? '') ?? DateTime.now(),
      fotoTerbaruUrl: json['foto_terbaru_url'] as String?,
      localPhotoPath: json['local_photo_path'] as String?,
      statusKesehatan: (json['status_kesehatan'] as String?) ?? 'Healthy',
      familyShareCode: json['family_share_code'] as String?,
      isOwner: json['is_owner'] == true || json['is_owner'] == 1 || json['is_owner'] == null,
      ownerNama: (json['owner_nama'] as String?) ?? '',
      speciesNamaUmum: (json['species_nama_umum'] as String?) ?? '',
      speciesNamaLatin: (json['species_nama_latin'] as String?) ?? '',
      kebutuhanCahaya: (json['kebutuhan_cahaya'] as String?) ?? 'cahaya_tidak_langsung',
      isPetSafe: json['is_pet_safe'] == true || json['is_pet_safe'] == 1 || json['is_pet_safe'] == null,
      spotNamaLokasi: json['spot_nama_lokasi'] as String?,
      spotTingkatCahaya: json['spot_tingkat_cahaya'] as String?,
      spotIsSemiOutdoor:
          json['spot_is_semi_outdoor'] == true || json['spot_is_semi_outdoor'] == 1,
      jadwalSiramTerdekat: json['jadwal_siram_terdekat'] != null
          ? DateTime.tryParse(json['jadwal_siram_terdekat'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'species_id': speciesId,
        'spot_id': spotId,
        'nama_panggilan': namaPanggilan,
        'tanggal_adopsi': tanggalAdopsi.toIso8601String(),
        'foto_terbaru_url': fotoTerbaruUrl,
        'local_photo_path': localPhotoPath,
        'status_kesehatan': statusKesehatan,
        'family_share_code': familyShareCode,
        'is_owner': isOwner,
        'owner_nama': ownerNama,
        'species_nama_umum': speciesNamaUmum,
        'species_nama_latin': speciesNamaLatin,
        'kebutuhan_cahaya': kebutuhanCahaya,
        'is_pet_safe': isPetSafe,
        'spot_nama_lokasi': spotNamaLokasi,
        'spot_tingkat_cahaya': spotTingkatCahaya,
        'spot_is_semi_outdoor': spotIsSemiOutdoor,
        'jadwal_siram_terdekat': jadwalSiramTerdekat?.toIso8601String(),
      };
}
