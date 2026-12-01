import 'dart:convert';

import '../core/format.dart';
import 'api_models.dart';

class TagInfo {
  final String text;
  final String level;
  TagInfo(this.text, this.level);
  Map<String, dynamic> toJson() => {'t': text, 'l': level};
  factory TagInfo.fromJson(Map<String, dynamic> j) => TagInfo(j['t']?.toString() ?? '', j['l']?.toString() ?? 'normal');
}

/// A saved report (one row of the local SQLite history).
class ReportRecord {
  int? id;
  DateTime createdAt;
  String reportDate; // as printed on the report (may be empty)
  String lang; // language currently shown
  Map<String, dynamic> extraction; // {'patient':..., 'results': [...], 'unmatched_lines': [...]}
  String? interpEn;
  String? interpMs;
  int attention;
  int watch;
  int normal;
  List<TagInfo> tags;

  ReportRecord({
    this.id,
    required this.createdAt,
    required this.reportDate,
    required this.lang,
    required this.extraction,
    this.interpEn,
    this.interpMs,
    this.attention = 0,
    this.watch = 0,
    this.normal = 0,
    this.tags = const [],
  });

  /// Lab printed on the report (detected by the backend; empty for older saved reports).
  String get labName => (extraction['lab_name'] ?? '').toString();

  PatientInfo get patient => PatientInfo.fromJson(extraction['patient']);
  set patient(PatientInfo p) => extraction['patient'] = p.toJson();

  List<Map<String, dynamic>> get rows =>
      (extraction['results'] as List? ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  List<String> get unmatched => (extraction['unmatched_lines'] as List? ?? const []).map((e) => e.toString()).toList();

  String? jsonFor(String l) => l == 'ms' ? interpMs : interpEn;

  void setJson(String l, String? value) {
    if (l == 'ms') {
      interpMs = value;
    } else {
      interpEn = value;
    }
  }

  Interpretation? interpretationFor(String l) {
    final s = jsonFor(l);
    if (s == null) return null;
    return Interpretation.fromJson(jsonDecode(s) as Map<String, dynamic>);
  }

  /// The date shown to the user: the date printed on the report if we could read it, else the day it was analysed.
  String displayDate({String lang = 'en'}) {
    final d = parseReportDate(reportDate) ?? createdAt;
    return formatDate(d, lang: lang);
  }

  DateTime get sortDate => parseReportDate(reportDate) ?? createdAt;

  /// Recompute the counts and the tags shown on the History card.
  void refreshSummary(Interpretation it) {
    attention = it.attention.length;
    watch = it.watch.length;
    normal = it.normal.length;
    final out = <TagInfo>[];
    for (final r in it.attention.take(3)) {
      out.add(TagInfo('${shortName(r.name)}: ${r.badge}', 'attention'));
    }
    for (final r in it.watch.take(out.length >= 3 ? 1 : 2)) {
      out.add(TagInfo('${shortName(r.name)}: ${r.badge}', 'watch'));
    }
    if (out.isEmpty) {
      for (final r in it.normal.take(3)) {
        out.add(TagInfo('${shortName(r.name)}: ${r.badge.toLowerCase()}', 'normal'));
      }
    }
    final shown = out.length;
    final total = attention + watch;
    if (total > shown && shown > 0) {
      out.add(TagInfo('+${total - shown} more', 'neutral'));
    }
    tags = out;
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'created_at': createdAt.toIso8601String(),
        'report_date': reportDate,
        'lang': lang,
        'extraction': jsonEncode(extraction),
        'interp_en': interpEn,
        'interp_ms': interpMs,
        'attention': attention,
        'watch': watch,
        'normal': normal,
        'tags': jsonEncode(tags.map((t) => t.toJson()).toList()),
      };

  factory ReportRecord.fromMap(Map<String, Object?> m) {
    final tagList = <TagInfo>[];
    try {
      final raw = jsonDecode((m['tags'] as String?) ?? '[]') as List;
      for (final t in raw) {
        tagList.add(TagInfo.fromJson(Map<String, dynamic>.from(t as Map)));
      }
    } catch (_) {}
    return ReportRecord(
      id: m['id'] as int?,
      createdAt: DateTime.tryParse((m['created_at'] as String?) ?? '') ?? DateTime.now(),
      reportDate: (m['report_date'] as String?) ?? '',
      lang: (m['lang'] as String?) ?? 'en',
      extraction: Map<String, dynamic>.from(jsonDecode((m['extraction'] as String?) ?? '{}') as Map),
      interpEn: m['interp_en'] as String?,
      interpMs: m['interp_ms'] as String?,
      attention: (m['attention'] as int?) ?? 0,
      watch: (m['watch'] as int?) ?? 0,
      normal: (m['normal'] as int?) ?? 0,
      tags: tagList,
    );
  }
}
