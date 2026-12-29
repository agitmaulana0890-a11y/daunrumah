import 'package:equatable/equatable.dart';

class HouseSpotEntity extends Equatable {
  final int id;
  final int userId;
  final String namaLokasi;
  final String tingkatCahaya; // 'teduh' | 'cahaya_tidak_langsung' | 'matahari_penuh'
  final bool isSemiOutdoor;
  final int totalTanaman;

  const HouseSpotEntity({
    required this.id,
    required this.userId,
    required this.namaLokasi,
    required this.tingkatCahaya,
    required this.isSemiOutdoor,
    this.totalTanaman = 0,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        namaLokasi,
        tingkatCahaya,
        isSemiOutdoor,
        totalTanaman,
      ];
}
