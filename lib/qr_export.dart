import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

/// Экспортирует QR отдельно или вместе с полной карточкой объекта в PDF.
class QrExport {
  static Future<Uint8List> _render(String data) async {
    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.H,
      gapless: true,
    );
    final imageData = await painter.toImageData(1600, format: ui.ImageByteFormat.png);
    if (imageData == null) throw StateError('Не удалось сформировать изображение QR-кода');
    return imageData.buffer.asUint8List();
  }

  static String _safeFileName(String value) => value
      .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
      .replaceAll(RegExp(r'\\s+'), '_')
      .trim()
      .replaceAll(RegExp(r'^_+|_+$'), '');

  static Future<Uint8List> _renderCard({
    required String data,
    required String title,
    required Map<String, String> fields,
  }) async {
    final qr = await _render(data);
    final fontData = await rootBundle.load('assets/fonts/DejaVuSans.ttf');
    final font = pw.Font.ttf(fontData);
    final document = pw.Document();
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      theme: pw.ThemeData.withFont(base: font, bold: font),
      build: (_) => [
        pw.Text('IT-Мастер · Карточка объекта',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Text(title, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 18),
        pw.Center(child: pw.Image(pw.MemoryImage(qr), width: 210, height: 210)),
        pw.SizedBox(height: 18),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.6),
          columnWidths: {0: const pw.FlexColumnWidth(1), 1: const pw.FlexColumnWidth(2)},
          children: fields.entries.map((entry) => pw.TableRow(children: [
            pw.Padding(padding: const pw.EdgeInsets.all(8),
              child: pw.Text(entry.key, style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
            pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(entry.value.isEmpty ? '—' : entry.value)),
          ])).toList(),
        ),
        pw.SizedBox(height: 12),
        pw.Text('QR: $data', style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
        pw.SizedBox(height: 6),
        pw.Text('Карточка сформирована приложением IT-Мастер.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
      ],
    ));
    return document.save();
  }

  static Future<bool?> _choose(BuildContext context, String action) {
    return showModalBottomSheet<bool>(
      context: context,
      builder: (sheet) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(title: Text('$action что именно?'), subtitle: const Text('Можно сохранить или отправить полную карточку в PDF.')),
        ListTile(leading: const Icon(Icons.qr_code), title: const Text('Только QR-код (PNG)'),
          onTap: () => Navigator.pop(sheet, false)),
        ListTile(leading: const Icon(Icons.picture_as_pdf), title: const Text('Полная карточка с QR (PDF)'),
          onTap: () => Navigator.pop(sheet, true)),
        const SizedBox(height: 8),
      ])),
    );
  }

  static Future<void> download(
    BuildContext context, {
    required String data,
    required String fileName,
    required String title,
    required Map<String, String> fields,
  }) async {
    final card = await _choose(context, 'Скачать');
    if (card == null || !context.mounted) return;
    try {
      final bytes = card
          ? await _renderCard(data: data, title: title, fields: fields)
          : await _render(data);
      final extension = card ? 'pdf' : 'png';
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: card ? 'Сохранить карточку объекта' : 'Сохранить QR-код',
        fileName: '${_safeFileName(fileName)}.$extension',
        type: FileType.custom,
        allowedExtensions: [extension],
        bytes: bytes,
      );
      if (!context.mounted || savedPath == null) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(card ? 'Полная карточка сохранена в PDF' : 'QR-код сохранён в PNG'),
      ));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Не удалось сохранить файл: $error')));
    }
  }

  static Future<void> share(
    BuildContext context, {
    required String data,
    required String fileName,
    required String title,
    required Map<String, String> fields,
    String? text,
  }) async {
    final card = await _choose(context, 'Отправить');
    if (card == null || !context.mounted) return;
    try {
      final bytes = card
          ? await _renderCard(data: data, title: title, fields: fields)
          : await _render(data);
      final extension = card ? 'pdf' : 'png';
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/${_safeFileName(fileName)}.$extension');
      await file.writeAsBytes(bytes, flush: true);
      if (!context.mounted) return;
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: card ? 'application/pdf' : 'image/png')],
        text: text ?? title,
      ));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Не удалось отправить файл: $error')));
    }
  }
}
