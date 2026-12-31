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

class CareCalendarLoading extends CareCalendarState {
  const CareCalendarLoading();
}

class CareCalendarLoaded extends CareCalendarState {
  final DateTime focusedMonth;
  final DateTime selectedDay;
  final List<CareScheduleEntity> schedules;

  const CareCalendarLoaded({
    required this.focusedMonth,
    required this.selectedDay,
    required this.schedules,
  });

  List<CareScheduleEntity> eventsForDay(DateTime day) {
    return schedules.where((s) {
      final d = s.jadwalBerikutnya.toLocal();
      return d.year == day.year && d.month == day.month && d.day == day.day;
    }).toList();
  }

  CareCalendarLoaded copyWith({
    DateTime? focusedMonth,
    DateTime? selectedDay,
    List<CareScheduleEntity>? schedules,
  }) {
    return CareCalendarLoaded(
      focusedMonth: focusedMonth ?? this.focusedMonth,
      selectedDay: selectedDay ?? this.selectedDay,
      schedules: schedules ?? this.schedules,
    );
  }

  @override
  List<Object?> get props => [focusedMonth, selectedDay, schedules];
}

class CareCalendarError extends CareCalendarState {
  final String message;

  const CareCalendarError(this.message);

  @override
  List<Object?> get props => [message];
}

// -----------------------------------------------------------------------------
// BLoC
// -----------------------------------------------------------------------------

class CareCalendarBloc extends Bloc<CareCalendarEvent, CareCalendarState> {
  final GetCareCalendar _getCareCalendar;

  CareCalendarBloc({required this._getCareCalendar}) : super(const CareCalendarInitial()) {
    on<CareCalendarMonthLoaded>(_onLoadMonth);
    on<CareCalendarDaySelected>(_onSelectDay);
  }

  Future<void> _onLoadMonth(
    CareCalendarMonthLoaded event,
    Emitter<CareCalendarState> emit,
  ) async {
    final prevSelected =
        state is CareCalendarLoaded ? (state as CareCalendarLoaded).selectedDay : DateTime.now();

    emit(const CareCalendarLoading());

    final start = DateTime(event.focusedMonth.year, event.focusedMonth.month, 1);
    final end = DateTime(event.focusedMonth.year, event.focusedMonth.month + 1, 0);

    final res = await _getCareCalendar(
      GetCareCalendarParams(
        startDate: start,
        endDate: end,
        jenisPerawatan: event.jenisPerawatan,
      ),
    );

    res.fold(
      (failure) => emit(CareCalendarError(failure.message)),
      (items) => emit(
        CareCalendarLoaded(
          focusedMonth: event.focusedMonth,
          selectedDay: prevSelected,
          schedules: items,
        ),
      ),
    );
  }

  void _onSelectDay(
    CareCalendarDaySelected event,
    Emitter<CareCalendarState> emit,
  ) {
    if (state is CareCalendarLoaded) {
      emit((state as CareCalendarLoaded).copyWith(selectedDay: event.selectedDay));
    }
  }
}
