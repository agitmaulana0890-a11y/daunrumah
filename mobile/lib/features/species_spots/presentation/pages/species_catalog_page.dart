import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/species_entity.dart';
import '../bloc/species_bloc.dart';
import '../widgets/species_badges.dart';

class SpeciesCatalogPage extends StatefulWidget {
  const SpeciesCatalogPage({super.key});

  @override
  State<SpeciesCatalogPage> createState() => _SpeciesCatalogPageState();
}

class _SpeciesCatalogPageState extends State<SpeciesCatalogPage> {
  final _searchController = TextEditingController();
  String? _selectedLight;
  String? _selectedDifficulty;
  bool? _petSafeOnly;

  @override
  void initState() {
    super.initState();
    _fetchSpecies();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _fetchSpecies() {
    context.read<SpeciesBloc>().add(
          SpeciesLoadRequested(
            query: _searchController.text.trim(),
            lightLevel: _selectedLight,
            difficulty: _selectedDifficulty,
            petSafe: _petSafeOnly,
          ),
        );
  }

  void _showSpeciesDetail(SpeciesEntity species) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          builder: (_, scrollController) {
            return ListView(
              controller: scrollController,
              padding: const EdgeInsets.all(22),
              children: [
                Text(species.namaUmum, style: Theme.of(ctx).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  species.namaLatin,
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        fontStyle: FontStyle.italic,
                      ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TraitPill(
                      icon: PlantTraitHelper.lightIcon(species.kebutuhanCahaya),
                      label: PlantTraitHelper.formatLightLabel(species.kebutuhanCahaya),
                    ),
                    TraitPill(
                      icon: Icons.bar_chart_rounded,
                      label: 'Kesulitan: ${PlantTraitHelper.formatDifficulty(species.tingkatKesulitan)}',
                      tone: colors.soilBrown,
                    ),
                    TraitPill(
                      icon: species.isPetSafe ? Icons.pets_rounded : Icons.warning_amber_rounded,
                      label: species.isPetSafe ? 'Pet-Safe' : 'Jauhkan dari Hewan',
                      tone: species.isPetSafe ? colors.healthyGreen : colors.wiltingAmber,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: _IntervalTile(
                            icon: Icons.water_drop_rounded,
                            color: colors.waterBlue,
                            title: 'Siram',
                            value: 'Setiap ${species.intervalSiramHari} hari',
                          ),
                        ),
                        Expanded(
                          child: _IntervalTile(
                            icon: Icons.spa_rounded,
                            color: colors.healthyGreen,
                            title: 'Pupuk',
                            value: 'Setiap ${species.intervalPupukHari} hari',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Panduan Perawatan', style: Theme.of(ctx).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(species.panduanPerawatan, style: Theme.of(ctx).textTheme.bodyLarge),
              ],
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
      appBar: AppBar(title: const Text('Ensiklopedia Spesies')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await context.push<bool>(AppRoutes.addCustomSpecies);
          if (created == true && mounted) {
            _fetchSpecies();
          }
        },
        icon: const Icon(Icons.auto_awesome_rounded),
        label: const Text('Tambah Spesies AI'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onSubmitted: (_) => _fetchSpecies(),
              decoration: InputDecoration(
                hintText: 'Cari nama tanaman atau nama latin...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.tune_rounded),
                  onPressed: _fetchSpecies,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FilterChip(
                  label: const Text('Pet-Safe'),
                  avatar: const Icon(Icons.pets_rounded, size: 16),
                  selected: _petSafeOnly == true,
                  onSelected: (v) {
                    setState(() => _petSafeOnly = v ? true : null);
                    _fetchSpecies();
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Teduh'),
                  selected: _selectedLight == 'teduh',
                  onSelected: (v) {
                    setState(() => _selectedLight = v ? 'teduh' : null);
                    _fetchSpecies();
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Tidak Langsung'),
                  selected: _selectedLight == 'cahaya_tidak_langsung',
                  onSelected: (v) {
                    setState(() => _selectedLight = v ? 'cahaya_tidak_langsung' : null);
                    _fetchSpecies();
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Matahari Penuh'),
                  selected: _selectedLight == 'matahari_penuh',
                  onSelected: (v) {
                    setState(() => _selectedLight = v ? 'matahari_penuh' : null);
                    _fetchSpecies();
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Mudah'),
                  selected: _selectedDifficulty == 'mudah',
                  onSelected: (v) {
                    setState(() => _selectedDifficulty = v ? 'mudah' : null);
                    _fetchSpecies();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: BlocBuilder<SpeciesBloc, SpeciesState>(
              builder: (context, state) {
                if (state is SpeciesLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is SpeciesError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(state.message, textAlign: TextAlign.center),
                    ),
                  );
                }
                if (state is SpeciesLoaded) {
                  if (state.species.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Spesies tidak ditemukan. Gunakan tombol "Tambah Spesies AI" untuk membuat panduan otomatis!',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async => _fetchSpecies(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: state.species.length + (state.isFromCache ? 1 : 0),
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        if (state.isFromCache && index == 0) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: colors.wiltingAmber.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Menampilkan data offline dari cache SQLite lokal.',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          );
                        }
                        final itemIndex = state.isFromCache ? index - 1 : index;
                        final sp = state.species[itemIndex];

                        return Card(
                          child: ListTile(
                            onTap: () => _showSpeciesDetail(sp),
                            contentPadding: const EdgeInsets.all(14),
                            title: Text(
                              sp.namaUmum,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sp.namaLatin,
                                  style: const TextStyle(
                                    fontStyle: FontStyle.italic,
                                    fontSize: 12.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    TraitPill(
                                      icon: PlantTraitHelper.lightIcon(sp.kebutuhanCahaya),
                                      label: PlantTraitHelper.formatLightLabel(sp.kebutuhanCahaya),
                                    ),
                                    TraitPill(
                                      icon: Icons.water_drop_outlined,
                                      label: '${sp.intervalSiramHari}h',
                                      tone: colors.waterBlue,
                                    ),
                                    if (sp.isPetSafe)
                                      TraitPill(
                                        icon: Icons.pets_rounded,
                                        label: 'Pet-Safe',
                                        tone: colors.healthyGreen,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                          ),
                        );
                      },
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _IntervalTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;

  const _IntervalTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.bodyMedium),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ],
    );
  }
}
