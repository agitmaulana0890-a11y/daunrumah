import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../care_calendar_logs/presentation/bloc/care_log_bloc.dart';

class OneTapCareBar extends StatelessWidget {
  final int userPlantId;
  final int fallbackWateringDays;

  const OneTapCareBar({
    super.key,
    required this.userPlantId,
    this.fallbackWateringDays = 5,
  });

  void _quickLog(BuildContext context, String type) {
    context.read<CareLogBloc>().add(
          CareLogSubmitted(
            userPlantId: userPlantId,
            jenisPerawatan: type,
            fallbackIntervalDays: fallbackWateringDays,
          ),
        );
  }

  void _openDetailedCareSheet(BuildContext context, String type, String label) {
    final notesCtrl = TextEditingController();
    String? proofPath;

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
                  Text('Catat $label', style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Perawatan (opsional)',
                      prefixIcon: Icon(Icons.note_alt_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picker = ImagePicker();
                      final file = await picker.pickImage(
                        source: ImageSource.camera,
                        imageQuality: 80,
                      );
                      if (file != null) {
                        setSheetState(() => proofPath = file.path);
                      }
                    },
                    icon: Icon(
                      proofPath != null ? Icons.check_circle_rounded : Icons.camera_alt_outlined,
                    ),
                    label: Text(
                      proofPath != null ? 'Foto Bukti Terlampir' : 'Tambah Foto Bukti (Opsional)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<CareLogBloc>().add(
                            CareLogSubmitted(
                              userPlantId: userPlantId,
                              jenisPerawatan: type,
                              catatan: notesCtrl.text.trim(),
                              localProofPhotoPath: proofPath,
                              fallbackIntervalDays: fallbackWateringDays,
                            ),
                          );
                      Navigator.of(ctx).pop();
                    },
                    child: Text('Simpan Log $label'),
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

    return BlocBuilder<CareLogBloc, CareLogState>(
      builder: (context, state) {
        final isBusy = state is CareLogSubmitting && state.userPlantId == userPlantId;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Aksi Cepat 1-Ketuk',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  'Tahan tombol untuk catatan/foto',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11.5),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _CareActionChip(
                    icon: Icons.water_drop_rounded,
                    label: 'Siram',
                    color: colors.waterBlue,
                    disabled: isBusy,
                    onTap: () => _quickLog(context, 'watering'),
                    onLongPress: () => _openDetailedCareSheet(context, 'watering', 'Penyiraman'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CareActionChip(
                    icon: Icons.spa_rounded,
                    label: 'Pupuk',
                    color: colors.healthyGreen,
                    disabled: isBusy,
                    onTap: () => _quickLog(context, 'fertilizing'),
                    onLongPress: () =>
                        _openDetailedCareSheet(context, 'fertilizing', 'Pemupukan'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CareActionChip(
                    icon: Icons.content_cut_rounded,
                    label: 'Pangkas',
                    color: colors.soilBrown,
                    disabled: isBusy,
                    onTap: () => _quickLog(context, 'pruning'),
                    onLongPress: () =>
                        _openDetailedCareSheet(context, 'pruning', 'Pemangkasan'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _CareActionChip(
                    icon: Icons.yard_rounded,
                    label: 'Repot',
                    color: colors.wiltingAmber,
                    disabled: isBusy,
                    onTap: () => _quickLog(context, 'repotting'),
                    onLongPress: () => _openDetailedCareSheet(context, 'repotting', 'Repotting'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _CareActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool disabled;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _CareActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.disabled,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: disabled ? null : onTap,
        onLongPress: disabled ? null : onLongPress,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
