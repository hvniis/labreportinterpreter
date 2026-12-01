import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../services/report_picker.dart';
import '../widgets/common.dart';
import 'food_start_screen.dart';
import 'processing_screen.dart';
import 'settings_dialog.dart';

/// Home: the two upload buttons are the main feature. "Food for me" is a quiet secondary row underneath.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _busy = false;

  void _start(Uint8List bytes, String filename) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProcessingScreen(bytes: bytes, filename: filename)));
  }

  void _setBusy(bool v) {
    if (mounted) setState(() => _busy = v);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        Column(children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 18, 20, 0),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                  Text('Welcome', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.primary, height: 1.1)),
                  SizedBox(height: 2),
                  Text('Lab Report Helper', style: TextStyle(fontSize: 14, color: AppColors.muted)),
                ]),
              ),
              Material(
                color: AppColors.primarySoft,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Settings',
                  icon: const Icon(Icons.settings_rounded, color: AppColors.primary, size: 22),
                  onPressed: () => showSettingsDialog(context),
                ),
              ),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              child: Column(children: [
                const Text(
                  'Upload your medical lab report',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.3),
                ),
                const SizedBox(height: 6),
                const Text(
                  'We will explain your results in simple words.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14.5, color: AppColors.muted, height: 1.4),
                ),
                const SizedBox(height: 24),
                UploadCard(
                  icon: Icons.upload_file_rounded,
                  title: 'Upload PDF',
                  subtitle: 'From your phone or email',
                  onTap: () => ReportPicker.pickPdf(context, _start),
                ),
                const SizedBox(height: 14),
                UploadCard(
                  icon: Icons.photo_camera_rounded,
                  title: 'Upload Photo',
                  subtitle: 'Take a picture or choose one',
                  color: AppColors.sky,
                  tileColor: AppColors.skyDeep,
                  onTap: () => ReportPicker.photoSheet(context, _start, _setBusy),
                ),
                const SizedBox(height: 14),
                QuietRow(
                  icon: Icons.eco_outlined,
                  title: 'Food for me',
                  subtitle: 'Healthy food advice and swaps, based on your report',
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FoodStartScreen())),
                ),
                const SizedBox(height: 40),
                const Text(
                  'Your reports are saved only on this phone.\nThis app explains your results in simple words. It is not a diagnosis.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4),
                ),
              ]),
            ),
          ),
        ]),
        if (_busy)
          Positioned.fill(
            child: Container(color: const Color(0x66000000), child: const Center(child: CircularProgressIndicator())),
          ),
      ]),
    );
  }
}
