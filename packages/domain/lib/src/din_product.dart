import 'strength.dart';

/// One active ingredient as Health Canada's Drug Product Database lists it.
final class DinIngredient {
  const DinIngredient({required this.name, this.strength, this.unit});
  final String name;
  final String? strength;
  final String? unit;

  /// Canonical strength such as `2.5 mg`, or `''` when it doesn't normalize
  /// (for example units like `UNIT` or `%` per volume).
  String get strengthKey {
    final unit = switch (this.unit?.trim().toLowerCase()) {
      'unit' || 'units' || 'iu' => 'iu',
      final u => u,
    };
    return unit == null || strength == null
        ? ''
        : Strength.key('${strength!.trim()} $unit');
  }
}

/// What the DIN lookup returned for one product (spec 9.1 step 3, 9.4).
/// A hint only: it never replaces what the person confirms.
final class DinProduct {
  const DinProduct({
    required this.din,
    required this.brandName,
    this.ingredients = const [],
  });
  final String din;
  final String brandName;
  final List<DinIngredient> ingredients;

  /// Every normalized strength listed for this DIN.
  Set<String> get strengthKeys => {
    for (final i in ingredients)
      if (i.strengthKey.isNotEmpty) i.strengthKey,
  };

  /// The single strength to suggest when the label showed none, or null when
  /// there are several (combination products) or none that normalize.
  String? get onlyStrength {
    final keys = strengthKeys;
    return keys.length == 1 ? keys.single : null;
  }

  /// Names a person might see on a bottle: the brand and each ingredient,
  /// title-cased, without repeats.
  List<String> get names {
    final seen = <String>{};
    return [
      for (final n in [brandName, ...ingredients.map((i) => i.name)])
        if (n.trim().isNotEmpty && seen.add(Strength.normalize(n.trim())))
          _title(n.trim()),
    ];
  }

  /// The label's strength disagrees with every strength listed for this DIN.
  /// Unknown on either side is never a mismatch.
  bool mismatches(String? labelStrength) {
    final label = Strength.key(labelStrength);
    final listed = strengthKeys;
    return label.isNotEmpty && listed.isNotEmpty && !listed.contains(label);
  }

  static String _title(String s) => s
      .toLowerCase()
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');
}
