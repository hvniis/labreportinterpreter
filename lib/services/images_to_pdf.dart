import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Several photos of a multi-page report -> one PDF (one photo per page) so the backend gets a single file.
Future<Uint8List> imagesToPdf(List<Uint8List> images) async {
  final doc = pw.Document();
  for (final bytes in images) {
    final img = pw.MemoryImage(bytes);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (ctx) => pw.Center(child: pw.Image(img, fit: pw.BoxFit.contain)),
      ),
    );
  }
  return doc.save();
}
