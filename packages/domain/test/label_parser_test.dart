import 'package:domain/domain.dart';
import 'package:test/test.dart';

// Fictional labels only (no real prescriptions or people).
void main() {
  group('whole labels', () {
    test('English pharmacy label', () {
      final d = LabelParser.parse('''
PHARMACIE EXEMPLE  555-0100
Rx 1234567   DIN 02345678
FICTIONOL 2.5 MG TABLET
TAKE 1 TABLET TWICE DAILY
WITH FOOD
Qty: 60   Refills: 2
''');
      expect(d.name, 'Fictionol');
      expect(d.strength, '2.5 mg');
      expect(d.din, '02345678');
      expect(
        d.directions,
        'TAKE 1 TABLET TWICE DAILY WITH FOOD Qty: 60   Refills: 2',
      );
      expect(d.timing, const ParsedTiming(timesPerDay: 2));
      expect(d.quantity, 1);
    });

    test('Turkish box', () {
      final d = LabelParser.parse('''
Fiktiyomab 500 mg
30 film tablet
Günde 2 kez 1 tablet alınız.
''');
      expect(d.name, 'Fiktiyomab');
      expect(d.strength, '500 mg');
      expect(d.timing, const ParsedTiming(timesPerDay: 2));
      expect(d.quantity, 1);
    });

    test('French directions and NIP', () {
      final d = LabelParser.parse('''
NIP: 02345679
APO-FICTIVE 10 mg
Prendre 2 comprimés trois fois par jour
''');
      expect(d.din, '02345679');
      expect(d.name, 'Apo-Fictive');
      expect(d.timing, const ParsedTiming(timesPerDay: 3));
      expect(d.quantity, 2);
    });

    test('nothing readable gives an empty draft', () {
      final d = LabelParser.parse('blurry\n???');
      expect(d.name, isNull);
      expect(d.strength, isNull);
      expect(d.din, isNull);
      expect(d.directions, isNull);
      expect(d.timing, isNull);
    });
  });

  group('strength', () {
    test('two different strengths are not guessed between', () {
      final d = LabelParser.parse('Fictionol 500 mg\nalso 1000 mg');
      expect(d.strength, isNull);
      expect(d.name, isNull);
    });

    test('the same strength written twice is fine', () {
      final d = LabelParser.parse('Fictionol 2,5 mg\n2.5mg tablets');
      expect(d.strength, '2.5 mg');
    });

    test('25 mg is never read as 2.5 mg, mcg never as mg', () {
      expect(LabelParser.parse('Fictionol 25 mg').strength, '25 mg');
      expect(LabelParser.parse('Fictionol 50 mcg').strength, '50 mcg');
      expect(LabelParser.parse('Vitamin D 1000 UI').strength, '1000 iu');
    });

    test('a too-short name stays unknown', () {
      expect(LabelParser.parse('10 mg tablet').name, isNull);
    });
  });

  group('timing', () {
    ParsedTiming? t(String s) => LabelParser.timing(s);

    test('times per day in three languages', () {
      expect(
        t('Take one tablet once a day'),
        const ParsedTiming(timesPerDay: 1),
      );
      expect(t('take 1 three times daily'), const ParsedTiming(timesPerDay: 3));
      expect(t('BID'), const ParsedTiming(timesPerDay: 2));
      expect(t('une fois par jour'), const ParsedTiming(timesPerDay: 1));
      expect(t('günde üç defa'), const ParsedTiming(timesPerDay: 3));
      expect(t('Günde bir kez'), const ParsedTiming(timesPerDay: 1));
      expect(t('Take at bedtime'), const ParsedTiming(timesPerDay: 1));
      expect(t('yatmadan önce 1 tablet'), const ParsedTiming(timesPerDay: 1));
    });

    test('every N hours', () {
      expect(t('Take 1 every 8 hours'), const ParsedTiming(everyNHours: 8));
      expect(t('toutes les 6 heures'), const ParsedTiming(everyNHours: 6));
      expect(t('her 12 saatte bir'), const ParsedTiming(everyNHours: 12));
    });

    test('as needed wins over a gap, in three languages', () {
      expect(
        t('Take 1 every 4 hours as needed for pain'),
        const ParsedTiming(asNeeded: true),
      );
      expect(t('PRN'), const ParsedTiming(asNeeded: true));
      expect(t('au besoin'), const ParsedTiming(asNeeded: true));
      expect(
        t('Ağrı olduğunda gerektiğinde'),
        const ParsedTiming(asNeeded: true),
      );
    });

    test('unclear or contradictory stays unknown', () {
      expect(t('Use as directed'), isNull);
      expect(t('Take twice daily or three times daily'), isNull);
      expect(t('twice daily as needed'), isNull);
    });
  });

  test('quantity is only read when clear', () {
    expect(LabelParser.quantity('Take two capsules daily'), 2);
    expect(LabelParser.quantity('Take 1 or 2 tablets'), isNull);
    expect(LabelParser.quantity('Use as directed'), isNull);
  });
}
