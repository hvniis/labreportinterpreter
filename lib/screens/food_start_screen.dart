import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/report_record.dart';
import '../services/history_db.dart';
import '../services/report_picker.dart';
import '../widgets/common.dart';
import 'diet_screen.dart';
import 'processing_screen.dart';

/// "Food for me": pick a report you already uploaded (or upload a new one), then see foods that may help.
class FoodStartScreen extends StatefulWidget {
  const FoodStartScreen({super.key});

  @override
  State<FoodStartScreen> createState() => _FoodStartScreenState();
}

class _FoodStartScreenState extends State<FoodStartScreen> {
  bool _busy = false;
  List<ReportRecord> _reports = [];

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    try {
      final list = await HistoryDb.all();
      if (mounted) setState(() => _reports = list);
    } catch (_) {
      // No saved reports (or the history could not be read): the screen simply offers "Upload a new report".
    }
  }

  void _start(Uint8List bytes, String filename) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProcessingScreen(bytes: bytes, filename: filename, foodMode: true)));
  }

  void _setBusy(bool v) {
    if (mounted) setState(() => _busy = v);
  }

  void _openReport(ReportRecord r) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => DietScreen(record: r)));
  }

  void _uploadNew() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.folder_open_rounded, size: 28),
            title: const Text('Upload PDF', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(ctx);
              ReportPicker.pickPdf(context, _start);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined, size: 28),
            title: const Text('Upload Photo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            onTap: () {
              Navigator.pop(ctx);
              ReportPicker.photoSheet(context, _start, _setBusy);
            },
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Widget _step(String n, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.skySoft, shape: BoxShape.circle),
            child: Text(n, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.skyDeep)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Padding(padding: const EdgeInsets.only(top: 3), child: Text(text, style: const TextStyle(fontSize: 14.5, height: 1.35, color: AppColors.ink)))),
        ]),
      );

  String _summary(ReportRecord r) {
    if (r.attention > 0) return '${r.attention} need attention';
    if (r.watch > 0) return '${r.watch} to watch';
    return 'All normal';
  }

  Widget _reportRow(ReportRecord r) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _openReport(r),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.outline)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.displayDate(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(_summary(r), style: const TextStyle(fontSize: 13.5, color: AppColors.muted)),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        Column(children: [
          AppHeader(title: 'Food for me', onBack: () => Navigator.of(context).pop()),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 22, 20, 24), children: [
              const Text('Foods that may help you', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 8),
              const Text(
                'We use your lab results to suggest healthy swaps and Malaysian foods, with the source for each tip.',
                style: TextStyle(fontSize: 14.5, height: 1.4, color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              _step('1', 'Pick a report you have uploaded before, or upload a new one.'),
              _step('2', 'See swaps, foods to eat more, and foods to go easy on.'),
              _step('3', 'Each tip shows its source and page.'),
              const SizedBox(height: 10),
              if (_reports.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: Text('Choose a report', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                ),
                for (final r in _reports) _reportRow(r),
              ],
              const SizedBox(height: 2),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  side: const BorderSide(color: AppColors.primary, width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: _uploadNew,
                child: const Text('Upload a new report'),
              ),
              const SizedBox(height: 16),
              const Text(
                'This is general food information, not a diet plan or medical advice. A new report is read the same way as on the Home page, and is not kept on the server.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4),
              ),
            ]),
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
