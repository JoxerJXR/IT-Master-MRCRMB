import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

/// Creates a clean, high-resolution PNG of a QR code (without app UI).
class QrExport {
  static Future<Uint8List> _render(String data) async {
    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.H,
      gapless: true,
    );
    final imageData = await painter.toImageData(
      1600,
      format: ui.ImageByteFormat.png,
    );
    if (imageData == null) {
      throw StateError('Не удалось сформировать изображение QR-кода');
    }
    return imageData.buffer.asUint8List();
  }

  static String _safeFileName(String value) {
    final cleaned = value
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\\s+'), '_')
        .trim();
    return cleaned.isEmpty ? 'qr_code' : cleaned;
  }

  /// Opens Android's system file picker so the user chooses where to save PNG.
  static Future<void> download(
    BuildContext context, {
    required String data,
    required String fileName,
  }) async {
    try {
      final bytes = await _render(data);
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Сохранить QR-код',
        fileName: '${_safeFileName(fileName)}.png',
        type: FileType.custom,
        allowedExtensions: const ['png'],
        bytes: bytes,
      );
      if (!context.mounted || savedPath == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QR-код сохранён в выбранное место')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить QR-код: $error')),
      );
    }
  }

  /// Shares the PNG itself through Android's standard share sheet.
  static Future<void> share(
    BuildContext context, {
    required String data,
    required String fileName,
    String? text,
  }) async {
    try {
      final bytes = await _render(data);
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/${_safeFileName(fileName)}.png',
      );
      await file.writeAsBytes(bytes, flush: true);
      if (!context.mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: text,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось поделиться QR-кодом: $error')),
      );
    }
  }
}
