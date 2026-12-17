import 'dart:async';
import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:http/http.dart' as http;

/// Looks up a DIN as a hint while reviewing a scanned label (spec 9.1 step
/// 3, 9.4). Returns null when the DIN is unknown, the phone is offline or
/// the service is slow: the lookup never blocks or decides anything.
abstract interface class DinLookup {
  Future<DinProduct?> lookup(String din);
}

/// Health Canada's public Drug Product Database API. Only the 8-digit DIN is
/// sent; no personal data.
class HealthCanadaDinLookup implements DinLookup {
  HealthCanadaDinLookup({
    http.Client? client,
    this.timeout = const Duration(seconds: 5),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static const _base = 'https://health-products.canada.ca/api/drug';

  @override
  Future<DinProduct?> lookup(String din) async {
    if (!RegExp(r'^\d{8}$').hasMatch(din)) return null;
    try {
      final products = await _get('$_base/drugproduct/?din=$din&type=json');
      final product = products.firstWhere(
        (p) => p['drug_identification_number'] == din,
        orElse: () => const {},
      );
      final code = product['drug_code'];
      if (code == null) return null;
      final ingredients = await _get(
        '$_base/activeingredient/?id=$code&type=json',
      );
      return DinProduct(
        din: din,
        brandName: '${product['brand_name'] ?? ''}'.trim(),
        ingredients: [
          for (final i in ingredients)
            DinIngredient(
              name: '${i['ingredient_name'] ?? ''}'.trim(),
              strength: _text(i['strength']),
              unit: _text(i['strength_unit']),
            ),
        ],
      );
    } on Exception {
      return null;
    }
  }

  /// The API answers with one object or a list of them.
  Future<List<Map<String, Object?>>> _get(String url) async {
    final response = await _client.get(Uri.parse(url)).timeout(timeout);
    if (response.statusCode != 200) return const [];
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    return switch (body) {
      final List<Object?> list => [
        for (final e in list)
          if (e is Map<String, Object?>) e,
      ],
      final Map<String, Object?> one => [one],
      _ => const [],
    };
  }

  static String? _text(Object? v) {
    final s = v?.toString().trim() ?? '';
    return s.isEmpty ? null : s;
  }
}
