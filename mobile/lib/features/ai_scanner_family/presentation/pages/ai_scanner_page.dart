import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/health_status_badge.dart';
import '../../../marketplace_nursery/data/models/marketplace_models.dart';
import '../../../my_plants_growth/domain/entities/user_plant_entity.dart';
import '../../../my_plants_growth/presentation/bloc/plants_bloc.dart';
import '../../../species_spots/presentation/bloc/species_bloc.dart';
import '../../../species_spots/presentation/widgets/species_badges.dart';
import '../../domain/entities/ai_scan_entities.dart';
import '../bloc/ai_scanner_bloc.dart';

enum AiScanMode { identify, diagnose }

class AiScannerPage extends StatefulWidget {
  const AiScannerPage({super.key});

  @override
  State<AiScannerPage> createState() => _AiScannerPageState();
}

class _AiScannerPageState extends State<AiScannerPage> {
  CameraController? _cameraController;
  bool _cameraReady = false;
  String? _cameraError;

  AiScanMode _mode = AiScanMode.identify;
  UserPlantEntity? _selectedPlantForDiagnosis;
  bool _autoUpdateHealthStatus = true;

  @override
  void initState() {
    super.initState();
    _initCamera();
    context.read<PlantsBloc>().add(const PlantsHomeLoadRequested());
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) setState(() => _cameraError = 'Kamera tidak tersedia pada perangkat.');
        return;
      }
      final backCam = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final ctrl = CameraController(backCam, ResolutionPreset.high, enableAudio: false);
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      setState(() {
        _cameraController = ctrl;
        _cameraReady = true;
      });
    } catch (err) {
      if (mounted) {
        setState(() => _cameraError = 'Kamera tidak dapat diakses. Gunakan tombol Galeri.');
      }
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _captureAndSubmit() async {
    String? filePath;
    if (_cameraReady && _cameraController != null) {
      final xFile = await _cameraController!.takePicture();
      filePath = xFile.path;
    } else {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      filePath = picked?.path;
    }

    if (filePath != null && mounted) {
      _dispatchScan(filePath);
    }
  }

  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null && mounted) {
      _dispatchScan(picked.path);
    }
  }

  void _dispatchScan(String filePath) {
    if (_mode == AiScanMode.identify) {
      context.read<AiScannerBloc>().add(AiIdentifySubmitted(filePath));
    } else {
      context.read<AiScannerBloc>().add(
            AiDiagnoseSubmitted(
              localPhotoPath: filePath,
              userPlantId: _selectedPlantForDiagnosis?.id,
              updatePlantStatus: _selectedPlantForDiagnosis != null && _autoUpdateHealthStatus,
            ),
          );
    }
  }

  void _showIdentifyResultSheet(PlantIdentificationResultEntity res) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          maxChildSize: 0.94,
          builder: (_, scrollCtrl) {
            return ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(res.namaUmum, style: Theme.of(sheetCtx).textTheme.headlineMedium),
                          Text(
                            res.namaLatin,
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                    Chip(
                      label: Text(
                        '${res.confidenceScore.toStringAsFixed(0)}% Cocok',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TraitPill(
                      icon: PlantTraitHelper.lightIcon(res.kebutuhanCahaya),
                      label: PlantTraitHelper.formatLightLabel(res.kebutuhanCahaya),
                    ),
                    TraitPill(
                      icon: Icons.bar_chart_rounded,
                      label: 'Kesulitan: ${PlantTraitHelper.formatDifficulty(res.tingkatKesulitan)}',
                      tone: colors.soilBrown,
                    ),
                    TraitPill(
                      icon: Icons.water_drop_rounded,
                      label: 'Siram / ${res.intervalSiramHari} hari',
                      tone: colors.waterBlue,
                    ),
                    TraitPill(
                      icon: res.isPetSafe ? Icons.pets_rounded : Icons.warning_amber_rounded,
                      label: res.isPetSafe ? 'Pet-Safe' : 'Tidak Pet-Safe',
                      tone: res.isPetSafe ? colors.healthyGreen : colors.wiltingAmber,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('Tips Perawatan', style: Theme.of(sheetCtx).textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(res.tipsPerawatan, style: Theme.of(sheetCtx).textTheme.bodyLarge),
                const SizedBox(height: 20),

                // 3 Quick Action Buttons
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    context.push(
                      AppRoutes.addPlant,
                      extra: {
                        'speciesId': res.speciesId,
                        'nickname': res.namaUmum,
                        'photoPath': res.localPhotoPath,
                      },
                    );
                  },
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: const Text('Tambahkan ke Koleksi Saya'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetCtx).pop();
                    _showMatchingNurserySeedlings(res);
                  },
                  icon: const Icon(Icons.storefront_rounded),
                  label: Text(
                    'Cari Bibitnya di Mitra Nursery (${res.matchingSeedlings.length})',
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    if (res.speciesId != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${res.namaUmum} sudah terdaftar di Ensiklopedia.'),
                        ),
                      );
                    } else {
                      context
                          .read<SpeciesBloc>()
                          .add(SpeciesGenerateProfileRequested(res.namaUmum));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Menyimpan ${res.namaUmum} ke Ensiklopedia...'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Simpan ke Ensiklopedia'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showMatchingNurserySeedlings(PlantIdentificationResultEntity res) {
    if (res.matchingSeedlings.isEmpty) {
      context.go('${AppRoutes.customerMarketplace}?search=${Uri.encodeComponent(res.namaUmum)}');
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ListView.separated(
        padding: const EdgeInsets.all(18),
        shrinkWrap: true,
        itemCount: res.matchingSeedlings.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, idx) {
          final item = res.matchingSeedlings[idx];
          return Card(
            child: ListTile(
              title: Text(
                (item['judul_bibit'] as String?) ?? '',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${item['nama_nursery']} (${item['nursery_kota']}) • Stok: ${item['stok']}',
              ),
              trailing: Text(
                'Rp ${item['harga']}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                final listing = SeedlingListingModel.fromJson(item);
                context.push(AppRoutes.listingDetailPath(listing.id), extra: listing);
              },
            ),
          );
        },
      ),
    );
  }

  void _showDiagnoseResultSheet(LeafDiagnosisResultEntity res) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(res.hasilDiagnosa, style: Theme.of(ctx).textTheme.titleLarge),
                  ),
                  HealthStatusBadge(status: res.statusKesehatanDisarankan),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Tingkat keyakinan AI: ${res.tingkatKeyakinan.toStringAsFixed(0)}%',
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              Text('Langkah Penanganan', style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(res.saranPenanganan, style: Theme.of(ctx).textTheme.bodyLarge),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dual-Mode AI Scanner'),
        actions: [
          IconButton(
            tooltip: 'Riwayat Pemindaian',
            icon: const Icon(Icons.history_rounded),
            onPressed: () => context.push(AppRoutes.scanHistory),
          ),
        ],
      ),
      body: BlocConsumer<AiScannerBloc, AiScannerState>(
        listener: (context, state) {
          if (state is AiScannerError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: colors.pestRed),
            );
          } else if (state is AiIdentifySuccess) {
            _showIdentifyResultSheet(state.result);
          } else if (state is AiDiagnoseSuccess) {
            _showDiagnoseResultSheet(state.result);
          }
        },
        builder: (context, state) {
          final isProcessing = state is AiScannerProcessing;

          return Column(
            children: [
              if (_mode == AiScanMode.diagnose)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: BlocBuilder<PlantsBloc, PlantsState>(
                    builder: (context, plantState) {
                      final plants =
                          plantState is PlantsLoaded ? plantState.plants : <UserPlantEntity>[];
                      return Column(
                        children: [
                          DropdownButtonFormField<UserPlantEntity?>(
                            initialValue: _selectedPlantForDiagnosis,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Pilih Tanaman Koleksi (Opsional)',
                              prefixIcon: Icon(Icons.local_florist_outlined),
                            ),
                            items: [
                              const DropdownMenuItem<UserPlantEntity?>(
                                value: null,
                                child: Text('Tanaman umum / tanpa tautan koleksi'),
                              ),
                              ...plants.map(
                                (p) => DropdownMenuItem<UserPlantEntity?>(
                                  value: p,
                                  child: Text('${p.namaPanggilan} (${p.speciesNamaUmum})'),
                                ),
                              ),
                            ],
                            onChanged: (v) => setState(() => _selectedPlantForDiagnosis = v),
                          ),
                          if (_selectedPlantForDiagnosis != null)
                            SwitchListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Perbarui status kesehatan tanaman otomatis'),
                              value: _autoUpdateHealthStatus,
                              onChanged: (v) => setState(() => _autoUpdateHealthStatus = v),
                            ),
                        ],
                      );
                    },
                  ),
                ),

              // Live Camera Preview
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_cameraReady && _cameraController != null)
                          CameraPreview(_cameraController!)
                        else
                          Container(
                            color: colors.softSageSurface,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.camera_enhance_rounded,
                                      size: 56,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _cameraError ?? 'Menyiapkan pratinjau kamera...',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        if (isProcessing)
                          Container(
                            color: Colors.black.withValues(alpha: 0.6),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CircularProgressIndicator(color: Colors.white),
                                  const SizedBox(height: 14),
                                  Text(
                                    state.message,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom Mode Switcher & Capture Controls
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  children: [
                    SegmentedButton<AiScanMode>(
                      segments: const [
                        ButtonSegment(
                          value: AiScanMode.identify,
                          icon: Icon(Icons.search_rounded),
                          label: Text('Identifikasi'),
                        ),
                        ButtonSegment(
                          value: AiScanMode.diagnose,
                          icon: Icon(Icons.healing_rounded),
                          label: Text('Diagnosa Daun'),
                        ),
                      ],
                      selected: {_mode},
                      onSelectionChanged: isProcessing
                          ? null
                          : (set) => setState(() => _mode = set.first),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        OutlinedButton.icon(
                          onPressed: isProcessing ? null : _pickFromGallery,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Galeri'),
                        ),
                        ElevatedButton.icon(
                          onPressed: isProcessing ? null : _captureAndSubmit,
                          icon: const Icon(Icons.camera_alt_rounded),
                          label: Text(
                            _mode == AiScanMode.identify ? 'Jepret Tanaman' : 'Foto Daun Sakit',
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
