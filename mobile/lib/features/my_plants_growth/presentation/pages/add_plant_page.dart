import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../species_spots/domain/entities/house_spot_entity.dart';
import '../../../species_spots/domain/entities/species_entity.dart';
import '../../../species_spots/presentation/bloc/species_bloc.dart';
import '../../../species_spots/presentation/bloc/spots_bloc.dart';
import '../bloc/plants_bloc.dart';

class AddPlantPage extends StatefulWidget {
  final int? initialSpeciesId;
  final String? initialNickname;
  final String? initialPhotoPath;

  const AddPlantPage({
    super.key,
    this.initialSpeciesId,
    this.initialNickname,
    this.initialPhotoPath,
  });

  @override
  State<AddPlantPage> createState() => _AddPlantPageState();
}

class _AddPlantPageState extends State<AddPlantPage> {
  final _formKey = GlobalKey<FormState>();
  final _nicknameController = TextEditingController();
  final _heightController = TextEditingController();
  final _captionController = TextEditingController();

  SpeciesEntity? _selectedSpecies;
  HouseSpotEntity? _selectedSpot;
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    if (widget.initialNickname != null && widget.initialNickname!.isNotEmpty) {
      _nicknameController.text = widget.initialNickname!;
    }
    if (widget.initialPhotoPath != null && widget.initialPhotoPath!.isNotEmpty) {
      _photoPath = widget.initialPhotoPath;
    }
    context.read<SpeciesBloc>().add(const SpeciesLoadRequested());
    context.read<SpotsBloc>().add(const SpotsLoadRequested());
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _heightController.dispose();
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked != null) {
      setState(() => _photoPath = picked.path);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSpecies == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih spesies tanaman terlebih dahulu.')),
      );
      return;
    }

    final parsedHeight = double.tryParse(_heightController.text.trim());
    context.read<PlantsBloc>().add(
          PlantCreateRequested(
            speciesId: _selectedSpecies!.id,
            spotId: _selectedSpot?.id,
            namaPanggilan: _nicknameController.text.trim(),
            tinggiCm: parsedHeight,
            caption: _captionController.text.trim(),
            localPhotoPath: _photoPath,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Tanaman Baru')),
      body: BlocConsumer<PlantsBloc, PlantsState>(
        listener: (context, state) {
          if (state is PlantCreatedSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${state.plant.namaPanggilan} ditambahkan ke kebun!')),
            );
            context.pop(true);
          } else if (state is PlantsError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: colors.pestRed),
            );
          }
        },
        builder: (context, plantState) {
          final isSubmitting = plantState is PlantsLoading;

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                GestureDetector(
                  onTap: () => _pickPhoto(ImageSource.camera),
                  child: Container(
                    height: 190,
                    decoration: BoxDecoration(
                      color: colors.softSageSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: colors.cardBorder),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _photoPath != null
                        ? (kIsWeb
                            ? Image.network(_photoPath!, fit: BoxFit.cover)
                            : Image.file(File(_photoPath!), fit: BoxFit.cover))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_a_photo_rounded,
                                size: 42,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Ambil Foto Pertama Tanaman',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              TextButton.icon(
                                onPressed: () => _pickPhoto(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined, size: 18),
                                label: const Text('Atau Pilih dari Galeri'),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                BlocBuilder<SpeciesBloc, SpeciesState>(
                  builder: (context, spState) {
                    final speciesList =
                        spState is SpeciesLoaded ? spState.species : <SpeciesEntity>[];
                    if (_selectedSpecies == null &&
                        widget.initialSpeciesId != null &&
                        speciesList.isNotEmpty) {
                      final matches =
                          speciesList.where((s) => s.id == widget.initialSpeciesId).toList();
                      if (matches.isNotEmpty) {
                        _selectedSpecies = matches.first;
                      }
                    }
                    return DropdownButtonFormField<SpeciesEntity>(
                      initialValue: _selectedSpecies,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Pilih Spesies dari Katalog',
                        prefixIcon: Icon(Icons.eco_outlined),
                      ),
                      items: speciesList
                          .map(
                            (sp) => DropdownMenuItem<SpeciesEntity>(
                              value: sp,
                              child: Text('${sp.namaUmum} (${sp.namaLatin})'),
                            ),
                          )
                          .toList(),
                      onChanged: (val) => setState(() {
                        _selectedSpecies = val;
                        if (_nicknameController.text.isEmpty && val != null) {
                          _nicknameController.text = val.namaUmum;
                        }
                      }),
                    );
                  },
                ),
                const SizedBox(height: 14),
                BlocBuilder<SpotsBloc, SpotsState>(
                  builder: (context, spotState) {
                    final spots =
                        spotState is SpotsLoaded ? spotState.spots : <HouseSpotEntity>[];
                    return DropdownButtonFormField<HouseSpotEntity>(
                      initialValue: _selectedSpot,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Lokasi di Rumah (opsional)',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                      items: spots
                          .map(
                            (s) => DropdownMenuItem<HouseSpotEntity>(
                              value: s,
                              child: Text(
                                '${s.namaLokasi}${s.isSemiOutdoor ? ' (Semi-Outdoor)' : ''}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) => setState(() => _selectedSpot = val),
                    );
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nicknameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Panggilan Tanaman',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nama panggilan wajib diisi' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _heightController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Tinggi Awal cm (opsional)',
                    prefixIcon: Icon(Icons.height_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _captionController,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Awal Plant Diary (opsional)',
                    prefixIcon: Icon(Icons.edit_note_rounded),
                  ),
                ),
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: isSubmitting ? null : _submit,
                  child: isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Simpan & Aktifkan Jadwal'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
