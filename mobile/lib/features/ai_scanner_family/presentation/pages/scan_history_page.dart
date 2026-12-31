import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/entities/ai_scan_entities.dart';
import '../bloc/scan_history_bloc.dart';

class ScanHistoryPage extends StatefulWidget {
  const ScanHistoryPage({super.key});

  @override
  State<ScanHistoryPage> createState() => _ScanHistoryPageState();
}

class _ScanHistoryPageState extends State<ScanHistoryPage> {
  @override
  void initState() {
    super.initState();
    context.read<ScanHistoryBloc>().add(const ScanHistoryLoadRequested());
  }

  void _showHistoryDetail(ScanHistoryItemEntity item) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title, style: Theme.of(ctx).textTheme.titleLarge),
              if (item.subtitle != null && item.subtitle!.isNotEmpty)
                Text(
                  item.subtitle!,
                  style: const TextStyle(fontStyle: FontStyle.italic),
                ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CachedNetworkImage(
                  imageUrl: ApiConstants.resolveMediaUrl(item.fotoUrl),
                  height: 190,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                item.isIdentify ? 'Tips Perawatan' : 'Saran Penanganan',
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(item.detailText, style: Theme.of(ctx).textTheme.bodyLarge),
              const SizedBox(height: 12),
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
      appBar: AppBar(title: const Text('Riwayat Pemindaian AI')),
      body: BlocBuilder<ScanHistoryBloc, ScanHistoryState>(
        builder: (context, state) {
          if (state is ScanHistoryLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ScanHistoryError) {
            return Center(child: Text(state.message));
          }
          if (state is ScanHistoryLoaded) {
            if (state.items.isEmpty) {
              return Center(
                child: Text(
                  'Belum ada riwayat pemindaian AI.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              );
            }

            return RefreshIndicator(
              onRefresh: () async =>
                  context.read<ScanHistoryBloc>().add(const ScanHistoryLoadRequested()),
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: state.items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = state.items[index];
                  final dateStr =
                      DateFormat('d MMM yyyy • HH:mm', 'id_ID').format(item.createdAt.toLocal());

                  return Card(
                    child: ListTile(
                      onTap: () => _showHistoryDetail(item),
                      contentPadding: const EdgeInsets.all(12),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: ApiConstants.resolveMediaUrl(item.fotoUrl),
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Container(
                            width: 60,
                            height: 60,
                            color: colors.softSageSurface,
                          ),
                          errorWidget: (_, _, _) => Container(
                            width: 60,
                            height: 60,
                            color: colors.softSageSurface,
                            child: const Icon(Icons.image_not_supported_outlined),
                          ),
                        ),
                      ),
                      title: Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (item.subtitle != null && item.subtitle!.isNotEmpty)
                            Text(
                              item.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12),
                            ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (item.isIdentify
                                          ? colors.healthyGreen
                                          : colors.wiltingAmber)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  item.isIdentify ? 'Plant ID' : 'Diagnosa Daun',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: item.isIdentify
                                        ? colors.healthyGreen
                                        : colors.wiltingAmber,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${item.score.toStringAsFixed(0)}%',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                              ),
                              const Spacer(),
                              Text(dateStr, style: const TextStyle(fontSize: 11)),
                            ],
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
