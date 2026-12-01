import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/strings.dart';
import '../models/api_models.dart';

/// "Save as PDF": builds a clean A4 copy of the interpretation and opens the phone's share / save sheet.
class PdfExport {
  static const _red = PdfColor.fromInt(0xFFE5484D);
  static const _redFill = PdfColor.fromInt(0xFFFDE8E8);
  static const _amber = PdfColor.fromInt(0xFFF2A93B);
  static const _amberFill = PdfColor.fromInt(0xFFFFF3DC);
  static const _teal = PdfColor.fromInt(0xFF3A4BB8);
  static const _ink = PdfColor.fromInt(0xFF1E2757);
  static const _muted = PdfColor.fromInt(0xFF6B739C);

  /// The built-in PDF font only covers Latin-1, so replace a few symbols and drop the rest.
  static String _safe(String s) {
    const map = <String, String>{
      '≥': '>=', '≤': '<=', '→': '->', '–': '-', '—': '-', '“': '"', '”': '"', '‘': "'", '’': "'", '…': '...', 'μ': 'u', '≈': '~', '•': '-',
    };
    var out = s;
    map.forEach((k, v) {
      out = out.replaceAll(k, v);
    });
    final b = StringBuffer();
    for (final c in out.runes) {
      if (c < 256) b.writeCharCode(c);
    }
    return b.toString();
  }

  static pw.Widget _title(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
        child: pw.Text(_safe(t), style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: _teal)),
      );

  static pw.Widget _box(PdfColor border, PdfColor fill, List<pw.Widget> children) => pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 6),
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color: fill,
          border: pw.Border.all(color: border, width: 1),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        ),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: children),
      );

  static pw.Widget _resultCard(ResultItem r, PdfColor border, PdfColor fill, String lang) {
    final range = r.refText.isEmpty ? '' : '   (${S.t('range', lang)}: ${r.refText})';
    return _box(border, fill, [
      pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
        pw.Expanded(child: pw.Text(_safe(r.name), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _ink))),
        pw.Text(_safe(r.badge), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: border)),
      ]),
      pw.SizedBox(height: 3),
      pw.Text(_safe('${S.t('value', lang)}: ${r.valueWithUnit}$range'), style: pw.TextStyle(fontSize: 10, color: _ink)),
      if (r.needsVerify)
        pw.Padding(padding: const pw.EdgeInsets.only(top: 3), child: pw.Text(_safe(S.t('check_value', lang)), style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: _amber))),
      if (r.whatItIs.isNotEmpty)
        pw.Padding(padding: const pw.EdgeInsets.only(top: 3), child: pw.Text(_safe(r.whatItIs), style: pw.TextStyle(fontSize: 9.5, color: _muted))),
      if (r.whatItMeans.isNotEmpty)
        pw.Padding(padding: const pw.EdgeInsets.only(top: 3), child: pw.Text(_safe(r.whatItMeans), style: pw.TextStyle(fontSize: 9.5, color: _ink))),
      if (r.nextStep.isNotEmpty)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 3),
          child: pw.Text(_safe('${S.t('next_step', lang)}: ${r.nextStep}${r.nextStepSource.isEmpty ? '' : '  (${S.t('food_source', lang)}: ${r.nextStepSource})'}'), style: pw.TextStyle(fontSize: 9.5, color: _muted)),
        ),
      if (r.note.isNotEmpty)
        pw.Padding(padding: const pw.EdgeInsets.only(top: 3), child: pw.Text(_safe(r.note), style: pw.TextStyle(fontSize: 9, color: _muted))),
      for (final n in r.cpgNotes)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 3),
          child: pw.Text(_safe('${S.t('guideline', lang)}: ${n.text} (${n.source})'), style: pw.TextStyle(fontSize: 9, color: _muted)),
        ),
    ]);
  }

  static String _patientLine(Interpretation it, String lang) {
    final p = it.patient;
    final parts = <String>[];
    if (p.age != null) parts.add(lang == 'ms' ? 'Umur ${p.age}' : 'Age ${p.age}');
    if (p.sex == 'male') parts.add(lang == 'ms' ? 'Lelaki' : 'Male');
    if (p.sex == 'female') parts.add(lang == 'ms' ? 'Perempuan' : 'Female');
    return parts.join('  |  ');
  }

  static Future<Uint8List> build(Interpretation it, String dateText) async {
    final lang = it.lang;
    final doc = pw.Document();
    final widgets = <pw.Widget>[
      pw.Text(lang == 'ms' ? 'Tafsiran Laporan Makmal' : 'Lab Report Interpretation',
          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: _teal)),
      pw.SizedBox(height: 4),
      pw.Text(_safe('${S.t('report_date', lang)}: $dateText'), style: pw.TextStyle(fontSize: 10, color: _muted)),
      if (_patientLine(it, lang).isNotEmpty) pw.Padding(padding: const pw.EdgeInsets.only(top: 2), child: pw.Text(_safe(_patientLine(it, lang)), style: pw.TextStyle(fontSize: 10, color: _muted))),
      pw.SizedBox(height: 10),
      _box(_teal, PdfColors.white, [pw.Text(_safe(it.summary), style: pw.TextStyle(fontSize: 10.5, color: _ink))]),
    ];
    if (it.urgentMessage.isNotEmpty) {
      widgets.add(_box(_red, _redFill, [pw.Text(_safe(it.urgentMessage), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _ink))]));
    }
    if (it.insights.isNotEmpty) {
      widgets.add(_title(S.t('sec_patterns', lang)));
      for (final i in it.insights) {
        widgets.add(_box(_teal, PdfColors.white, [
          pw.Text(_safe(i.title), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: _ink)),
          pw.SizedBox(height: 2),
          pw.Text(_safe(i.text), style: pw.TextStyle(fontSize: 10, color: _ink)),
          pw.SizedBox(height: 2),
          pw.Text(_safe(i.source), style: pw.TextStyle(fontSize: 8.5, color: _muted)),
        ]));
      }
    }
    if (it.attention.isNotEmpty) {
      widgets.add(_title('${S.t('sec_attention', lang)} (${it.attention.length})'));
      for (final r in it.attention) {
        widgets.add(_resultCard(r, _red, _redFill, lang));
      }
    }
    if (it.watch.isNotEmpty) {
      widgets.add(_title('${S.t('sec_watch', lang)} (${it.watch.length})'));
      for (final r in it.watch) {
        widgets.add(_resultCard(r, _amber, _amberFill, lang));
      }
    }
    if (it.normal.isNotEmpty) {
      widgets.add(_title('${S.t('sec_normal', lang)} (${it.normal.length})'));
      for (final r in it.normal) {
        final range = r.refText.isEmpty ? '' : '   (${r.refText})';
        widgets.add(pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 2),
          child: pw.Text(_safe('${r.name}: ${r.valueWithUnit}$range'), style: pw.TextStyle(fontSize: 9.5, color: _ink)),
        ));
      }
    }
    if (it.notAssessed.isNotEmpty) {
      widgets.add(_title('${S.t('sec_other', lang)} (${it.notAssessed.length})'));
      for (final r in it.notAssessed) {
        widgets.add(pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 2),
          child: pw.Text(_safe('${r.name}: ${r.valueWithUnit}${r.refText.isEmpty ? '' : '   (${r.refText})'}'), style: pw.TextStyle(fontSize: 9.5, color: _ink)),
        ));
      }
    }
    if (it.unreadable.isNotEmpty) {
      widgets.add(_title(S.t('sec_unread', lang)));
      for (final u in it.unreadable) {
        widgets.add(pw.Padding(padding: const pw.EdgeInsets.only(bottom: 2), child: pw.Text(_safe('- $u'), style: pw.TextStyle(fontSize: 9.5, color: _muted))));
      }
    }
    if (it.tips.isNotEmpty) {
      widgets.add(_title(S.t('advice', lang)));
      for (final t in it.tips) {
        widgets.add(pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Text(_safe('- $t'), style: pw.TextStyle(fontSize: 10, color: _ink)),
        ));
      }
    }
    widgets.add(pw.SizedBox(height: 14));
    widgets.add(pw.Text(_safe(it.disclaimer), style: pw.TextStyle(fontSize: 8.5, color: _muted)));

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context ctx) => widgets,
        footer: (pw.Context ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(_safe('${lang == 'ms' ? 'Dijana oleh aplikasi - bukan nasihat perubatan' : 'Made by the app - not medical advice'}    ${ctx.pageNumber} / ${ctx.pagesCount}'), style: pw.TextStyle(fontSize: 8, color: _muted)),
        ),
      ),
    );
    return doc.save();
  }

  static Future<void> share(Interpretation it, String dateText) async {
    final bytes = await build(it, dateText);
    await Printing.sharePdf(bytes: bytes, filename: 'lab-report.pdf');
  }
}
