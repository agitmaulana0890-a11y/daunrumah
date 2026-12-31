import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/species_bloc.dart';
import '../widgets/species_badges.dart';

class AddCustomSpeciesPage extends StatefulWidget {
  const AddCustomSpeciesPage({super.key});

  @override
  State<AddCustomSpeciesPage> createState() => _AddCustomSpeciesPageState();
}

class _AddCustomSpeciesPageState extends State<AddCustomSpeciesPage> {
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<SpeciesBloc>().add(const SpeciesResetGeneratedState());
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _generateProfile() {
    final name = _nameController.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nama tanaman minimal 2 karakter.')),
      );
      return;
    }
    context.read<SpeciesBloc>().add(SpeciesGenerateProfileRequested(name));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Spesies via Gemini AI')),
      body: BlocConsumer<SpeciesBloc, SpeciesState>(
        listener: (context, state) {
          if (state is SpeciesError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: colors.pestRed),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is SpeciesLoading;
          final generated = state is SpeciesProfileGenerated ? state.generatedSpecies : null;

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Tanaman belum ada di katalog?',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Ketik nama tanaman hias apa saja dan Gemini 2.5 Flash akan membuat profil perawatan terstruktur lalu menyimpannya ke database.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameController,
                  enabled: !isLoading,
                  decoration: const InputDecoration(
                    labelText: 'Nama Tanaman Hias (misal: Philodendron Spiritus Sancti)',
                    prefixIcon: Icon(Icons.local_florist_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: isLoading ? null : _generateProfile,
                  icon: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.auto_awesome_rounded),
                  label: Text(
                    isLoading ? 'Menyusun Profil AI...' : 'Generate Profil Perawatan AI',
                  ),
                ),
                if (generated != null) ...[
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.check_circle_rounded, color: colors.healthyGreen),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Tersimpan ke Katalog Spesies',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: colors.healthyGreen,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 22),
                          Text(generated.namaUmum, style: Theme.of(context).textTheme.titleLarge),
                          const SizedBox(height: 2),
                          Text(
                            generated.namaLatin,
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              TraitPill(
                                icon: PlantTraitHelper.lightIcon(generated.kebutuhanCahaya),
                                label: PlantTraitHelper.formatLightLabel(generated.kebutuhanCahaya),
                              ),
                              TraitPill(
                                icon: Icons.water_drop_rounded,
                                label: 'Siram / ${generated.intervalSiramHari} hari',
                                tone: colors.waterBlue,
                              ),
                              TraitPill(
                                icon: Icons.spa_rounded,
                                label: 'Pupuk / ${generated.intervalPupukHari} hari',
                                tone: colors.healthyGreen,
                              ),
                              TraitPill(
                                icon: generated.isPetSafe
                                    ? Icons.pets_rounded
                                    : Icons.warning_amber_rounded,
                                label: generated.isPetSafe ? 'Pet-Safe' : 'Tidak Pet-Safe',
                                tone: generated.isPetSafe
                                    ? colors.healthyGreen
                                    : colors.wiltingAmber,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Panduan Perawatan',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            generated.panduanPerawatan,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => context.pop(true),
                              icon: const Icon(Icons.library_books_rounded),
                              label: const Text('Selesai & Kembali ke Katalog'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
