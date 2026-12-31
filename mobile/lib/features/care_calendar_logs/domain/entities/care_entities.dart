import 'package:equatable/equatable.dart';

class CareScheduleEntity extends Equatable {
  final int scheduleId;
  final int userPlantId;
  final String jenisPerawatan; // 'watering' | 'fertilizing' | 'pruning' | 'repotting'
  final int frekuensiHari;
  final DateTime jadwalBerikutnya;
  final bool isActive;
  final String namaPanggilan;
  final String? fotoTerbaruUrl;
  final String statusKesehatan;
  final String speciesNamaUmum;
  final String? spotNamaLokasi;
  final bool isSemiOutdoor;

  const CareScheduleEntity({
    required this.scheduleId,
    required this.userPlantId,
    required this.jenisPerawatan,
    required this.frekuensiHari,
    required this.jadwalBerikutnya,
    this.isActive = true,
    required this.namaPanggilan,
    this.fotoTerbaruUrl,
    this.statusKesehatan = 'Healthy',
    this.speciesNamaUmum = '',
    this.spotNamaLokasi,
    this.isSemiOutdoor = false,
  });

  @override
  List<Object?> get props => [
        scheduleId,
        userPlantId,
        jenisPerawatan,
        frekuensiHari,
        jadwalBerikutnya,
        isActive,
        namaPanggilan,
        fotoTerbaruUrl,
        statusKesehatan,
        speciesNamaUmum,
        spotNamaLokasi,
        isSemiOutdoor,
      ];
}

class WeatherAdjustmentEntity extends Equatable {
  final bool checked;
  final bool shouldDelay;
  final int delayDays;
  final String? forecastDate;
  final String reason;

  const WeatherAdjustmentEntity({
    required this.checked,
    required this.shouldDelay,
    required this.delayDays,
    this.forecastDate,
    required this.reason,
  });

  @override
  List<Object?> get props => [checked, shouldDelay, delayDays, forecastDate, reason];
}

class CareLogResultEntity extends Equatable {
  final int userPlantId;
  final String jenisPerawatan;
  final DateTime nextSchedule;
  final WeatherAdjustmentEntity? weatherAdjustment;
  final bool isQueuedOffline;

  const CareLogResultEntity({
    required this.userPlantId,
    required this.jenisPerawatan,
    required this.nextSchedule,
    this.weatherAdjustment,
    this.isQueuedOffline = false,
  });

  @override
  List<Object?> get props => [
        userPlantId,
        jenisPerawatan,
        nextSchedule,
        weatherAdjustment,
        isQueuedOffline,
      ];
}
