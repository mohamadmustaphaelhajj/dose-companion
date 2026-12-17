import 'strength.dart';

/// What a bottle check concluded from one reading of the label (spec 8.1).
enum BottleVerdict {
  /// Name (or alias) and exact strength both found.
  match,

  /// The name matches but every strength on the label differs from the
  /// medication's. Shown as "This looks like a different prescription", never
  /// silently accepted or updated.
  differentStrength,

  /// Not this medication, or not readable enough yet. Keep looking.
  noMatch,
}

/// Dose-time label matching, pure and offline (spec 8, 8.1, 9.3).
///
/// Strength is exact: `25 mg` never matches `2.5 mg`, `0.5 mg` never matches
/// `5 mg`, and `mg` never matches `mcg`. Names are fuzzy (case, accents and a
/// small number of OCR slips are tolerated) because a curved, hand-held label
/// misreads letters far more often than it misreads a whole word.
abstract final class LabelMatcher {
  /// `label_exact` for prescriptions: the name or one alias, and the exact
  /// strength anywhere in the text (including inside the directions).
  ///
  /// [strength] is the saved strength text, for example `2.5 mg`. If it does
  /// not normalize to a key (unknown strength), only the name is checked; the
  /// app should then offer the one-question confirmation instead of relying on
  /// this alone when two items share a name.
  static BottleVerdict labelExact(
    String ocrText, {
    required String name,
    List<String> aliases = const [],
    String? strength,
  }) {
    final words = _words(ocrText);
    final names = [name, ...aliases].where((n) => _words(n).isNotEmpty);
    final nameFound = names.any((n) => _containsName(words, _words(n)));
    if (!nameFound) return BottleVerdict.noMatch;

    final target = Strength.key(strength);
    if (target.isEmpty) return BottleVerdict.match;
    final found = strengthsIn(ocrText);
    if (found.contains(target)) return BottleVerdict.match;
    if (found.isNotEmpty) return BottleVerdict.differentStrength;
    return BottleVerdict.noMatch;
  }

  /// `tapped_words` for vitamins and supplements (spec 9.3): every token with
  /// a digit must be found exactly, and at least half of the other tokens
  /// (rounded up) must be found, tolerating small OCR slips. Order and
  /// position on the bottle do not matter.
  static bool tappedWords(String ocrText, List<String> tokens) {
    final words = _words(ocrText);
    final numeric = <List<String>>[];
    final other = <List<String>>[];
    for (final t in tokens) {
      final w = _words(t);
      if (w.isEmpty) continue;
      (w.any(_hasDigit) ? numeric : other).add(w);
    }
    if (numeric.isEmpty && other.isEmpty) return false;
    for (final n in numeric) {
      if (!_containsExact(words, n)) return false;
    }
    final needed = (other.length + 1) ~/ 2;
    final hits = other.where((o) => _containsName(words, o)).length;
    return hits >= needed;
  }

  /// Every strength key printed in [text], for example `{2.5 mg, 500 mg}`.
  /// A number glued to a preceding digit or decimal mark is never read on its
  /// own, so `0.5 mg` can't yield `5 mg` and `2.5 mg` can't yield `5 mg`.
  static Set<String> strengthsIn(String text) {
    final folded = Strength.normalize(text);
    final keys = <String>{};
    for (final m in _strengthPattern.allMatches(folded)) {
      var unit = m.group(2)!;
      if (unit == 'ui') unit = 'iu';
      final key = Strength.key('${m.group(1)} $unit');
      if (key.isNotEmpty) keys.add(key);
    }
    return keys;
  }

  /// Words a person can tap on a photographed vitamin or supplement label
  /// (spec 9.2): each amount with its unit as one token ("1000 IU"), then the
  /// other words of two or more characters, in reading order, without
  /// repeats. Nothing here is stored; only the tapped tokens are.
  static List<String> tokenCandidates(String ocrText, {int limit = 40}) {
    final seen = <String>{};
    final out = <String>[];
    void add(String token) {
      final key = _words(token).join(' ');
      if (key.isEmpty || !seen.add(key) || out.length >= limit) return;
      out.add(token);
    }

    for (final line in ocrText.split(RegExp(r'[\r\n]+'))) {
      var rest = line;
      for (final m in _amountPattern.allMatches(line)) {
        add('${m[1]} ${m[2]}');
        rest = rest.replaceFirst(m[0]!, ' ');
      }
      for (final m in _tokenPattern.allMatches(rest)) {
        if (m[0]!.length >= 2) add(m[0]!);
      }
    }
    return out;
  }

  static final _amountPattern = RegExp(
    r'(?<![\d.,])(\d+(?:[.,]\d+)?)\s*(mcg|µg|μg|ug|mg|g|ml|iu|ui)(?![a-zA-Z])',
    caseSensitive: false,
  );

  static final _tokenPattern = RegExp(
    r'[A-Za-z0-9À-ÿĞğİıŞşÇçÖöÜü]+(?:[-.][A-Za-z0-9À-ÿĞğİıŞşÇçÖöÜü]+)*',
  );

  static final _strengthPattern = RegExp(
    r'(?<![\d.,])(\d+(?:[.,]\d+)?)\s*(mcg|ug|mg|g|ml|iu|ui)(?![a-z])',
  );

  /// Lower-case, accent-folded words, with letters and numbers split apart so
  /// `1000IU`, `1000 IU` and `D3`/`D 3` read the same. A decimal comma between
  /// digits becomes a point so `2,5` reads as `2.5`.
  static List<String> _words(String text) {
    final folded = Strength.normalize(text)
        .replaceAll('\u0307', '') // Turkish İ lower-cases to i + dot above.
        .replaceAllMapped(RegExp(r'(\d),(\d)'), (m) => '${m[1]}.${m[2]}');
    return RegExp(r'\d+(?:\.\d+)?|[a-z]+')
        .allMatches(folded)
        .map((m) => m[0]!)
        .toList();
  }

  static bool _hasDigit(String w) => w.contains(RegExp(r'\d'));

  /// True when [target] words appear in order in [words]. Each target word may
  /// be split across up to three OCR words ("Met formin") and is compared
  /// fuzzily; words with digits are compared exactly.
  static bool _containsName(List<String> words, List<String> target) {
    for (var start = 0; start < words.length; start++) {
      if (_matchFrom(words, start, target, fuzzy: true)) return true;
    }
    return false;
  }

  static bool _containsExact(List<String> words, List<String> target) {
    for (var start = 0; start < words.length; start++) {
      if (_matchFrom(words, start, target, fuzzy: false)) return true;
    }
    return false;
  }

  static bool _matchFrom(
    List<String> words,
    int start,
    List<String> target, {
    required bool fuzzy,
  }) {
    if (target.isEmpty) return true;
    final want = target.first;
    var joined = '';
    for (var span = 1; span <= 3 && start + span <= words.length; span++) {
      joined += words[start + span - 1];
      final ok = fuzzy && !_hasDigit(want) && !_hasDigit(joined)
          ? _close(joined, want)
          : joined == want;
      if (ok &&
          _matchFrom(words, start + span, target.sublist(1), fuzzy: fuzzy)) {
        return true;
      }
    }
    return false;
  }

  /// Allowed OCR slips: none up to 4 letters, one up to 8, two beyond.
  static bool _close(String a, String b) {
    final limit = b.length <= 4 ? 0 : (b.length <= 8 ? 1 : 2);
    if ((a.length - b.length).abs() > limit) return false;
    return _distance(a, b, limit) <= limit;
  }

  /// Levenshtein distance, stopping early once it exceeds [limit].
  static int _distance(String a, String b, int limit) {
    var previous = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final current = List<int>.filled(b.length + 1, 0)..[0] = i;
      var rowMin = current[0];
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        current[j] = [
          previous[j] + 1,
          current[j - 1] + 1,
          previous[j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y);
        if (current[j] < rowMin) rowMin = current[j];
      }
      if (rowMin > limit) return limit + 1;
      previous = current;
    }
    return previous[b.length];
  }
}

/// Accepts a reading only after it repeats on [frames] consecutive frames
/// (spec 8.1, default 2, allowed 2–3), so one misread frame can't decide.
/// Any change resets the count.
final class FrameStability<T> {
  FrameStability({this.frames = 2})
    : assert(frames >= 2 && frames <= 3, 'frames must be 2 or 3');

  final int frames;
  T? _last;
  var _count = 0;

  /// Feeds one frame's reading; returns it once it is stable, otherwise null.
  T? add(T reading) {
    if (_count > 0 && reading == _last) {
      _count++;
    } else {
      _last = reading;
      _count = 1;
    }
    return _count >= frames ? reading : null;
  }

  void reset() {
    _last = null;
    _count = 0;
  }
}
