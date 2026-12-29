import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/health_status_badge.dart';
import '../../../../core/widgets/recent_photos_strip.dart';
import '../../../../core/widgets/water_fill_indicator.dart';
import '../../../care_calendar_logs/presentation/bloc/care_log_bloc.dart';
import '../../../ai_scanner_family/presentation/widgets/family_care_bottom_sheet.dart';
import '../../domain/entities/user_plant_entity.dart';
import '../bloc/plants_bloc.dart';
import '../widgets/plant_photo_view.dart';

class CareHomePage extends StatefulWidget {
  const CareHomePage({super.key});

  @override
  State<CareHomePage> createState() => _CareHomePageState();
}

class _CareHomePageState extends State<CareHomePage> {
  @override
  void initState() {
    super.initState();
    context.read<PlantsBloc>().add(const PlantsHomeLoadRequested());
  }

  Future<void> _refresh() async {
    context.read<PlantsBloc>().add(const PlantsHomeLoadRequested());
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kebun DaunRumah'),
        actions: [
          IconButton(
            tooltip: 'Kalender Perawatan',
            icon: const Icon(Icons.calendar_month_rounded),
            onPressed: () => context.push(AppRoutes.careCalendar),
          ),
          IconButton(
            tooltip: 'Lokasi Rumah',
            icon: const Icon(Icons.place_outlined),
            onPressed: () => context.push(AppRoutes.houseSpots),
          ),
          IconButton(
            tooltip: 'Titip Rawat Keluarga',
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => showFamilyCareBottomSheet(
              context,
              onJoinedFamilyPlant: _refresh,
            ),
          ),
          IconButton(
            tooltip: 'Scan QR Pot',
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: () => context.push(AppRoutes.qrPotScanner),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await context.push<bool>(AppRoutes.addPlant);
          if (created == true && mounted) {
            _refresh();
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Tanaman'),
      ),
      body: BlocListener<CareLogBloc, CareLogState>(
        listener: (context, careState) {
          if (careState is CareLogSuccess) {
            final res = careState.result;
            if (res.jenisPerawatan == 'watering') {
              context.read<PlantsBloc>().add(
                    PlantWaterScheduleUpdated(
                      userPlantId: res.userPlantId,
                      nextWatering: res.nextSchedule,
                    ),
                  );
            }

            final weatherMsg = res.weatherAdjustment?.shouldDelay == true
                ? ' (${res.weatherAdjustment!.reason})'
                : '';
            final offlineMsg = res.isQueuedOffline
                ? 'Tersimpan offline • Akan otomatis sinkron saat online.'
                : 'Perawatan tercatat!$weatherMsg';

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(offlineMsg)),
            );
          } else if (careState is CareLogError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(careState.message), backgroundColor: colors.pestRed),
            );
          }
        },
        child: BlocBuilder<PlantsBloc, PlantsState>(
          builder: (context, state) {
            final isLoading = state is PlantsLoading;
            final loaded = state is PlantsLoaded ? state : null;

            return RefreshIndicator(
              onRefresh: _refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 16),
                      child: RecentPhotosStrip(
                        photos: loaded?.recentPhotos ?? const [],
                        isLoading: isLoading && loaded == null,
                        onPhotoTap: (photo) => context.push(
                          AppRoutes.plantDetailPath(photo.userPlantId),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Koleksi Tanaman (${loaded?.plants.length ?? 0})',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (loaded?.isFromCache == true)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: colors.wiltingAmber.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Cache Offline',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: colors.wiltingAmber,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (isLoading && loaded == null)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state is PlantsError)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(state.message, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: _refresh,
                                child: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (loaded != null && loaded.plants.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.yard_outlined,
                                size: 58,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Kebunmu masih kosong',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tambahkan tanaman pertamamu untuk mengaktifkan pengingat siram & Plant Diary.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else if (loaded != null)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                      sliver: SliverLayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.crossAxisExtent;
                          final int crossAxisCount;
                          if (width >= 820) {
                            crossAxisCount = 3;
                          } else if (width >= 380) {
                            crossAxisCount = 2;
                          } else {
                            crossAxisCount = 1;
                          }

                          return SliverGrid(
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: crossAxisCount == 1 ? 1.38 : 0.72,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final plant = loaded.plants[index];
                                return _IntuitivePlantCard(
                                  plant: plant,
                                  onTap: () => context.push(
                                    AppRoutes.plantDetailPath(plant.id),
                                    extra: plant,
                                  ),
                                  onOneTapWater: () {
                                    context.read<CareLogBloc>().add(
                                          CareLogSubmitted(
                                            userPlantId: plant.id,
                                            jenisPerawatan: 'watering',
                                          ),
                                        );
                                  },
                                );
                              },
                              childCount: loaded.plants.length,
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

class _IntuitivePlantCard extends StatelessWidget {
  final UserPlantEntity plant;
  final VoidCallback onTap;
  final VoidCallback onOneTapWater;

  const _IntuitivePlantCard({
    required this.plant,
    required this.onTap,
    required this.onOneTapWater,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'plant-hero-${plant.id}',
                    child: PlantPhotoView(
                      networkUrl: plant.fotoTerbaruUrl,
                      localPath: plant.localPhotoPath,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: HealthStatusBadge(
                      status: plant.statusKesehatan,
                      compact: true,
                    ),
                  ),
                  if (!plant.isOwner)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Keluarga',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plant.namaPanggilan,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                plant.speciesNamaUmum,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontSize: 11.5),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 13,
                                color: plant.daysUntilWatering <= 0
                                    ? colors.wiltingAmber
                                    : colors.waterBlue,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  plant.wateringCountdownLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: plant.daysUntilWatering <= 0
                                        ? colors.wiltingAmber
                                        : colors.waterBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: 'Ketuk untuk catat penyiraman',
                      child: WaterFillIndicator(
                        hydrationLevel: plant.hydrationLevel,
                        size: 56,
                        centerLabel: 'Siram',
                        onTap: onOneTapWater,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
