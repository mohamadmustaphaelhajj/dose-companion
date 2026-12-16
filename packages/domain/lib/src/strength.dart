/// Strength normalization for exact matching (spec 8.1).
///
/// Ported from the pilot's `ProductLabel.strengthKey`. Decimal punctuation,
/// case, spacing and trailing zeros normalize; there is no unit conversion and
/// no dose arithmetic. Anything ambiguous normalizes to an empty key, which
/// means "unknown", never a guess.
abstract final class Strength {
  static final _scalar = RegExp(r'^(\d+(?:[.,]\d+)?)\s*(mcg|ug|mg|g|ml|iu|%)$');
  static final _thousands = RegExp(r',\d{3,}$');

  /// Folds case, the micro sign and Latin accents so OCR variants compare.
  static String normalize(String? value) {
    final lower = (value ?? '').toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_fold[char] ?? char);
    }
    return buffer.toString();
  }

  /// Canonical key such as `2.5 mg`, or `''` when the text is not exactly one
  /// positive amount with one supported unit.
  static String key(String? value) {
    final match = _scalar.firstMatch(normalize(value).trim());
    if (match == null) return '';
    final number = match.group(1)!;
    // A comma followed by three or more digits may be a thousands separator.
    if (_thousands.hasMatch(number)) return '';
    final canonical = _canonicalNumber(number.replaceAll(',', '.'));
    if (canonical == null) return '';
    final unit = match.group(2) == 'ug' ? 'mcg' : match.group(2)!;
    return '$canonical $unit';
  }

  /// True only when both strengths normalize to the same non-empty key.
  static bool same(String? a, String? b) {
    final ka = key(a);
    return ka.isNotEmpty && ka == key(b);
  }

  /// Decimal string with leading and trailing zeros stripped, or null if zero.
  /// Uses string arithmetic so `2.5` and `25` can never collide via doubles.
  static String? _canonicalNumber(String text) {
    final parts = text.split('.');
    var whole = parts[0].replaceFirst(RegExp(r'^0+'), '');
    var fraction = parts.length > 1
        ? parts[1].replaceFirst(RegExp(r'0+$'), '')
        : '';
    if (whole.isEmpty && fraction.isEmpty) return null;
    if (whole.isEmpty) whole = '0';
    return fraction.isEmpty ? whole : '$whole.$fraction';
  }

  static const _fold = {
    'µ': 'u',
    'μ': 'u',
    'à': 'a',
    'â': 'a',
    'ä': 'a',
    'á': 'a',
    'ç': 'c',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'î': 'i',
    'ï': 'i',
    'í': 'i',
    'ı': 'i',
    'ô': 'o',
    'ö': 'o',
    'ó': 'o',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ú': 'u',
    'ÿ': 'y',
    'ğ': 'g',
    'ş': 's',
  };
}
