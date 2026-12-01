import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme.dart';
import '../models/api_models.dart';
import '../models/diet_models.dart';
import '../models/report_record.dart';
import '../services/api_service.dart';
import '../services/services.dart';
import '../widgets/common.dart';
import 'app_shell.dart';

/// "Food for you": one card per concern (blood sugar, cholesterol, ...) with swaps, foods to eat more of and foods to go easy on.
/// Every item shows the guideline page it comes from; tapping it shows the exact sentence.
/// Only marker ids + direction of the not-normal results are sent to the server (no values, no name).
class DietScreen extends StatefulWidget {
  final ReportRecord record;
  const DietScreen({super.key, required this.record});

  @override
  State<DietScreen> createState() => _DietScreenState();
}

/// One flat, simple outline icon per food category, shared by every card.
IconData categoryIcon(String c) {
  switch (c) {
    case 'grains':
      return Icons.grain;
    case 'vegetables':
      return Icons.eco_outlined;
    case 'protein':
      return Icons.egg_alt_outlined;
    case 'fish':
      return Icons.set_meal_outlined;
    case 'drinks':
      return Icons.local_drink_outlined;
    case 'dairy':
      return Icons.local_cafe_outlined;
    case 'sweets':
      return Icons.cookie_outlined;
    case 'fats':
      return Icons.soup_kitchen_outlined;
    case 'iron':
      return Icons.water_drop_outlined;
    default:
      return Icons.restaurant_outlined;
  }
}

class _DietScreenState extends State<DietScreen> {
  late String _lang;
  late List<ResultItem> _flagged;
  DietPlan? _plan;
  String? _error;

  @override
  void initState() {
    super.initState();
    final rec = widget.record;
    final it = rec.interpretationFor(rec.lang) ?? rec.interpretationFor(rec.lang == 'en' ? 'ms' : 'en');
    _lang = it?.lang ?? rec.lang;
    _flagged = [...?it?.attention, ...?it?.watch];
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _plan = null;
    });
    try {
      final data = await Services.api.diet(
        [for (final r in _flagged) {'marker_id': r.markerId, 'direction': _dir(r), 'level': r.level}],
        _lang,
      );
      if (mounted) setState(() => _plan = DietPlan.fromJson(data));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.text(_lang));
    } catch (_) {
      if (mounted) setState(() => _error = S.t('err_unexpected', _lang));
    }
  }

  String _dir(ResultItem r) => (r.direction == 'high' || r.direction == 'low') ? r.direction : 'abnormal';

  // ------------------------------------------------------------------ pieces
  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 20, 2, 8),
        child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
      );

  Widget _label(String text, {Color color = AppColors.muted}) =>
      Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.2));

  Widget _iconTile(String category, {Color bg = AppColors.skySoft, Color fg = AppColors.skyDeep, double size = 34}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Icon(categoryIcon(category), size: size * 0.58, color: fg),
      );

  /// Short citation under an item. Tapping it opens the sheet with the exact sentence from the page.
  Widget _cite(String cite, String sourceKey) {
    final src = sourceKey.isEmpty ? null : _plan?.sourceFor(sourceKey);
    final text = Text(
      '${S.t('food_source', _lang)}: $cite',
      style: TextStyle(
        fontSize: 11.5,
        color: src == null ? AppColors.muted : AppColors.skyDeep,
        fontStyle: FontStyle.italic,
        decoration: src == null ? null : TextDecoration.underline,
      ),
    );
    if (src == null) return text;
    return InkWell(onTap: () => _showSource(src), child: Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: text));
  }

  void _showSource(DietSource s) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(S.t('food_page_says', _lang), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted)),
            const SizedBox(height: 6),
            Text(s.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.3)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.skySoft, borderRadius: BorderRadius.circular(16)),
              child: Text('“${s.quote}”', style: const TextStyle(fontSize: 14.5, height: 1.45, color: AppColors.ink)),
            ),
            if (s.more.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(s.more, style: const TextStyle(fontSize: 13.5, height: 1.4, color: AppColors.muted)),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _swapRow(DietSwap s) {
    Widget side(String label, String text, Color fill, Color border, Color labelColor) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: labelColor)),
              const SizedBox(height: 2),
              Text(text, style: const TextStyle(fontSize: 13.5, height: 1.3, fontWeight: FontWeight.w600, color: AppColors.ink)),
            ]),
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            _iconTile(s.category, bg: AppColors.neutralFill, fg: AppColors.muted, size: 30),
            const SizedBox(width: 8),
            side(S.t('food_instead', _lang), s.before, AppColors.redFill, AppColors.redBorder, AppColors.redText),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Center(child: Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.greenText)),
            ),
            side(S.t('food_try', _lang), s.after, AppColors.greenFill, AppColors.greenBorder, AppColors.greenText),
          ]),
        ),
        Padding(padding: const EdgeInsets.only(left: 38, top: 2), child: _cite(s.cite, s.source)),
      ]),
    );
  }

  Widget _group(DietGroup g) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _iconTile(g.category, size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(g.label, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final f in g.foods)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: AppColors.skySoft, borderRadius: BorderRadius.circular(14)),
                    child: Text(f, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.skyDeep)),
                  ),
              ]),
              if (g.note.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(g.note, style: const TextStyle(fontSize: 12.5, color: AppColors.amberText, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 2),
              _cite(g.cite, g.source),
            ]),
          ),
        ]),
      );

  Widget _goEasy(DietGoEasy g) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: AppColors.redFill, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.redText),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final f in g.foods)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: AppColors.redFill, borderRadius: BorderRadius.circular(14)),
                    child: Text(f, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.redText)),
                  ),
              ]),
              const SizedBox(height: 2),
              _cite(g.cite, g.source),
            ]),
          ),
        ]),
      );

  Widget _card(DietCard c) {
    final lang = _lang;
    if (c.doctorOnly) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: OutlineCard(
          fill: AppColors.amberFill,
          border: AppColors.amberBorder,
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.medical_services_outlined, color: AppColors.amberText, size: 22),
              const SizedBox(width: 10),
              Expanded(child: Text(c.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink))),
            ]),
            const SizedBox(height: 6),
            Text(c.because.join(', '), style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
            const SizedBox(height: 8),
            Text(c.why, style: const TextStyle(fontSize: 14.5, height: 1.4, color: AppColors.ink)),
            const SizedBox(height: 10),
            Text(S.t('food_doctor', lang), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.amberText)),
          ]),
        ),
      );
    }
    final level = c.level == 'attention' ? 'attention' : 'watch';
    final dirText = c.direction == 'high' ? S.t('food_high', lang) : (c.direction == 'low' ? S.t('food_low', lang) : '');
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: OutlineCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(c.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink))),
            if (dirText.isNotEmpty) Pill(text: dirText, level: level, icon: styleFor(level).icon, bold: true),
          ]),
          if (c.because.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('${S.t('food_for', lang)}: ${c.because.join(', ')}', style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
          ],
          const SizedBox(height: 8),
          Text(c.why, style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.muted)),
          if (c.swaps.isNotEmpty) ...[
            const SizedBox(height: 14),
            _label(S.t('food_swap', lang).toUpperCase()),
            const SizedBox(height: 8),
            for (final s in c.swaps) _swapRow(s),
          ],
          if (c.eatMore.isNotEmpty) ...[
            const SizedBox(height: 10),
            _label(S.t('food_more', lang).toUpperCase()),
            const SizedBox(height: 8),
            for (final g in c.eatMore) _group(g),
          ],
          if (c.goEasy != null) ...[
            const SizedBox(height: 6),
            _label(S.t('food_go_easy', lang).toUpperCase(), color: AppColors.redText),
            const SizedBox(height: 8),
            _goEasy(c.goEasy!),
          ],
          if (c.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(c.note, style: const TextStyle(fontSize: 13.5, height: 1.4, color: AppColors.amberText, fontWeight: FontWeight.w600)),
          ],
        ]),
      ),
    );
  }

  Widget _chip(DietFinding f) {
    final level = f.level == 'attention' ? 'attention' : 'watch';
    final arrow = f.direction == 'high' ? ' ↑' : (f.direction == 'low' ? ' ↓' : '');
    return Pill(text: '${f.name}$arrow', level: level, icon: styleFor(level).icon, bold: false);
  }

  Widget _general(DietPlan p) {
    final lang = _lang;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _heading(S.t('food_plate', lang)),
      if (p.generalText.isNotEmpty)
        Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(p.generalText, style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.muted))),
      OutlineCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final t in p.tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.only(top: 7), child: Icon(Icons.circle, size: 6, color: AppColors.skyDeep)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.text, style: const TextStyle(fontSize: 15, height: 1.35, color: AppColors.ink)),
                    _cite(t.cite, t.source),
                  ]),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }

  Widget _body(DietPlan p) {
    final lang = _lang;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
      if (p.findings.isEmpty) ...[
        _heading(S.t('food_none', lang)),
        Text(S.t('food_none_text', lang), style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.4)),
      ] else ...[
        _heading(S.t('food_findings', lang)),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final f in p.findings.take(12)) _chip(f)]),
        if (p.findings.length > 12)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text('+ ${p.findings.length - 12}', style: const TextStyle(color: AppColors.muted))),
      ],
      if (p.caution.isNotEmpty) ...[
        const SizedBox(height: 16),
        OutlineCard(
          fill: AppColors.amberFill,
          border: AppColors.amberBorder,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline_rounded, color: AppColors.amberText, size: 22),
            const SizedBox(width: 10),
            Expanded(child: Text(p.caution, style: const TextStyle(fontSize: 14.5, height: 1.4, color: AppColors.amberText, fontWeight: FontWeight.w600))),
          ]),
        ),
      ],
      if (p.cards.isNotEmpty) const SizedBox(height: 18),
      for (final c in p.cards) _card(c),
      if (p.showGeneral) _general(p),
      const SizedBox(height: 18),
      Text(p.disclaimer, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final p = _plan;
    return Scaffold(
      body: Column(children: [
        AppHeader(title: S.t('food_title', _lang), onBack: () => Navigator.of(context).pop()),
        Expanded(
          child: _error != null
              ? Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.cloud_off_rounded, size: 56, color: AppColors.muted),
                    const SizedBox(height: 16),
                    Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.4, color: AppColors.ink)),
                    const SizedBox(height: 20),
                    ElevatedButton(onPressed: _load, child: Text(S.t('retry', _lang))),
                  ]),
                )
              : p == null
                  ? const Center(child: CircularProgressIndicator())
                  : _body(p),
        ),
        AppBottomBar(
          index: -1,
          onTap: (i) {
            AppShell.tab.value = i;
            Navigator.of(context).popUntil((r) => r.isFirst);
          },
        ),
      ]),
    );
  }
}
