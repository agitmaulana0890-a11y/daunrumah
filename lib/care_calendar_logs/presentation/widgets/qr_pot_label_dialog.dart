import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Preview and print dialog for a plant's DaunRumah QR pot label.
class QrPotLabelDialog extends StatelessWidget {
  final int plantId;
  final String plantName;

  const QrPotLabelDialog({
    super.key,
    required this.plantId,
    required this.plantName,
  });

  String get _payload => 'daunrumah://plant/$plantId';

  /// Font bawaan PDF hanya mendukung Latin-1 (emoji dll. tidak bisa dicetak).
  String get _printableName =>
      String.fromCharCodes(plantName.runes.map((r) => r <= 0xFF ? r : 0x3F));

  Future<void> _print(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await Printing.layoutPdf(
        onLayout: (format) async {
          final document = pw.Document();
          document.addPage(
            pw.Page(
              pageFormat: format,
              build: (_) => pw.Center(
                // Perkecil otomatis pada kertas/stiker kecil.
                child: pw.FittedBox(
                  fit: pw.BoxFit.scaleDown,
                  child: pw.Column(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Text(
                      'DAUNRUMAH',
                      style: pw.TextStyle(
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 12),
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: _payload,
                      width: 220,
                      height: 220,
                    ),
                    pw.SizedBox(height: 12),
                    pw.Text(_printableName, style: const pw.TextStyle(fontSize: 16)),
                    pw.Text(_payload, style: const pw.TextStyle(fontSize: 9)),
                    pw.SizedBox(height: 8),
                    pw.Text('Pindai untuk membuka detail dan perawatan tanaman.'),
                  ],
                ),
                ),
              ),
            ),
          );
          return document.save();
        },
      );
    } catch (error) {
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Gagal mencetak QR: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('QR Label Pot: $plantName'),
      // AlertDialog menghitung lebar intrinsik, sedangkan QrImageView memakai
      // LayoutBuilder. Lebar tetap di sini mencegah dialog gagal dirender.
      content: SizedBox(
        width: 300,
        child: SingleChildScrollView(
          child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: SizedBox(
              width: 200,
              height: 200,
              child: QrImageView(
                data: _payload,
                version: QrVersions.auto,
                size: 200,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SelectableText(
            _payload,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Tempelkan kode QR ini pada pot untuk akses cepat riwayat dan perawatan.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
          ),
        ],
      ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => _print(context),
          child: const Text('Cetak QR'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}
