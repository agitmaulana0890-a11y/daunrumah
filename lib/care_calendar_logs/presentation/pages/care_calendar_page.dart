import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../../app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/care_entities.dart';
import '../bloc/care_calendar_bloc.dart';
import '../bloc/care_log_bloc.dart';

class CareCalendarPage extends StatefulWidget {
  const CareCalendarPage({super.key});

  @override
  State<CareCalendarPage> createState() => _CareCalendarPageState();
}

class _CareCalendarPageState extends State<CareCalendarPage> {
  DateTime _focusedMonth = DateTime.now();

  @override
  void initState() {
    super.initState();
    context
        .read<CareCalendarBloc>()
        .add(CareCalendarMonthLoaded(focusedMonth: _focusedMonth));
  }

  Color _colorForType(String type, DaunRumahColors colors) {
    switch (type) {
      case 'fertilizing':
        return colors.healthyGreen;
      case 'pruning':
        return colors.soilBrown;
      case 'repotting':
        return colors.wiltingAmber;
      case 'watering':
      default:
        return colors.waterBlue;
    }
  }

  String _labelForType(String type) {
    switch (type) {
      case 'fertilizing':
        return 'Pemupukan';
      case 'pruning':
        return 'Pemangkasan';
      case 'repotting':
        return 'Repotting';
      case 'watering':
      default:
        return 'Penyiraman';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Scaffold(
      appBar: AppBar(title: const Text('Kalender Perawatan')),
      body: BlocListener<CareLogBloc, CareLogState>(
        listener: (context, logState) {
          if (logState is CareLogSuccess) {
            final res = logState.result;
            final weatherText = res.weatherAdjustment?.shouldDelay == true
                ? '\n${res.weatherAdjustment!.reason}'
                : '';
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
              SnackBar(
                content: Text(
                  res.isQueuedOffline
                      ? 'Perawatan disimpan offline & jadwal diperbarui lokal.'
                      : 'Perawatan selesai!$weatherText',
                ),
              ),
            );
            context
                .read<CareCalendarBloc>()
                .add(CareCalendarMonthLoaded(focusedMonth: _focusedMonth));
          } else if (logState is CareLogError) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
              SnackBar(content: Text(logState.message), backgroundColor: colors.pestRed),
            );
          }
        },
        child: BlocBuilder<CareCalendarBloc, CareCalendarState>(
          builder: (context, state) {
            if (state is! CareCalendarLoaded) {
              return const Center(child: CircularProgressIndicator());
            }

            final loaded = state;
            final dayEvents = loaded.eventsForDay(loaded.selectedDay);

            void reload() => context
                .read<CareCalendarBloc>()
                .add(CareCalendarMonthLoaded(focusedMonth: _focusedMonth));

            // Satu area scroll: tidak overflow di layar pendek.
            return RefreshIndicator(
              onRefresh: () async => reload(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  SizedBox(
                    height: 4,
                    child: loaded.isLoading ? const LinearProgressIndicator() : null,
                  ),
                  if (loaded.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Column(
                        children: [
                          Text(loaded.errorMessage!, textAlign: TextAlign.center),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: reload,
                            child: const Text('Muat Ulang'),
                          ),
                        ],
                      ),
                    ),
                Card(
                  margin: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  child: TableCalendar<CareScheduleEntity>(
                    locale: 'id_ID',
                    firstDay: DateTime.utc(2024, 1, 1),
                    lastDay: DateTime.utc(2030, 12, 31),
                    focusedDay: loaded.focusedMonth,
                    selectedDayPredicate: (day) => isSameDay(loaded.selectedDay, day),
                    eventLoader: loaded.eventsForDay,
                    headerStyle: const HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                    ),
                    calendarStyle: CalendarStyle(
                      todayDecoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                      selectedDecoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    calendarBuilders: CalendarBuilders(
                      markerBuilder: (context, day, events) {
                        if (events.isEmpty) return const SizedBox.shrink();
                        final uniqueTypes =
                            events.map((e) => e.jenisPerawatan).toSet().take(4).toList();
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: uniqueTypes
                              .map(
                                (type) => Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                  decoration: BoxDecoration(
                                    color: _colorForType(type, colors),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                    onDaySelected: (selectedDay, focusedDay) {
                      _focusedMonth = focusedDay;
                      final bloc = context.read<CareCalendarBloc>();
                      bloc.add(CareCalendarDaySelected(selectedDay));
                      if (focusedDay.month != loaded.focusedMonth.month) {
                        bloc.add(CareCalendarMonthLoaded(focusedMonth: focusedDay));
                      }
                    },
                    onPageChanged: (focusedDay) {
                      _focusedMonth = focusedDay;
                      context
                          .read<CareCalendarBloc>()
                          .add(CareCalendarMonthLoaded(focusedMonth: focusedDay));
                    },
                  ),
                ),

                // Legend row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      _LegendDot(label: 'Siram', color: colors.waterBlue),
                      _LegendDot(label: 'Pupuk', color: colors.healthyGreen),
                      _LegendDot(label: 'Pangkas', color: colors.soilBrown),
                      _LegendDot(label: 'Repot', color: colors.wiltingAmber),
                    ],
                  ),
                ),

                const Divider(height: 16),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Text(
                        'Jadwal ${DateFormat('d MMMM yyyy', 'id_ID').format(loaded.selectedDay)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                  if (dayEvents.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        loaded.isLoading
                            ? 'Memuat jadwal...'
                            : loaded.errorMessage != null
                                ? 'Jadwal belum dapat ditampilkan.'
                                : 'Tidak ada jadwal perawatan pada tanggal ini.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    )
                  else
                    for (final item in dayEvents)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                        child: Builder(
                          builder: (context) {
                            final typeColor = _colorForType(item.jenisPerawatan, colors);

                            return Card(
                              child: ListTile(
                                onTap: () => context.push(
                                  AppRoutes.plantDetailPath(item.userPlantId),
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: typeColor.withValues(alpha: 0.16),
                                  child: Icon(
                                    item.jenisPerawatan == 'watering'
                                        ? Icons.water_drop_rounded
                                        : item.jenisPerawatan == 'fertilizing'
                                            ? Icons.spa_rounded
                                            : item.jenisPerawatan == 'pruning'
                                                ? Icons.content_cut_rounded
                                                : Icons.yard_rounded,
                                    color: typeColor,
                                  ),
                                ),
                                title: Text(
                                  '${_labelForType(item.jenisPerawatan)} • ${item.namaPanggilan}',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${item.speciesNamaUmum}${item.spotNamaLokasi != null ? ' • ${item.spotNamaLokasi}' : ''}',
                                    ),
                                    if (item.isSemiOutdoor && item.jenisPerawatan == 'watering')
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.cloud_sync_rounded,
                                              size: 14,
                                              color: colors.waterBlue,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                'Semi-Outdoor: adaptif prakiraan hujan Open-Meteo',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: colors.waterBlue,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                                trailing: BlocBuilder<CareLogBloc, CareLogState>(
                                  builder: (context, logState) {
                                    final busy = logState is CareLogSubmitting &&
                                        logState.userPlantId == item.userPlantId &&
                                        logState.jenisPerawatan == item.jenisPerawatan;
                                    return ElevatedButton(
                                      onPressed: busy
                                          ? null
                                          : () => context.read<CareLogBloc>().add(
                                                CareLogSubmitted(
                                                  userPlantId: item.userPlantId,
                                                  jenisPerawatan: item.jenisPerawatan,
                                                  fallbackIntervalDays: item.frekuensiHari,
                                                ),
                                              ),
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8,
                                        ),
                                      ),
                                      child: busy
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(strokeWidth: 2),
                                            )
                                          : const Text('Selesai', style: TextStyle(fontSize: 12.5)),
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendDot({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
