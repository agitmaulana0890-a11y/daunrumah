import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/care_entities.dart';
import '../../domain/usecases/care_usecases.dart';

// -----------------------------------------------------------------------------
// Events
// -----------------------------------------------------------------------------

abstract class CareCalendarEvent extends Equatable {
  const CareCalendarEvent();

  @override
  List<Object?> get props => [];
}

class CareCalendarMonthLoaded extends CareCalendarEvent {
  final DateTime focusedMonth;
  final String? jenisPerawatan;

  const CareCalendarMonthLoaded({
    required this.focusedMonth,
    this.jenisPerawatan,
  });

  @override
  List<Object?> get props => [focusedMonth, jenisPerawatan];
}

class CareCalendarDaySelected extends CareCalendarEvent {
  final DateTime selectedDay;

  const CareCalendarDaySelected(this.selectedDay);

  @override
  List<Object?> get props => [selectedDay];
}

// -----------------------------------------------------------------------------
// States
// -----------------------------------------------------------------------------

abstract class CareCalendarState extends Equatable {
  const CareCalendarState();

  @override
  List<Object?> get props => [];
}

class CareCalendarInitial extends CareCalendarState {
  const CareCalendarInitial();
}

class CareCalendarLoaded extends CareCalendarState {
  final DateTime focusedMonth;
  final DateTime selectedDay;
  final List<CareScheduleEntity> schedules;
  final bool isLoading;
  final String? errorMessage;

  const CareCalendarLoaded({
    required this.focusedMonth,
    required this.selectedDay,
    required this.schedules,
    this.isLoading = false,
    this.errorMessage,
  });

  List<CareScheduleEntity> eventsForDay(DateTime day) {
    return schedules.where((s) {
      final d = s.jadwalBerikutnya.toLocal();
      return d.year == day.year && d.month == day.month && d.day == day.day;
    }).toList();
  }

  /// `errorMessage` sengaja tidak diwariskan: state baru menghapus error lama.
  CareCalendarLoaded copyWith({
    DateTime? selectedDay,
    List<CareScheduleEntity>? schedules,
    bool? isLoading,
    String? errorMessage,
  }) {
    return CareCalendarLoaded(
      focusedMonth: focusedMonth,
      selectedDay: selectedDay ?? this.selectedDay,
      schedules: schedules ?? this.schedules,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props =>
      [focusedMonth, selectedDay, schedules, isLoading, errorMessage];
}

// -----------------------------------------------------------------------------
// BLoC
// -----------------------------------------------------------------------------

class CareCalendarBloc extends Bloc<CareCalendarEvent, CareCalendarState> {
  final GetCareCalendar _getCareCalendar;
  int _latestRequest = 0;

  CareCalendarBloc({required this._getCareCalendar}) : super(const CareCalendarInitial()) {
    on<CareCalendarMonthLoaded>(_onLoadMonth);
    on<CareCalendarDaySelected>(_onSelectDay);
  }

  Future<void> _onLoadMonth(
    CareCalendarMonthLoaded event,
    Emitter<CareCalendarState> emit,
  ) async {
    final request = ++_latestRequest;
    final month = event.focusedMonth;
    final current = state;
    final previous = current is CareCalendarLoaded ? current : null;

    bool inMonth(DateTime d) => d.year == month.year && d.month == month.month;
    var selected = previous?.selectedDay ?? DateTime.now();
    if (!inMonth(selected)) {
      selected = inMonth(DateTime.now())
          ? DateTime.now()
          : DateTime(month.year, month.month, 1);
    }

    emit(
      CareCalendarLoaded(
        focusedMonth: month,
        selectedDay: selected,
        schedules: previous?.schedules ?? const [],
        isLoading: true,
      ),
    );

    List<CareScheduleEntity>? items;
    String? error;
    try {
      // Rentang dilebihkan agar tanggal bulan sebelah di grid ikut bertanda.
      final res = await _getCareCalendar(
        GetCareCalendarParams(
          startDate: DateTime(month.year, month.month, -6),
          endDate: DateTime(month.year, month.month + 1, 14),
          jenisPerawatan: event.jenisPerawatan,
        ),
      );
      res.fold((failure) => error = failure.message, (data) => items = data);
    } catch (e) {
      error = 'Gagal memuat jadwal: $e';
    }

    // Abaikan balasan lama bila pengguna sudah pindah bulan lagi.
    final latest = state;
    if (request != _latestRequest || latest is! CareCalendarLoaded) return;
    emit(latest.copyWith(schedules: items, isLoading: false, errorMessage: error));
  }

  void _onSelectDay(
    CareCalendarDaySelected event,
    Emitter<CareCalendarState> emit,
  ) {
    final current = state;
    if (current is CareCalendarLoaded) {
      emit(
        current.copyWith(
          selectedDay: event.selectedDay,
          errorMessage: current.errorMessage,
        ),
      );
    }
  }
}
