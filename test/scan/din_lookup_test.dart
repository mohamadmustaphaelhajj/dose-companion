import 'dart:async';
import 'dart:convert';

import 'package:dose_companion/scan/din_lookup.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Fictional DIN and product, in the shape Health Canada's API returns.
void main() {
  final requested = <Uri>[];

  http.Client client({
    Object? product,
    Object? ingredients,
    int status = 200,
    bool hang = false,
  }) => MockClient((request) async {
    requested.add(request.url);
    if (hang) await Completer<void>().future;
    final body = request.url.path.contains('drugproduct')
        ? product
        : ingredients;
    return http.Response(jsonEncode(body), status);
  });

  setUp(requested.clear);

  test('reads the brand and ingredients for a DIN', () async {
    final lookup = HealthCanadaDinLookup(
      client: client(
        product: [
          {
            'drug_code': 99999,
            'drug_identification_number': '02345678',
            'brand_name': 'FICTIONOL',
          },
        ],
        ingredients: [
          {
            'drug_code': 99999,
            'ingredient_name': 'FICTIONOLOL',
            'strength': '2.5',
            'strength_unit': 'MG',
          },
        ],
      ),
    );
    final p = (await lookup.lookup('02345678'))!;
    expect(p.brandName, 'FICTIONOL');
    expect(p.onlyStrength, '2.5 mg');
    expect(
      requested.first.toString(),
      'https://health-products.canada.ca/api/drug/drugproduct/?din=02345678&type=json',
    );
    expect(requested.last.queryParameters['id'], '99999');
  });

  test('a single object instead of a list also works', () async {
    final lookup = HealthCanadaDinLookup(
      client: client(
        product: {
          'drug_code': 1,
          'drug_identification_number': '02345678',
          'brand_name': 'FICTIONOL',
        },
        ingredients: const [],
      ),
    );
    expect((await lookup.lookup('02345678'))!.ingredients, isEmpty);
  });

  test('unknown DIN, bad input, errors and slowness give no hint', () async {
    expect(
      await HealthCanadaDinLookup(
        client: client(product: const [], ingredients: const []),
      ).lookup('02345678'),
      isNull,
    );
    expect(await HealthCanadaDinLookup(client: client()).lookup('123'), isNull);
    expect(requested.where((u) => u.queryParameters['din'] == '123'), isEmpty);
    expect(
      await HealthCanadaDinLookup(client: client(status: 503))
          .lookup('02345678'),
      isNull,
    );
    expect(
      await HealthCanadaDinLookup(
        client: client(hang: true),
        timeout: const Duration(milliseconds: 50),
      ).lookup('02345678'),
      isNull,
    );
  });
}
