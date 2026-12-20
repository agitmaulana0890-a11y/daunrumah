import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/health_status_badge.dart';
import '../../../../injection_container.dart';
import '../bloc/family_care_bloc.dart';

Future<void> showFamilyCareBottomSheet(
  BuildContext context, {
  int? plantId,
  String? existingShareCode,
  VoidCallback? onJoinedFamilyPlant,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      return BlocProvider<FamilyCareBloc>(
        create: (_) {
          final bloc = sl<FamilyCareBloc>();
          if (existingShareCode != null && existingShareCode.isNotEmpty) {
            bloc.add(FamilyStreamWatchRequested(existingShareCode));
          }
          return bloc;
        },
        child: _FamilyCareSheetContent(
          plantId: plantId,
          existingShareCode: existingShareCode,
          onJoinedFamilyPlant: onJoinedFamilyPlant,
        ),
      );
    },
  );
}

class _FamilyCareSheetContent extends StatefulWidget {
  final int? plantId;
  final String? existingShareCode;
  final VoidCallback? onJoinedFamilyPlant;

  const _FamilyCareSheetContent({
    this.plantId,
    this.existingShareCode,
    this.onJoinedFamilyPlant,
  });

  @override
  State<_FamilyCareSheetContent> createState() => _FamilyCareSheetContentState();
}

class _FamilyCareSheetContentState extends State<_FamilyCareSheetContent> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return BlocConsumer<FamilyCareBloc, FamilyCareState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage!), backgroundColor: colors.pestRed),
          );
        } else if (state.feedbackMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.feedbackMessage!)),
          );
        }
        if (state.joinedSuccess) {
          widget.onJoinedFamilyPlant?.call();
        }
      },
      builder: (context, state) {
        final activeCode = state.activeShareCode ?? widget.existingShareCode;
        final rt = state.realtimePlant;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.group_rounded, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 10),
                    Text(
                      'Mode Titip Rawat Keluarga',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Bagikan kode atau masukkan kode tanaman keluarga untuk sinkronisasi perawatan real-time via Cloud Firestore.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),

                if (widget.plantId != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.softSageSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Bagikan Tanaman Ini',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        if (activeCode != null && activeCode.isNotEmpty)
                          Row(
                            children: [
                              Expanded(
                                child: SelectableText(
                                  activeCode,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Salin Kode',
                                icon: const Icon(Icons.copy_rounded),
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: activeCode));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Kode disalin ke clipboard.')),
                                  );
                                },
                              ),
                            ],
                          )
                        else
                          ElevatedButton.icon(
                            onPressed: state.isLoading
                                ? null
                                : () => context
                                    .read<FamilyCareBloc>()
                                    .add(FamilyGenerateCodeRequested(widget.plantId!)),
                            icon: const Icon(Icons.share_rounded),
                            label: const Text('Buat Kode Berbagi Keluarga'),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                Text(
                  'Gabung Rawat Tanaman Keluarga',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Masukkan Kode (misal: DR-A1B2C3D4)',
                          prefixIcon: Icon(Icons.vpn_key_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: state.isLoading
                          ? null
                          : () {
                              final code = _codeController.text.trim();
                              if (code.isEmpty) return;
                              context.read<FamilyCareBloc>().add(FamilyJoinCodeSubmitted(code));
                            },
                      child: state.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Gabung'),
                    ),
                  ],
                ),

                if (rt != null) ...[
                  const SizedBox(height: 18),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.sensors_rounded, color: colors.healthyGreen, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                'Status Real-Time Keluarga',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: colors.healthyGreen,
                                ),
                              ),
                              const Spacer(),
                              HealthStatusBadge(status: rt.statusKesehatan, compact: true),
                            ],
                          ),
                          const Divider(height: 18),
                          Text(
                            '${rt.namaPanggilan} (${rt.speciesName})',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          if (rt.lastCareType != null && rt.lastCareBy != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Terakhir ${rt.lastCareType} oleh ${rt.lastCareBy}'
                              '${rt.lastCareAt != null ? ' • ${DateFormat('d MMM HH:mm', 'id_ID').format(rt.lastCareAt!.toLocal())}' : ''}',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                          if (rt.nextWateringAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Jadwal siram berikutnya: ${DateFormat('d MMM yyyy', 'id_ID').format(rt.nextWateringAt!.toLocal())}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: colors.waterBlue,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
