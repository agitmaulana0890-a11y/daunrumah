import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/spots_bloc.dart';
import '../widgets/species_badges.dart';

class HouseSpotsPage extends StatefulWidget {
  const HouseSpotsPage({super.key});

  @override
  State<HouseSpotsPage> createState() => _HouseSpotsPageState();
}

class _HouseSpotsPageState extends State<HouseSpotsPage> {
  @override
  void initState() {
    super.initState();
    context.read<SpotsBloc>().add(const SpotsLoadRequested());
  }

  void _openAddSpotSheet() {
    final nameController = TextEditingController();
    String selectedLight = 'cahaya_tidak_langsung';
    bool isSemiOutdoor = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Tambah Lokasi di Rumah',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lokasi (misal: Meja Kerja, Teras Depan)',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: selectedLight,
                    decoration: const InputDecoration(
                      labelText: 'Tingkat Pencahayaan',
                      prefixIcon: Icon(Icons.wb_sunny_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'teduh', child: Text('Teduh')),
                      DropdownMenuItem(
                        value: 'cahaya_tidak_langsung',
                        child: Text('Cahaya Tidak Langsung'),
                      ),
                      DropdownMenuItem(
                        value: 'matahari_penuh',
                        child: Text('Matahari Penuh'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) setSheetState(() => selectedLight = val);
                    },
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Area Semi-Outdoor'),
                    subtitle: const Text(
                      'Jadwal siram otomatis menunda +1 hari saat cuaca hujan',
                    ),
                    value: isSemiOutdoor,
                    onChanged: (v) => setSheetState(() => isSemiOutdoor = v),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      final name = nameController.text.trim();
                      if (name.isEmpty) return;
                      context.read<SpotsBloc>().add(
                            SpotCreateRequested(
                              namaLokasi: name,
                              tingkatCahaya: selectedLight,
                              isSemiOutdoor: isSemiOutdoor,
                            ),
                          );
                      Navigator.of(ctx).pop();
                    },
                    child: const Text('Simpan Lokasi'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Scaffold(
      appBar: AppBar(title: const Text('Lokasi Penempatan Tanaman')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddSpotSheet,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Tambah Spot'),
      ),
      body: BlocConsumer<SpotsBloc, SpotsState>(
        listener: (context, state) {
          if (state is SpotsError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: colors.pestRed),
            );
          } else if (state is SpotsLoaded && state.feedbackMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.feedbackMessage!)),
            );
          }
        },
        builder: (context, state) {
          if (state is SpotsLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is SpotsLoaded) {
            if (state.spots.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.home_outlined, size: 54, color: colors.soilBrown),
                      const SizedBox(height: 12),
                      Text(
                        'Belum ada spot rumah tercatat',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tambahkan Meja Kerja, Teras Depan, atau Balkon untuk memetakan kebutuhan cahaya.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async => context.read<SpotsBloc>().add(const SpotsLoadRequested()),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                itemCount: state.spots.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final spot = state.spots[index];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colors.softSageSurface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              PlantTraitHelper.lightIcon(spot.tingkatCahaya),
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  spot.namaLokasi,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    TraitPill(
                                      icon: PlantTraitHelper.lightIcon(spot.tingkatCahaya),
                                      label: PlantTraitHelper.formatLightLabel(spot.tingkatCahaya),
                                    ),
                                    if (spot.isSemiOutdoor)
                                      TraitPill(
                                        icon: Icons.grain_rounded,
                                        label: 'Semi-Outdoor (Hujan)',
                                        tone: colors.waterBlue,
                                      ),
                                    TraitPill(
                                      icon: Icons.local_florist_outlined,
                                      label: '${spot.totalTanaman} tanaman',
                                      tone: colors.soilBrown,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.delete_outline_rounded, color: colors.pestRed),
                            onPressed: () {
                              context.read<SpotsBloc>().add(SpotDeleteRequested(spot.id));
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }
}
