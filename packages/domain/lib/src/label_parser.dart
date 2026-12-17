import 'strength.dart';

/// What the directions say about timing, when that is clear (spec 9.5).
/// Anything unclear stays null for the person to choose: never a guess.
final class ParsedTiming {
  const ParsedTiming({
    this.timesPerDay,
    this.everyNHours,
    this.asNeeded = false,
  });

  /// "Twice daily" → 2.
  final int? timesPerDay;

  /// "Every 8 hours" → 8.
  final int? everyNHours;

  /// "As needed", "PRN", "au besoin", "gerektiğinde".
  final bool asNeeded;

  @override
  bool operator ==(Object other) =>
      other is ParsedTiming &&
      other.timesPerDay == timesPerDay &&
      other.everyNHours == everyNHours &&
      other.asNeeded == asNeeded;

  @override
  int get hashCode => Object.hash(timesPerDay, everyNHours, asNeeded);

  @override
  String toString() =>
      'ParsedTiming(timesPerDay: $timesPerDay, everyNHours: $everyNHours, '
      'asNeeded: $asNeeded)';
}

/// A first draft from a photographed label, for the person to review. Every
/// field may be null; nothing here is saved without their confirmation.
final class LabelDraft {
  const LabelDraft({
    this.name,
    this.strength,
    this.din,
    this.directions,
    this.timing,
    this.quantity,
  });

  /// The words before the strength on the strength's line, if any.
  final String? name;

  /// Canonical strength such as `2.5 mg`. Null when absent or ambiguous
  /// (two different strengths on one label).
  final String? strength;

  /// Canadian Drug Identification Number, 8 digits.
  final String? din;

  /// The original directions text, unchanged (spec 9.1 step 5).
  final String? directions;

  /// Timing read from [directions], or null when unclear.
  final ParsedTiming? timing;

  /// "Take 2 tablets" → 2. Always confirmed by the person.
  final int? quantity;
}

/// Conservative reader for English, French and Turkish labels (decision D3:
/// labels in English or Turkish; French kept for Canadian bilingual labels).
/// Closed vocabulary only; unknown stays unknown.
abstract final class LabelParser {
  static LabelDraft parse(String ocrText) {
    final lines = [
      for (final l in ocrText.split(RegExp(r'[\r\n]+')))
        if (l.trim().isNotEmpty) l.trim(),
    ];
    final strength = _strength(lines);
    final directions = _directions(lines);
    return LabelDraft(
      name: strength == null ? null : _name(lines, strength.$2),
      strength: strength?.$1,
      din: _din(ocrText),
      directions: directions,
      timing: directions == null ? null : timing(directions),
      quantity: directions == null ? null : quantity(directions),
    );
  }

  static final _strengthPattern = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*(mcg|ug|µg|μg|mg|g|ml|iu|ui)\b',
    caseSensitive: false,
  );

  /// The one strength on the label, with the line it was found on. Several
  /// different strengths (for example "500 mg" and "1000 mg") → null.
  static (String, int)? _strength(List<String> lines) {
    String? found;
    int? line;
    for (var i = 0; i < lines.length; i++) {
      for (final m in _strengthPattern.allMatches(lines[i])) {
        var unit = m.group(2)!.toLowerCase();
        if (unit == 'ui') unit = 'iu';
        final key = Strength.key('${m.group(1)} $unit');
        if (key.isEmpty) continue;
        if (found != null && found != key) return null;
        found ??= key;
        line ??= i;
      }
    }
    return found == null ? null : (found, line!);
  }

  /// Text before the strength on its line, title-cased; null if too short or
  /// just numbers.
  static String? _name(List<String> lines, int index) {
    final line = lines[index];
    final m = _strengthPattern.firstMatch(line)!;
    final before = line
        .substring(0, m.start)
        .replaceAll(RegExp(r'[^A-Za-zÀ-ÿĞğİıŞşÇçÖöÜü\- ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (before.length < 3) return null;
    return before
        .split(' ')
        .map((w) => w.isEmpty ? w : _titleWord(w))
        .join(' ');
  }

  static String _titleWord(String w) => w
      .split('-')
      .map(
        (p) =>
            p.isEmpty ? p : p[0].toUpperCase() + p.substring(1).toLowerCase(),
      )
      .join('-');

  static final _dinPattern = RegExp(
    r'\b(?:DIN|NIP)\s*[:#]?\s*(\d{8})\b',
    caseSensitive: false,
  );

  static String? _din(String text) {
    final all = {for (final m in _dinPattern.allMatches(text)) m.group(1)!};
    return all.length == 1 ? all.single : null;
  }

  static final _directionStart = RegExp(
    r'^(take|use|apply|inhale|prendre|appliquer|inhaler|g[uü]nde|her\s+\d+|'
    r'ihtiya[cç]|gerekti[gğ]inde|\d+\s*(tablet|tab|kaps|caps|comprim))',
    caseSensitive: false,
  );

  /// From the first line that starts like directions, up to three lines.
  static String? _directions(List<String> lines) {
    for (var i = 0; i < lines.length; i++) {
      if (_directionStart.hasMatch(lines[i])) {
        return lines.skip(i).take(3).join(' ');
      }
    }
    return null;
  }

  static const _numbers = {
    'one': 1,
    'once': 1,
    'two': 2,
    'twice': 2,
    'three': 3,
    'four': 4,
    'une': 1,
    'un': 1,
    'deux': 2,
    'trois': 3,
    'quatre': 4,
    'bir': 1,
    'iki': 2,
    'uc': 3,
    'dort': 4,
  };

  static int? _number(String word) =>
      int.tryParse(word) ?? _numbers[word.toLowerCase()];

  static final _timesPerDay = [
    // English
    RegExp(r'\b(once|twice)\s+(a\s+day|daily)\b'),
    RegExp(r'\b(\w+)\s+times?\s+(a\s+day|daily|per\s+day)\b'),
    // French
    RegExp(r'\b(\w+)\s+fois\s+par\s+jour\b'),
    // Turkish (folded: "gunde 2 kez", "gunde iki defa")
    RegExp(r'\bgunde\s+(\w+)\s+(kez|defa|kere)\b'),
  ];

  static final _fixedDaily = {
    RegExp(r'\bonce\s+daily\b|\bdaily\b|\bevery\s+day\b'): 1,
    RegExp(r'\bbid\b'): 2,
    RegExp(r'\btid\b'): 3,
    RegExp(r'\bqid\b'): 4,
    RegExp(r'\bat\s+bedtime\b|\bau\s+coucher\b|\byatmadan\s+once\b'): 1,
    RegExp(r'\bin\s+the\s+morning\b|\ble\s+matin\b|\bsabahlari\b'): 1,
  };

  static final _everyHours = [
    RegExp(r'\bevery\s+(\d+)\s*(hours?|hrs?|h)\b'),
    RegExp(r'\btoutes\s+les\s+(\d+)\s*(heures?|h)\b'),
    RegExp(r'\bher\s+(\d+)\s+saatte\s+bir\b'),
  ];

  static final _asNeeded = RegExp(
    r'\bas\s+needed\b|\bprn\b|\bif\s+needed\b|\bau\s+besoin\b|'
    r'\bsi\s+besoin\b|\bgerektiginde\b|\bihtiyac\s+halinde\b',
  );

  /// Timing from directions text, or null when it is missing or says two
  /// different things.
  static ParsedTiming? timing(String directions) {
    final text = Strength.normalize(directions);
    final found = <ParsedTiming>{};
    if (_asNeeded.hasMatch(text)) {
      found.add(const ParsedTiming(asNeeded: true));
    }
    for (final p in _everyHours) {
      for (final m in p.allMatches(text)) {
        final n = int.parse(m.group(1)!);
        if (n >= 1 && n <= 24) found.add(ParsedTiming(everyNHours: n));
      }
    }
    final perDay = <int>{};
    for (final p in _timesPerDay) {
      for (final m in p.allMatches(text)) {
        final n = _number(m.group(1)!);
        if (n != null && n >= 1 && n <= 8) perDay.add(n);
      }
    }
    if (perDay.isEmpty) {
      for (final entry in _fixedDaily.entries) {
        if (entry.key.hasMatch(text)) perDay.add(entry.value);
      }
    }
    for (final n in perDay) {
      found.add(ParsedTiming(timesPerDay: n));
    }
    // "Every 4 hours as needed" is as-needed with a gap: keep it as-needed.
    if (found.any((t) => t.asNeeded)) {
      return found.every((t) => t.asNeeded || t.everyNHours != null)
          ? const ParsedTiming(asNeeded: true)
          : null;
    }
    return found.length == 1 ? found.single : null;
  }

  static final _quantity = [
    RegExp(
      r'\b(?:take|prendre)\s+(\w+)\s+(tablets?|tabs?|capsules?|comprimes?|gelules?|pills?)\b',
    ),
    RegExp(r'\b(\w+)\s+(tablet|kapsul|draje)\b'),
  ];

  /// "Take 2 tablets" → 2; null when absent or contradictory.
  static int? quantity(String directions) {
    final text = Strength.normalize(directions);
    final found = <int>{};
    for (final p in _quantity) {
      for (final m in p.allMatches(text)) {
        final n = _number(m.group(1)!);
        if (n != null && n >= 1 && n <= 10) found.add(n);
      }
    }
    return found.length == 1 ? found.single : null;
  }
}
