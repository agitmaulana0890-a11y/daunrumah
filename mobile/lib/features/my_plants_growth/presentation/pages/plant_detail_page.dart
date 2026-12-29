import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/before_after_slider.dart';
import '../../../../core/widgets/health_status_badge.dart';
import '../../../care_calendar_logs/presentation/bloc/care_log_bloc.dart';
import '../../../ai_scanner_family/presentation/widgets/family_care_bottom_sheet.dart';
import '../../domain/entities/plant_timeline_entity.dart';
import '../../domain/entities/user_plant_entity.dart';
import '../bloc/plant_detail_bloc.dart';
import '../widgets/one_tap_care_bar.dart';
import '../widgets/plant_photo_view.dart';

class PlantDetailPage extends StatefulWidget {
  final int plantId;
  final UserPlantEntity? initialPlant;

  const PlantDetailPage({
    super.key,
    required this.plantId,
    this.initialPlant,
  });

  @override
  State<PlantDetailPage> createState() => _PlantDetailPageState();
}

class _PlantDetailPageState extends State<PlantDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<PlantDetailBloc>().add(PlantDetailLoadRequested(widget.plantId));
  }

  void _showQrPotModal(String plantName) {
    final qrPayload = 'daunrumah://plant/${widget.plantId}';
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('QR Label Pot: $plantName'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: QrImageView(
                  data: qrPayload,
                  version: QrVersions.auto,
                  size: 200,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                qrPayload,
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                'Tempelkan kode QR ini pada pot untuk akses cepat riwayat & penyiraman.',
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openUpdateGrowthPhotoModal() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Ambil Foto dari Kamera'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Pilih Foto dari Galeri'),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    final picked = await picker.pickImage(source: source, imageQuality: 85);
    if (picked == null || !mounted) return;

    final captionCtrl = TextEditingController();
    final heightCtrl = TextEditingController();
    String selectedHealth = 'Healthy';

    await showModalBottomSheet<void>(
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
                  Text('Update Foto Pertumbuhan', style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: ['Healthy', 'Wilting', 'Pest'].map((status) {
                      return ChoiceChip(
                        label: Text(status),
                        selected: selectedHealth == status,
                        onSelected: (_) => setSheetState(() => selectedHealth = status),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: captionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Caption / Catatan Pertumbuhan',
                      prefixIcon: Icon(Icons.edit_note_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: heightCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Tinggi Terbaru cm (opsional)',
                      prefixIcon: Icon(Icons.height_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<PlantDetailBloc>().add(
                            PlantGrowthPhotoUploadRequested(
                              userPlantId: widget.plantId,
                              localPhotoPath: picked.path,
                              caption: captionCtrl.text.trim(),
                              statusKesehatan: selectedHealth,
                              tinggiCm: double.tryParse(heightCtrl.text.trim()),
                            ),
                          );
                      Navigator.of(ctx).pop();
                    },
                    child: const Text('Simpan Foto Progres'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openBeforeAfterDialog(List<TimelineEventEntity> photos) {
    if (photos.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Minimal dibutuhkan 2 foto pertumbuhan untuk membandingkan.')),
      );
      return;
    }

    // Oldest vs newest by default
    final sorted = [...photos]..sort((a, b) => a.eventTime.compareTo(b.eventTime));
    TimelineEventEntity beforePhoto = sorted.first;
    TimelineEventEntity afterPhoto = sorted.last;
    final df = DateFormat('d MMM yyyy', 'id_ID');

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
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Bandingkan Pertumbuhan (Before–After)',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<TimelineEventEntity>(
                          initialValue: beforePhoto,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Foto Awal'),
                          items: sorted
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(df.format(p.eventTime.toLocal())),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setSheetState(() => beforePhoto = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<TimelineEventEntity>(
                          initialValue: afterPhoto,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Foto Terbaru'),
                          items: sorted
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(df.format(p.eventTime.toLocal())),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setSheetState(() => afterPhoto = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  BeforeAfterSlider(
                    beforeImage: beforePhoto.displayImageSource!,
                    afterImage: afterPhoto.displayImageSource!,
                    beforeLabel: df.format(beforePhoto.eventTime.toLocal()),
                    afterLabel: df.format(afterPhoto.eventTime.toLocal()),
                    height: 290,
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

    return DefaultTabController(
      length: 2,
      child: BlocConsumer<PlantDetailBloc, PlantDetailState>(
        listener: (context, state) {
          if (state is PlantDetailLoaded && state.feedbackMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.feedbackMessage!)),
            );
          } else if (state is PlantDetailError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: colors.pestRed),
            );
          }
        },
        builder: (context, state) {
          final loaded = state is PlantDetailLoaded ? state : null;
          final bundle = loaded?.bundle;
          final plantName =
              bundle?.namaPanggilan ?? widget.initialPlant?.namaPanggilan ?? 'Detail Tanaman';
          final speciesName =
              bundle?.speciesNamaUmum ?? widget.initialPlant?.speciesNamaUmum ?? '';
          final latinName =
              bundle?.speciesNamaLatin ?? widget.initialPlant?.speciesNamaLatin ?? '';
          final health =
              bundle?.statusKesehatan ?? widget.initialPlant?.statusKesehatan ?? 'Healthy';
          final heroUrl = widget.initialPlant?.fotoTerbaruUrl ??
              (bundle?.growthPhotos.isNotEmpty == true
                  ? bundle!.growthPhotos.first.fotoUrl
                  : null);
          final heroLocal = widget.initialPlant?.localPhotoPath ??
              (bundle?.growthPhotos.isNotEmpty == true
                  ? bundle!.growthPhotos.first.localFilePath
                  : null);

          return BlocListener<CareLogBloc, CareLogState>(
            listener: (context, careState) {
              if (careState is CareLogSuccess && careState.result.userPlantId == widget.plantId) {
                context.read<PlantDetailBloc>().add(PlantDetailLoadRequested(widget.plantId));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      careState.result.isQueuedOffline
                          ? 'Catatan perawatan disimpan offline.'
                          : 'Perawatan berhasil dicatat!',
                    ),
                  ),
                );
              }
            },
            child: Scaffold(
              appBar: AppBar(
                title: Text(plantName),
                actions: [
                  IconButton(
                    tooltip: 'Tampilkan QR Label Pot',
                    icon: const Icon(Icons.qr_code_2_rounded),
                    onPressed: () => _showQrPotModal(plantName),
                  ),
                  IconButton(
                    tooltip: 'Titip Rawat Keluarga',
                    icon: const Icon(Icons.group_add_outlined),
                    onPressed: () => showFamilyCareBottomSheet(
                      context,
                      plantId: widget.plantId,
                      existingShareCode:
                          loaded?.sharedFamilyCode ?? widget.initialPlant?.familyShareCode,
                      onJoinedFamilyPlant: () => context
                          .read<PlantDetailBloc>()
                          .add(PlantDetailLoadRequested(widget.plantId)),
                    ),
                  ),
                ],
              ),
              body: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 108,
                            height: 108,
                            child: Hero(
                              tag: 'plant-hero-${widget.plantId}',
                              child: PlantPhotoView(
                                networkUrl: heroUrl,
                                localPath: heroLocal,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(plantName, style: Theme.of(context).textTheme.titleMedium),
                                  Text(
                                    '$speciesName${latinName.isNotEmpty ? ' ($latinName)' : ''}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          fontStyle: FontStyle.italic,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    children: [
                                      HealthStatusBadge(status: health, compact: true),
                                      if (loaded?.sharedFamilyCode != null)
                                        Chip(
                                          label: Text(
                                            'Kode: ${loaded!.sharedFamilyCode}',
                                            style: const TextStyle(fontSize: 11),
                                          ),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const TabBar(
                    tabs: [
                      Tab(text: 'Perawatan & Aksi'),
                      Tab(text: 'Growth Timeline'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // Tab 1: Care actions & Before-After button
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            OneTapCareBar(userPlantId: widget.plantId),
                            const SizedBox(height: 18),
                            ElevatedButton.icon(
                              onPressed: loaded?.isUploadingPhoto == true
                                  ? null
                                  : _openUpdateGrowthPhotoModal,
                              icon: loaded?.isUploadingPhoto == true
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.add_a_photo_rounded),
                              label: const Text('Update Foto Pertumbuhan'),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: bundle == null
                                  ? null
                                  : () => _openBeforeAfterDialog(bundle.growthPhotos),
                              icon: const Icon(Icons.compare_rounded),
                              label: const Text('Bandingkan Pertumbuhan (Before–After)'),
                            ),
                          ],
                        ),

                        // Tab 2: Vertical Chronological Growth Timeline
                        state is PlantDetailLoading
                            ? const Center(child: CircularProgressIndicator())
                            : bundle == null || bundle.timeline.isEmpty
                                ? Center(
                                    child: Text(
                                      'Belum ada riwayat foto atau perawatan.',
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.all(16),
                                    itemCount: bundle.timeline.length,
                                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                                    itemBuilder: (context, index) {
                                      final item = bundle.timeline[index];
                                      return _TimelineEventCard(event: item);
                                    },
                                  ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TimelineEventCard extends StatelessWidget {
  final TimelineEventEntity event;

  const _TimelineEventCard({required this.event});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;
    final dateText = DateFormat('d MMM yyyy • HH:mm', 'id_ID').format(event.eventTime.toLocal());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  event.isGrowthPhoto ? Icons.photo_camera_rounded : Icons.check_circle_rounded,
                  size: 18,
                  color: event.isGrowthPhoto ? Theme.of(context).colorScheme.primary : colors.waterBlue,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    event.isGrowthPhoto
                        ? 'Foto Pertumbuhan'
                        : 'Perawatan: ${event.jenisPerawatan ?? '-'}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (event.isPendingSync)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(Icons.cloud_upload_outlined, size: 16, color: colors.wiltingAmber),
                  ),
                Text(
                  dateText,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11.5),
                ),
              ],
            ),
            if (event.isGrowthPhoto && event.displayImageSource != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: PlantPhotoView(
                    networkUrl: event.fotoUrl,
                    localPath: event.localFilePath,
                  ),
                ),
              ),
            ],
            if (event.caption != null && event.caption!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(event.caption!),
            ],
            if (event.catatan != null && event.catatan!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(event.catatan!),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                if (event.statusKesehatan != null) ...[
                  HealthStatusBadge(status: event.statusKesehatan!, compact: true),
                  const SizedBox(width: 8),
                ],
                if (event.tinggiCm != null)
                  Text(
                    'Tinggi: ${event.tinggiCm!.toStringAsFixed(1)} cm',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                  ),
                const Spacer(),
                Text(
                  'oleh ${event.actorNama}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
