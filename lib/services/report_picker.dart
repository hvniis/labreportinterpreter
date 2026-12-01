import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/strings.dart';
import '../widgets/common.dart';
import 'services.dart';
import 'images_to_pdf.dart';

typedef ReportReady = void Function(Uint8List bytes, String filename);

/// Shared by Home and "Food for me": choose a PDF, take photos, or pick photos from the gallery.
/// Several photos are combined into one PDF before they are handed to [onReady].
class ReportPicker {
  static Future<void> pickPdf(BuildContext context, ReportReady onReady) async {
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf'], withData: true);
      if (res == null || res.files.isEmpty) return;
      final f = res.files.first;
      Uint8List? bytes = f.bytes;
      if (bytes == null && f.path != null) bytes = await File(f.path!).readAsBytes();
      if (!context.mounted) return;
      if (bytes == null) {
        showMessage(context, S.t('err_file', Services.lang));
        return;
      }
      onReady(bytes, f.name);
    } catch (_) {
      if (context.mounted) showMessage(context, S.t('err_picker', Services.lang));
    }
  }

  static Future<void> _submit(BuildContext context, List<Uint8List> pages, ReportReady onReady, void Function(bool) busy) async {
    if (pages.isEmpty || !context.mounted) return;
    if (pages.length == 1) {
      onReady(pages.first, 'report.jpg');
      return;
    }
    busy(true);
    try {
      final pdf = await imagesToPdf(pages);
      if (!context.mounted) return;
      onReady(pdf, 'report.pdf');
    } catch (_) {
      if (context.mounted) showMessage(context, S.t('err_combine', Services.lang));
    } finally {
      busy(false);
    }
  }

  static Future<void> takePhotos(BuildContext context, ReportReady onReady, void Function(bool) busy) async {
    try {
      final picker = ImagePicker();
      final pages = <Uint8List>[];
      while (pages.length < 12) {
        final XFile? x = await picker.pickImage(source: ImageSource.camera, imageQuality: 92, maxWidth: 3200);
        if (x == null) break;
        pages.add(await x.readAsBytes());
        if (!context.mounted) return;
        final more = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: Text('Page ${pages.length} added'),
            content: const Text('Does your report have another page?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No, that is all')),
              ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add another page')),
            ],
          ),
        );
        if (more != true) break;
      }
      if (!context.mounted) return;
      await _submit(context, pages, onReady, busy);
    } catch (_) {
      if (context.mounted) showMessage(context, S.t('err_camera', Services.lang));
    }
  }

  static Future<void> pickGallery(BuildContext context, ReportReady onReady, void Function(bool) busy) async {
    try {
      final files = await ImagePicker().pickMultiImage(imageQuality: 92, maxWidth: 3200);
      if (files.isEmpty) return;
      final pages = <Uint8List>[];
      for (final f in files) {
        pages.add(await f.readAsBytes());
      }
      if (!context.mounted) return;
      await _submit(context, pages, onReady, busy);
    } catch (_) {
      if (context.mounted) showMessage(context, S.t('err_photos', Services.lang));
    }
  }

  /// Bottom sheet: camera or gallery.
  static void photoSheet(BuildContext context, ReportReady onReady, void Function(bool) busy) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, size: 28),
            title: const Text('Take a photo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            subtitle: const Text('You can add more pages after each photo'),
            onTap: () {
              Navigator.pop(ctx);
              takePhotos(context, onReady, busy);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined, size: 28),
            title: const Text('Choose from gallery', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            subtitle: const Text('Select all pages of the report at once'),
            onTap: () {
              Navigator.pop(ctx);
              pickGallery(context, onReady, busy);
            },
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }
}
