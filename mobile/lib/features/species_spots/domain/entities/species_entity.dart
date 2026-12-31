import 'package:equatable/equatable.dart';

class SpeciesEntity extends Equatable {
  final int id;
  final String namaUmum;
  final String namaLatin;
  final String tingkatKesulitan; // 'mudah' | 'sedang' | 'sulit'
  final String kebutuhanCahaya; // 'teduh' | 'cahaya_tidak_langsung' | 'matahari_penuh'
  final int intervalSiramHari;
  final int intervalPupukHari;
  final bool isPetSafe;
  final String panduanPerawatan;
  final int? createdByUserId;

  const SpeciesEntity({
    required this.id,
    required this.namaUmum,
    required this.namaLatin,
    required this.tingkatKesulitan,
    required this.kebutuhanCahaya,
    required this.intervalSiramHari,
    required this.intervalPupukHari,
    required this.isPetSafe,
    required this.panduanPerawatan,
    this.createdByUserId,
  });

  @override
  List<Object?> get props => [
        id,
        namaUmum,
        namaLatin,
        tingkatKesulitan,
        kebutuhanCahaya,
        intervalSiramHari,
        intervalPupukHari,
        isPetSafe,
        panduanPerawatan,
        createdByUserId,
      ];
}

class SpeciesQueryResult extends Equatable {
  final List<SpeciesEntity> items;
  final bool isFromCache;

  const SpeciesQueryResult({
    required this.items,
    required this.isFromCache,
  });

  @override
  List<Object?> get props => [items, isFromCache];
}
