import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../models/api_models.dart';
import '../models/report_record.dart';
import '../services/api_service.dart';
import '../services/history_db.dart';
import '../services/pdf_export.dart';
import '../services/services.dart';
import '../widgets/common.dart';
import '../widgets/result_card.dart';
import 'app_shell.dart';
import 'diet_screen.dart';

/// Figure 3.10 "Insights": report date, overall alert box, colour-coded marker cards, health advice,
/// and the Translate / Save as PDF buttons.
class ResultsScreen extends StatefulWidget {
  final ReportRecord record;
  const ResultsScreen({super.key, required this.record});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late ReportRecord _rec;
  late String _lang;
  late Interpretation _it;
  bool _busy = false;
  bool _showAllNormal = false;
  bool _showOther = false;

  @override
  void initState() {
    super.initState();
    _rec = widget.record;
    final first = _rec.interpretationFor(_rec.lang) ?? _rec.interpretationFor(_rec.lang == 'en' ? 'ms' : 'en');
    _it = first!;
    _lang = _it.lang;
  }

  Future<void> _switchLanguage() async {
    final other = _lang == 'en' ? 'ms' : 'en';
    final cached = _rec.interpretationFor(other);
    if (cached != null) {
      setState(() {
        _lang = other;
        _it = cached;
      });
      _rec.lang = other;
      await HistoryDb.update(_rec);
      return;
    }
    setState(() => _busy = true);
    try {
      final data = await Services.api.interpretNow(_rec.rows, _rec.patient.toJson(), other, _rec.unmatched);
      final it = Interpretation.fromJson(data);
      _rec.setJson(other, jsonEncode(data));
      _rec.lang = other;
      await HistoryDb.update(_rec);
      if (!mounted) return;
      setState(() {
        _lang = other;
        _it = it;
      });
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.text(_lang));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setFasting(bool fasting) async {
    setState(() => _busy = true);
    try {
      final p = _rec.patient;
      p.fasting = fasting;
      _rec.patient = p;
      final data = await Services.api.interpretNow(_rec.rows, p.toJson(), _lang, _rec.unmatched);
      final it = Interpretation.fromJson(data);
      _rec.setJson(_lang, jsonEncode(data));
      _rec.setJson(_lang == 'en' ? 'ms' : 'en', null); // the other language must be recomputed with the new answer
      _rec.refreshSummary(it);
      await HistoryDb.update(_rec);
      if (!mounted) return;
      setState(() => _it = it);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.text(_lang));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _savePdf() async {
    try {
      await PdfExport.share(_it, _rec.displayDate(lang: _lang));
    } catch (_) {
      if (mounted) showMessage(context, S.t('err_pdf', _lang));
    }
  }

  // ------------------------------------------------------------------ pieces
  Widget _urgentBanner() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.redFill, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.redBorder, width: 2)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.redText, size: 28),
          const SizedBox(width: 10),
          Expanded(child: Text(_it.urgentMessage, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.redText, height: 1.35))),
        ]),
      );

  Widget _alertBox() {
    final a = _it.attention.length;
    final w = _it.watch.length;
    final lang = _lang;
    String level;
    Widget lines;
    if (a > 0) {
      level = 'attention';
      lines = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(S.t('attention_required', lang), style: const TextStyle(fontSize: 15, color: AppColors.ink)),
        const SizedBox(height: 2),
        Text.rich(TextSpan(children: [
          TextSpan(text: '$a ', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          TextSpan(text: S.t('abnormal_markers', lang), style: const TextStyle(fontSize: 15)),
          if (w > 0) TextSpan(text: '  ·  $w ${S.t('to_watch', lang)}', style: const TextStyle(fontSize: 14, color: AppColors.amberText)),
        ]), style: const TextStyle(color: AppColors.ink)),
      ]);
    } else if (w > 0) {
      level = 'watch';
      lines = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(S.t('mostly_good', lang), style: const TextStyle(fontSize: 15, color: AppColors.ink)),
        const SizedBox(height: 2),
        Text('$w ${S.t('to_watch', lang)}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.amberText)),
      ]);
    } else {
      level = 'normal';
      lines = Text(S.t('all_good', lang), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.greenText));
    }
    final st = styleFor(level);
    return OutlineCard(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(S.t('alert_title', lang), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted, letterSpacing: 0.4)),
        const SizedBox(height: 12),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: st.fill, shape: BoxShape.circle),
            child: Icon(st.icon, color: st.text, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(child: lines),
        ]),
        if (_it.summary.isNotEmpty) ...[
          const Divider(height: 26, color: AppColors.outline),
          Text(_it.summary, style: const TextStyle(fontSize: 14.5, color: AppColors.muted, height: 1.4)),
        ],
      ]),
    );
  }

  /// Quiet link to the food page: sky blue so it is not mistaken for an abnormal result.
  Widget _foodBanner() => QuietRow(
        icon: Icons.eco_outlined,
        title: S.t('food_banner_title', _lang),
        subtitle: S.t('food_banner_sub', _lang),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DietScreen(record: _rec))),
      );

  Widget _section(String title, int count, String level) {
    final st = styleFor(level);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
      child: Row(children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: st.fill, shape: BoxShape.circle),
          child: Icon(st.icon, color: st.text, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text('$title ($count)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: st.text))),
      ]),
    );
  }

  Widget _cards(List<ResultItem> items) => Column(
        children: [for (final r in items) ResultCard(key: ValueKey('${r.markerId}-$_lang'), item: r, lang: _lang, onFasting: _setFasting)],
      );

  Widget _insight(InsightItem i) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: OutlineCard(
          fill: AppColors.primarySoft,
          border: AppColors.primarySoft,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(i.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text(i.text, style: const TextStyle(fontSize: 15, height: 1.4, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text(i.source, style: const TextStyle(fontSize: 12, color: AppColors.muted, fontStyle: FontStyle.italic)),
              ]),
            ),
          ]),
        ),
      );

  Widget _chevron(bool open, VoidCallback onTap, {Color color = AppColors.greenBorder}) => Center(
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: color, width: 1.6)),
            child: Icon(open ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: AppColors.ink),
          ),
        ),
      );

  Widget _actionButton(IconData icon, String label, VoidCallback onTap) => Expanded(
        child: Material(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(28),
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: _busy ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, color: Colors.white, size: 22),
                const SizedBox(width: 8),
                Flexible(child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700))),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final lang = _lang;
    final normal = _it.normal;
    final normalShown = _showAllNormal ? normal : normal.take(3).toList();
    final hasIssues = _it.attention.isNotEmpty || _it.watch.isNotEmpty;

    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text('${S.t('report_date', lang)}: ${_rec.displayDate(lang: lang)}',
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
      ),
      if (_it.urgentMessage.isNotEmpty) _urgentBanner(),
      _alertBox(),
      if (hasIssues) ...[const SizedBox(height: 12), _foodBanner()],
      if (_it.insights.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
          child: Text(S.t('sec_patterns', lang), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.primary)),
        ),
        for (final i in _it.insights) _insight(i),
      ],
      if (_it.attention.isNotEmpty) ...[_section(S.t('sec_attention', lang), _it.attention.length, 'attention'), _cards(_it.attention)],
      if (_it.watch.isNotEmpty) ...[_section(S.t('sec_watch', lang), _it.watch.length, 'watch'), _cards(_it.watch)],
      if (normal.isNotEmpty) ...[
        _section(S.t('sec_normal', lang), normal.length, 'normal'),
        _cards(normalShown),
        if (normal.length > 3) _chevron(_showAllNormal, () => setState(() => _showAllNormal = !_showAllNormal)),
      ],
      if (hasIssues && _it.tips.isNotEmpty) ...[
        const SizedBox(height: 22),
        OutlineCard(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(S.t('advice', lang), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted, letterSpacing: 0.4)),
            const SizedBox(height: 12),
            for (final t in _it.tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('•  ', style: TextStyle(fontSize: 15, color: AppColors.ink)),
                  Expanded(child: Text(t, style: const TextStyle(fontSize: 15, height: 1.4, color: AppColors.ink))),
                ]),
              ),
          ]),
        ),
      ],
      const SizedBox(height: 18),
      Row(children: [
        _actionButton(Icons.translate_rounded, lang == 'en' ? S.t('to_malay', lang) : S.t('to_english', lang), _switchLanguage),
        const SizedBox(width: 12),
        _actionButton(Icons.file_download_outlined, S.t('save_pdf', lang), _savePdf),
      ]),
      if (_it.notAssessed.isNotEmpty || _it.unreadable.isNotEmpty) ...[
        const SizedBox(height: 18),
        InkWell(
          onTap: () => setState(() => _showOther = !_showOther),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Expanded(
                child: Text('${S.t('sec_other', lang)} (${_it.notAssessed.length + _it.unreadable.length})',
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: AppColors.muted)),
              ),
              Icon(_showOther ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: AppColors.muted),
            ]),
          ),
        ),
        if (_showOther) ...[
          _cards(_it.notAssessed),
          if (_it.unreadable.isNotEmpty)
            OutlineCard(
              fill: AppColors.neutralFill,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(S.t('sec_unread', lang), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 6),
                for (final u in _it.unreadable) Text('• $u', style: const TextStyle(fontSize: 14, color: AppColors.muted)),
              ]),
            ),
        ],
      ],
      const SizedBox(height: 22),
      Text(_it.disclaimer, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4)),
    ];

    return Scaffold(
      body: Stack(children: [
        Column(children: [
          AppHeader(title: S.t('insights', lang), onBack: () => Navigator.of(context).pop()),
          Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 28), children: children)),
          AppBottomBar(
            index: -1,
            onTap: (i) {
              AppShell.tab.value = i;
              Navigator.of(context).popUntil((r) => r.isFirst);
            },
          ),
        ]),
        if (_busy)
          Positioned.fill(
            child: Container(
              color: const Color(0x66000000),
              child: Center(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 14),
                      Text(S.t('translating', lang)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
