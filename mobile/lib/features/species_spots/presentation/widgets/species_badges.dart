import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class PlantTraitHelper {
  PlantTraitHelper._();

  static String formatLightLabel(String light) {
    switch (light) {
      case 'teduh':
        return 'Teduh';
      case 'matahari_penuh':
        return 'Matahari Penuh';
      case 'cahaya_tidak_langsung':
      default:
        return 'Cahaya Tidak Langsung';
    }
  }

  static IconData lightIcon(String light) {
    switch (light) {
      case 'teduh':
        return Icons.nights_stay_outlined;
      case 'matahari_penuh':
        return Icons.wb_sunny_rounded;
      case 'cahaya_tidak_langsung':
      default:
        return Icons.wb_twilight_rounded;
    }
  }

  static String formatDifficulty(String diff) {
    switch (diff) {
      case 'sulit':
        return 'Sulit';
      case 'sedang':
        return 'Sedang';
      case 'mudah':
      default:
        return 'Mudah';
    }
  }
}

class TraitPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? tone;

  const TraitPill({
    super.key,
    required this.icon,
    required this.label,
    this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;
    final effectiveTone = tone ?? Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: effectiveTone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: effectiveTone),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: effectiveTone,
            ),
          ),
        ],
      ),
    );
  }
}
