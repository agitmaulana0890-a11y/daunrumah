import '../../domain/entities/species_entity.dart';

class SpeciesModel extends SpeciesEntity {
  const SpeciesModel({
    required super.id,
    required super.namaUmum,
    required super.namaLatin,
    required super.tingkatKesulitan,
    required super.kebutuhanCahaya,
    required super.intervalSiramHari,
    required super.intervalPupukHari,
    required super.isPetSafe,
    required super.panduanPerawatan,
    super.createdByUserId,
  });

  factory SpeciesModel.fromJson(Map<String, dynamic> json) {
    return SpeciesModel(
      id: (json['id'] as num).toInt(),
      namaUmum: (json['nama_umum'] as String?) ?? '',
      namaLatin: (json['nama_latin'] as String?) ?? '',
      tingkatKesulitan: (json['tingkat_kesulitan'] as String?) ?? 'mudah',
      kebutuhanCahaya: (json['kebutuhan_cahaya'] as String?) ?? 'cahaya_tidak_langsung',
      intervalSiramHari: (json['interval_siram_hari'] as num?)?.toInt() ?? 5,
      intervalPupukHari: (json['interval_pupuk_hari'] as num?)?.toInt() ?? 30,
      isPetSafe: json['is_pet_safe'] == true || json['is_pet_safe'] == 1,
      panduanPerawatan: (json['panduan_perawatan'] as String?) ?? '',
      createdByUserId: (json['created_by_user_id'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nama_umum': namaUmum,
        'nama_latin': namaLatin,
        'tingkat_kesulitan': tingkatKesulitan,
        'kebutuhan_cahaya': kebutuhanCahaya,
        'interval_siram_hari': intervalSiramHari,
        'interval_pupuk_hari': intervalPupukHari,
        'is_pet_safe': isPetSafe,
        'panduan_perawatan': panduanPerawatan,
        'created_by_user_id': createdByUserId,
      };
}
