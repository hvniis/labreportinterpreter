import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/api_models.dart';
import '../core/strings.dart';
import '../services/services.dart';
import '../widgets/common.dart';

class ReviewOutcome {
  final List<Map<String, dynamic>> rows;
  final PatientInfo patient;
  ReviewOutcome(this.rows, this.patient);
}

/// "Check your results" - shown only when something looks uncertain (unclear values, missing sex, unreadable lines).
/// OCR is never perfect on photos, so the user gets the last word before anything is interpreted.
class ReviewScreen extends StatefulWidget {
  final Map<String, dynamic> extraction;
  const ReviewScreen({super.key, required this.extraction});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final List<ExtractedRow> _rows;
  late final PatientInfo _patient;
  late final List<String> _unmatched;
  final Map<int, TextEditingController> _ctrl = {};
  final Set<int> _removed = {};
  Set<int> _invalid = {};
  final TextEditingController _age = TextEditingController();
  Map<String, MarkerInfo> _markers = {};
  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    _rows = (widget.extraction['results'] as List? ?? const [])
        .map((e) => ExtractedRow(Map<String, dynamic>.from(e as Map)))
        .toList();
    _patient = PatientInfo.fromJson(widget.extraction['patient']);
    _unmatched = (widget.extraction['unmatched_lines'] as List? ?? const []).map((e) => e.toString()).toList();
    for (var i = 0; i < _rows.length; i++) {
      _ctrl[i] = TextEditingController(text: _rows[i].valueText);
    }
    _age.text = _patient.age?.toString() ?? '';
    _loadMarkers();
  }

  Future<void> _loadMarkers() async {
    try {
      final list = await Services.api.markers('en');
      if (!mounted) return;
      setState(() => _markers = {for (final m in list) m.id: m});
    } catch (_) {
      // names fall back to what is printed on the report; kinds fall back to a guess
    }
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    _age.dispose();
    super.dispose();
  }

  bool _isNumeric(int i) {
    final row = _rows[i];
    final m = _markers[row.markerId];
    if (m != null) return m.numeric;
    return row.json['value'] != null || ExtractedRow.isValid(row.valueText, true);
  }

  String _name(ExtractedRow r) => _markers[r.markerId]?.name ?? (r.rawName.isEmpty ? r.markerId : r.rawName);

  void _continue() {
    final bad = <int>{};
    for (var i = 0; i < _rows.length; i++) {
      if (_removed.contains(i)) continue;
      final row = _rows[i];
      final text = _ctrl[i]!.text;
      final changed = text.trim() != row.valueText.trim();
      if ((changed || row.needsVerify) && !ExtractedRow.isValid(text, _isNumeric(i))) bad.add(i);
    }
    if (bad.isNotEmpty) {
      setState(() {
        _invalid = bad;
        if (bad.any((i) => !_rows[i].needsVerify)) _showAll = true;
      });
      showMessage(context, S.t('err_fix_rows', Services.lang));
      return;
    }
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < _rows.length; i++) {
      if (_removed.contains(i)) continue;
      final row = _rows[i];
      final text = _ctrl[i]!.text;
      if (text.trim() != row.valueText.trim() || row.needsVerify) row.setValue(text, _isNumeric(i));
      if (row.needsVerify) row.markConfirmed(); // the user has now looked at it
      out.add(row.json);
    }
    _patient.age = int.tryParse(_age.text.trim());
    Navigator.of(context).pop(ReviewOutcome(out, _patient));
  }

  InputDecoration _field(String label, {String? suffix, String? error}) => InputDecoration(
        labelText: label,
        suffixText: suffix,
        errorText: error,
        filled: true,
        fillColor: AppColors.background,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.6)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.redBorder, width: 1.4)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.redBorder, width: 1.6)),
      );

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        shape: const StadiumBorder(side: BorderSide.none),
        backgroundColor: AppColors.background,
        selectedColor: AppColors.primarySoft,
        labelStyle: TextStyle(fontSize: 14.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? AppColors.primaryDark : AppColors.ink),
      );

  Widget _editor(int i) {
    final row = _rows[i];
    final bad = _invalid.contains(i);
    final numeric = _isNumeric(i);
    final hasQualifier = row.valueText.startsWith('<') || row.valueText.startsWith('>');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: OutlineCard(
        border: bad ? AppColors.redBorder : (row.needsVerify ? AppColors.amberBorder : AppColors.outline),
        borderWidth: row.needsVerify || bad ? 1.4 : 1.0,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(_name(row), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink))),
            IconButton(
              tooltip: 'Remove this row',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.muted),
              onPressed: () => setState(() => _removed.add(i)),
            ),
          ]),
          if (row.needsVerify && row.verifyReason.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(row.verifyReason[0].toUpperCase() + row.verifyReason.substring(1),
                  style: const TextStyle(fontSize: 13.5, color: AppColors.amberText, height: 1.3)),
            ),
          TextField(
            controller: _ctrl[i],
            keyboardType: numeric && !hasQualifier ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            decoration: _field('Value on your report',
                suffix: row.unit, error: bad ? (numeric ? 'Enter a number, for example 5.2' : 'This cannot be empty') : null),
            onChanged: (_) {
              if (bad) setState(() => _invalid = {..._invalid}..remove(i));
            },
          ),
          if (row.refText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Range on your report: ${row.refText}', style: const TextStyle(fontSize: 13, color: AppColors.muted)),
            ),
        ]),
      ),
    );
  }

  Widget _patientCard() {
    return OutlineCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('About you', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
        const SizedBox(height: 4),
        const Text('Some normal ranges depend on age and sex.', style: TextStyle(fontSize: 13.5, color: AppColors.muted)),
        const SizedBox(height: 12),
        SizedBox(
          width: 140,
          child: TextField(
            controller: _age,
            keyboardType: TextInputType.number,
            decoration: _field('Age'),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          const Text('Sex:', style: TextStyle(fontSize: 15)),
          _chip('Male', _patient.sex == 'male', () => setState(() => _patient.sex = 'male')),
          _chip('Female', _patient.sex == 'female', () => setState(() => _patient.sex = 'female')),
        ]),
        const SizedBox(height: 8),
        const Text('Was your blood taken while fasting (no food for 8 hours)?', style: TextStyle(fontSize: 15)),
        const SizedBox(height: 4),
        Wrap(spacing: 8, children: [
          _chip('Yes', _patient.fasting == true, () => setState(() => _patient.fasting = true)),
          _chip('No', _patient.fasting == false, () => setState(() => _patient.fasting = false)),
          _chip('Not sure', _patient.fasting == null, () => setState(() => _patient.fasting = null)),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final flagged = [for (var i = 0; i < _rows.length; i++) if (_rows[i].needsVerify && !_removed.contains(i)) i];
    final others = [for (var i = 0; i < _rows.length; i++) if (!_rows[i].needsVerify && !_removed.contains(i)) i];

    return Scaffold(
      body: Column(children: [
        AppHeader(title: 'Check your results', subtitle: 'Before we explain them', onBack: () => Navigator.of(context).pop()),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
            const Text(
              'Photos are not always easy to read. Please compare these values with your paper report and fix anything that looks wrong.',
              style: TextStyle(fontSize: 15, color: AppColors.ink, height: 1.4),
            ),
            const SizedBox(height: 14),
            _patientCard(),
            const SizedBox(height: 18),
            if (flagged.isNotEmpty) ...[
              Text('Please check (${flagged.length})', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.amberText)),
              const SizedBox(height: 8),
              for (final i in flagged) _editor(i),
            ],
            if (_unmatched.isNotEmpty) ...[
              const SizedBox(height: 6),
              OutlineCard(
                fill: AppColors.neutralFill,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Lines we could not recognise', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(height: 6),
                  for (final u in _unmatched) Padding(padding: const EdgeInsets.only(bottom: 2), child: Text('• $u', style: const TextStyle(fontSize: 14, color: AppColors.muted))),
                  const SizedBox(height: 4),
                  const Text('These will not be interpreted.', style: TextStyle(fontSize: 13, color: AppColors.muted)),
                ]),
              ),
              const SizedBox(height: 12),
            ],
            if (others.isNotEmpty) ...[
              InkWell(
                onTap: () => setState(() => _showAll = !_showAll),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    Expanded(child: Text('${_showAll ? 'Hide' : 'Show'} the other ${others.length} results', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: AppColors.primary))),
                    Icon(_showAll ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded, color: AppColors.primary),
                  ]),
                ),
              ),
              if (_showAll) for (final i in others) _editor(i),
            ],
          ]),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryDark, foregroundColor: Colors.white, elevation: 0, shape: const StadiumBorder()),
                onPressed: _continue,
                child: const Text('Looks good, continue', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
