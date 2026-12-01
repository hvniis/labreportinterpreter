/// Mirrors the backend JSON (see README_backend.md).

List<dynamic> _list(dynamic v) => v is List ? v : const <dynamic>[];
String _str(dynamic v) => v == null ? '' : v.toString();

class PatientInfo {
  int? age;
  String? sex; // 'male' | 'female' | null
  bool? fasting;
  String reportDate;

  PatientInfo({this.age, this.sex, this.fasting, this.reportDate = ''});

  factory PatientInfo.fromJson(dynamic j) {
    if (j is! Map) return PatientInfo();
    return PatientInfo(
      age: j['age'] is num ? (j['age'] as num).toInt() : null,
      sex: j['sex'] is String ? j['sex'] as String : null,
      fasting: j['fasting'] is bool ? j['fasting'] as bool : null,
      reportDate: _str(j['report_date']),
    );
  }

  Map<String, dynamic> toJson() => {'age': age, 'sex': sex, 'fasting': fasting, 'report_date': reportDate};
}

/// One row read from the report. The raw JSON is kept so it can be sent back to the server unchanged
/// (apart from the user's corrections).
class ExtractedRow {
  final Map<String, dynamic> json;
  ExtractedRow(this.json);

  String get markerId => _str(json['marker_id']);
  String get rawName => _str(json['raw_name']);
  String get valueText => _str(json['value_text']);
  String get unit => _str(json['unit']);
  bool get needsVerify => json['needs_verify'] == true;
  String get verifyReason => _str(json['verify_reason']);
  String get refText {
    final r = json['ref'];
    return r is Map ? _str(r['text']) : '';
  }

  static final RegExp _num = RegExp(r'^\s*([<>])?\s*(\d+(?:[.,]\d+)?)\s*$');

  /// True if [text] is acceptable for this row.
  static bool isValid(String text, bool numeric) {
    if (text.trim().isEmpty) return false;
    return numeric ? _num.hasMatch(text) : true;
  }

  /// Applies the user's correction. Numeric rows need a number (optionally with < or >).
  void setValue(String text, bool numeric) {
    final t = text.trim();
    if (numeric) {
      final m = _num.firstMatch(t);
      if (m == null) return;
      final n = m.group(2)!.replaceAll(',', '.');
      json['value'] = double.parse(n);
      json['qualifier'] = m.group(1);
      json['value_text'] = '${m.group(1) ?? ''}$n';
    } else {
      json['value'] = null;
      json['qualifier'] = null;
      json['value_text'] = t;
    }
  }

  void markConfirmed() {
    json['needs_verify'] = false;
    json['verify_reason'] = '';
  }
}

class CpgNote {
  final String source;
  final String text;
  CpgNote(this.source, this.text);
}

class ResultItem {
  final String markerId, name, panel, valueText, unit, refText, refSource, level, badge, badgeKey, direction;
  final String whatItIs, whatItMeans, nextStep, nextStepSource, note;
  final bool needsVerify, urgent;
  final List<CpgNote> cpgNotes;

  ResultItem({
    required this.markerId,
    required this.name,
    required this.panel,
    required this.valueText,
    required this.unit,
    required this.refText,
    required this.refSource,
    required this.level,
    required this.badge,
    required this.badgeKey,
    this.direction = '',
    required this.whatItIs,
    required this.whatItMeans,
    required this.nextStep,
    this.nextStepSource = '',
    required this.note,
    required this.needsVerify,
    required this.urgent,
    required this.cpgNotes,
  });

  factory ResultItem.fromJson(Map<String, dynamic> j) => ResultItem(
        markerId: _str(j['marker_id']),
        name: _str(j['name']),
        panel: _str(j['panel']),
        valueText: _str(j['value_text']),
        unit: _str(j['unit']),
        refText: _str(j['ref_text']),
        refSource: _str(j['ref_source']),
        level: _str(j['level']),
        badge: _str(j['badge']),
        badgeKey: _str(j['badge_key']),
        direction: _str(j['direction']),
        whatItIs: _str(j['what_it_is']),
        whatItMeans: _str(j['what_it_means']),
        nextStep: _str(j['next_step']),
        nextStepSource: _str(j['next_step_source']),
        note: _str(j['note']),
        needsVerify: j['needs_verify'] == true,
        urgent: j['urgent'] == true,
        cpgNotes: _list(j['cpg_notes']).whereType<Map>().map((n) => CpgNote(_str(n['source']), _str(n['text']))).toList(),
      );

  String get valueWithUnit => unit.isEmpty ? valueText : '$valueText $unit';
}

class InsightItem {
  final String id, title, text, source, level;
  InsightItem(this.id, this.title, this.text, this.source, this.level);
  factory InsightItem.fromJson(Map<String, dynamic> j) =>
      InsightItem(_str(j['id']), _str(j['title']), _str(j['text']), _str(j['source']), _str(j['level']));
}

class Interpretation {
  final String lang, summary, urgentMessage, disclaimer;
  final List<String> tips, unreadable;
  final List<ResultItem> attention, watch, normal, notAssessed;
  final List<InsightItem> insights;
  final PatientInfo patient;
  final bool llmUsed;

  Interpretation({
    required this.lang,
    required this.summary,
    required this.urgentMessage,
    required this.disclaimer,
    required this.tips,
    required this.unreadable,
    required this.attention,
    required this.watch,
    required this.normal,
    required this.notAssessed,
    required this.insights,
    required this.patient,
    required this.llmUsed,
  });

  static List<ResultItem> _items(dynamic v) =>
      _list(v).whereType<Map>().map((e) => ResultItem.fromJson(Map<String, dynamic>.from(e))).toList();

  factory Interpretation.fromJson(Map<String, dynamic> j) => Interpretation(
        lang: _str(j['lang']).isEmpty ? 'en' : _str(j['lang']),
        summary: _str(j['summary']),
        urgentMessage: _str(j['urgent_message']),
        disclaimer: _str(j['disclaimer']),
        tips: _list(j['tips']).map((e) => e.toString()).toList(),
        unreadable: _list(j['unreadable']).map((e) => e.toString()).toList(),
        attention: _items(j['attention']),
        watch: _items(j['watch']),
        normal: _items(j['normal']),
        notAssessed: _items(j['not_assessed']),
        insights: _list(j['insights']).whereType<Map>().map((e) => InsightItem.fromJson(Map<String, dynamic>.from(e))).toList(),
        patient: PatientInfo.fromJson(j['patient']),
        llmUsed: j['llm_used'] == true,
      );
}

class JobStatus {
  final String jobId, status, message, error;
  final int progress;
  final Map<String, dynamic>? extraction;
  final Map<String, dynamic>? interpretation;

  JobStatus({
    required this.jobId,
    required this.status,
    required this.progress,
    required this.message,
    required this.error,
    this.extraction,
    this.interpretation,
  });

  factory JobStatus.fromJson(Map<String, dynamic> j) => JobStatus(
        jobId: _str(j['job_id']),
        status: _str(j['status']),
        progress: j['progress'] is num ? (j['progress'] as num).toInt() : 0,
        message: _str(j['message']),
        error: _str(j['error']),
        extraction: j['extraction'] is Map ? Map<String, dynamic>.from(j['extraction'] as Map) : null,
        interpretation: j['interpretation'] is Map ? Map<String, dynamic>.from(j['interpretation'] as Map) : null,
      );
}

class MarkerInfo {
  final String id, name, panel, kind;
  MarkerInfo(this.id, this.name, this.panel, this.kind);
  factory MarkerInfo.fromJson(Map<String, dynamic> j) =>
      MarkerInfo(_str(j['id']), _str(j['name']), _str(j['panel']), _str(j['kind']));
  bool get numeric => kind == 'numeric';
}
