import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/theme/app_theme.dart';

class PlantPhotoView extends StatelessWidget {
  final String? networkUrl;
  final String? localPath;
  final BoxFit fit;

  const PlantPhotoView({
    super.key,
    this.networkUrl,
    this.localPath,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    if (!kIsWeb &&
        localPath != null &&
        localPath!.isNotEmpty &&
        File(localPath!).existsSync()) {
      return Image.file(
        File(localPath!),
        fit: fit,
        width: double.infinity,
        height: double.infinity,
      );
    }

    final resolved = ApiConstants.resolveMediaUrl(networkUrl);
    if (resolved.isEmpty) {
      return Container(
        color: colors.softSageSurface,
        child: Center(
          child: Icon(
            Icons.local_florist_rounded,
            size: 38,
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.65),
          ),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: resolved,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      placeholder: (_, _) => Container(color: colors.softSageSurface),
      errorWidget: (_, _, _) => Container(
        color: colors.softSageSurface,
        child: const Center(child: Icon(Icons.broken_image_outlined)),
      ),
    );
  }
}
