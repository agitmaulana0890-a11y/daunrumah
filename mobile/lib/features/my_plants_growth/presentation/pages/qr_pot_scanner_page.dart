import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../app_router.dart';
import '../../../../core/theme/app_theme.dart';

class QrPotScannerPage extends StatefulWidget {
  const QrPotScannerPage({super.key});

  @override
  State<QrPotScannerPage> createState() => _QrPotScannerPageState();
}

class _QrPotScannerPageState extends State<QrPotScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handledScan = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? _extractPlantId(String rawValue) {
    final trimmed = rawValue.trim();
    final uriMatch = RegExp(r'^daunrumah://plant/(\d+)$').firstMatch(trimmed);
    if (uriMatch != null) {
      return int.tryParse(uriMatch.group(1)!);
    }
    return int.tryParse(trimmed);
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handledScan) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value == null) continue;
      final plantId = _extractPlantId(value);
      if (plantId != null && plantId > 0) {
        _handledScan = true;
        _controller.stop();
        context.pushReplacement(AppRoutes.plantDetailPath(plantId));
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DaunRumahColors>() ?? DaunRumahColors.light;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Label Pot'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on_rounded),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 3,
                ),
              ),
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.softSageSurface.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colors.cardBorder),
              ),
              child: const Text(
                'Arahkan kamera ke stiker QR Label Pot DaunRumah untuk membuka riwayat & catat siram cepat.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
