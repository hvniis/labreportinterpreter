/// Mirrors POST /api/v1/diet (version 2: one card per concern with swaps, foods to eat more, go easy on).
String _s(dynamic v) => v == null ? '' : v.toString();
List<dynamic> _l(dynamic v) => v is List ? v : const <dynamic>[];
List<String> _ls(dynamic v) => _l(v).map((e) => e.toString()).toList();
List<T> _map<T>(dynamic v, T Function(Map<String, dynamic>) f) => _l(v).whereType<Map>().map((e) => f(Map<String, dynamic>.from(e))).toList();

class DietFinding {
  final String markerId, name, direction, level;
  DietFinding(this.markerId, this.name, this.direction, this.level);
  factory DietFinding.fromJson(Map<String, dynamic> j) => DietFinding(_s(j['marker_id']), _s(j['name']), _s(j['direction']), _s(j['level']));
}

class DietSource {
  final String key, title, quote, more;
  DietSource(this.key, this.title, this.quote, this.more);
  factory DietSource.fromJson(Map<String, dynamic> j) => DietSource(_s(j['key']), _s(j['title']), _s(j['quote']), _s(j['more']));
}

class DietSwap {
  final String category, before, after, cite, source;
  DietSwap(this.category, this.before, this.after, this.cite, this.source);
  factory DietSwap.fromJson(Map<String, dynamic> j) =>
      DietSwap(_s(j['category']), _s(j['before']), _s(j['after']), _s(j['cite']), _s(j['source']));
}

class DietGroup {
  final String category, label, cite, source, note;
  final List<String> foods;
  DietGroup(this.category, this.label, this.foods, this.cite, this.source, this.note);
  factory DietGroup.fromJson(Map<String, dynamic> j) =>
      DietGroup(_s(j['category']), _s(j['label']), _ls(j['foods']), _s(j['cite']), _s(j['source']), _s(j['note']));
}

class DietGoEasy {
  final List<String> foods;
  final String cite, source;
  DietGoEasy(this.foods, this.cite, this.source);
  factory DietGoEasy.fromJson(Map<String, dynamic> j) => DietGoEasy(_ls(j['foods']), _s(j['cite']), _s(j['source']));
}

class DietCard {
  final String key, title, level, direction, why, note;
  final List<String> because;
  final List<DietSwap> swaps;
  final List<DietGroup> eatMore;
  final DietGoEasy? goEasy;
  final bool doctorOnly;
  DietCard(this.key, this.title, this.level, this.direction, this.why, this.note, this.because, this.swaps, this.eatMore, this.goEasy, this.doctorOnly);
  factory DietCard.fromJson(Map<String, dynamic> j) => DietCard(
        _s(j['key']), _s(j['title']), _s(j['level']), _s(j['direction']), _s(j['why']), _s(j['note']), _ls(j['because']),
        _map(j['swaps'], DietSwap.fromJson), _map(j['eat_more'], DietGroup.fromJson),
        j['go_easy'] is Map ? DietGoEasy.fromJson(Map<String, dynamic>.from(j['go_easy'] as Map)) : null,
        j['doctor_only'] == true,
      );
}

class DietTip {
  final String text, cite, source;
  DietTip(this.text, this.cite, this.source);
}

class DietPlan {
  final List<DietFinding> findings;
  final List<DietCard> cards;
  final bool showGeneral;
  final String generalText, caution, disclaimer;
  final List<DietTip> tips;
  final List<DietSource> sources;

  DietPlan({
    required this.findings,
    required this.cards,
    required this.showGeneral,
    required this.generalText,
    required this.caution,
    required this.disclaimer,
    required this.tips,
    required this.sources,
  });

  DietSource? sourceFor(String key) {
    for (final s in sources) {
      if (s.key == key) return s;
    }
    return null;
  }

  factory DietPlan.fromJson(Map<String, dynamic> j) => DietPlan(
        findings: _map(j['findings'], DietFinding.fromJson),
        cards: _map(j['cards'], DietCard.fromJson),
        showGeneral: j['show_general'] == true,
        generalText: _s(j['general_text']),
        caution: _s(j['caution']),
        disclaimer: _s(j['disclaimer']),
        tips: _map(j['general_tips'], (m) => DietTip(_s(m['text']), _s(m['cite']), _s(m['source']))),
        sources: _map(j['sources'], DietSource.fromJson),
      );
}
