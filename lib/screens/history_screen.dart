import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../models/report_record.dart';
import '../services/history_db.dart';
import '../services/services.dart';
import '../widgets/common.dart';
import 'results_screen.dart';

/// Figure 3.11: newest first; each card shows the report date, a colour-coded badge and marker tags.
/// Everything is read from the phone's own SQLite database - no login and no internet needed.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  /// Bump to make the list reload (the shell does this when the History tab is opened).
  static final ValueNotifier<int> reload = ValueNotifier<int>(0);

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<ReportRecord> _items = [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    HistoryScreen.reload.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    HistoryScreen.reload.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await HistoryDb.all();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _open(ReportRecord r) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultsScreen(record: r)));
    _load();
  }

  Future<void> _delete(ReportRecord r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this report?'),
        content: const Text('It will be removed from this phone. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true && r.id != null) {
      await HistoryDb.delete(r.id!);
      _load();
    }
  }

  Widget _pill(String text, String level) {
    final st = styleFor(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(color: st.fill, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: st.text)),
    );
  }

  List<Widget> _badges(ReportRecord r) {
    final out = <Widget>[];
    if (r.attention > 0) out.add(_pill('${r.attention} need attention', 'attention'));
    if (r.watch > 0) out.add(_pill('${r.watch} to watch', 'watch'));
    if (out.isEmpty) out.add(_pill('All normal', 'normal'));
    return out;
  }

  Widget _card(ReportRecord r) {
    final radius = BorderRadius.circular(20);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: radius, border: Border.all(color: AppColors.outline)),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => _open(r),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 6, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(r.displayDate(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink))),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.muted),
                  onPressed: () => _delete(r),
                ),
              ]),
              if (r.labName.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, right: 8),
                  child: Text(r.labName, style: const TextStyle(fontSize: 14.5, color: AppColors.muted)),
                ),
              Padding(padding: const EdgeInsets.only(right: 8), child: Wrap(spacing: 8, runSpacing: 6, children: _badges(r))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _empty() => Padding(
        padding: const EdgeInsets.all(36),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: const [
          Icon(Icons.history_rounded, size: 64, color: AppColors.neutralBorder),
          SizedBox(height: 16),
          Text('No reports yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
          SizedBox(height: 8),
          Text(
            'Upload a lab report on the Home tab. Each report you interpret is saved here, on this phone only.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, color: AppColors.muted, height: 1.4),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        const AppHeader(title: 'History', subtitle: 'Your past reports'),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _failed
                  ? Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.error_outline_rounded, size: 56, color: AppColors.muted),
                        const SizedBox(height: 16),
                        Text(S.t('err_history', Services.lang), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.4, color: AppColors.ink)),
                        const SizedBox(height: 20),
                        ElevatedButton(onPressed: () { setState(() => _loading = true); _load(); }, child: Text(S.t('retry', Services.lang))),
                      ]),
                    )
              : _items.isEmpty
                  ? _empty()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        for (final r in _items) _card(r),
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Center(child: Text('Tap any report to view full details', style: TextStyle(fontSize: 13.5, color: AppColors.muted))),
                        ),
                      ],
                    ),
        ),
      ]),
    );
  }
}
