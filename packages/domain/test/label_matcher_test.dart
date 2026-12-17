import 'package:domain/domain.dart';
import 'package:test/test.dart';

// Fictional labels only: no real patients, pharmacies or prescription numbers.
void main() {
  group('label_exact strength traps (Appendix C)', () {
    BottleVerdict check(String ocr, String strength) =>
        LabelMatcher.labelExact(ocr, name: 'Amlodipine', strength: strength);

    test('25 mg never matches 2.5 mg, either way', () {
      expect(
        check('AMLODIPINE 25 MG', '2.5 mg'),
        BottleVerdict.differentStrength,
      );
      expect(
        check('AMLODIPINE 2.5 MG', '25 mg'),
        BottleVerdict.differentStrength,
      );
      expect(check('AMLODIPINE 2.5 MG', '2.5 mg'), BottleVerdict.match);
    });

    test('0.5 mg never matches 5 mg, either way', () {
      expect(
        check('Amlodipine 0.5mg', '5 mg'),
        BottleVerdict.differentStrength,
      );
      expect(
        check('Amlodipine 5mg', '0.5 mg'),
        BottleVerdict.differentStrength,
      );
      expect(check('Amlodipine .5 mg', '5 mg'), isNot(BottleVerdict.match));
    });

    test('mg never matches mcg; µg and ug equal mcg', () {
      expect(
        check('Amlodipine 25 mcg', '25 mg'),
        BottleVerdict.differentStrength,
      );
      expect(check('Amlodipine 25 µg', '25 mcg'), BottleVerdict.match);
      expect(check('Amlodipine 25 ug', '25 mcg'), BottleVerdict.match);
      expect(
        check('Amlodipine 25 mg', '25 mcg'),
        BottleVerdict.differentStrength,
      );
    });

    test('decimal comma, spacing and case normalize', () {
      expect(check('amlodipine 2,5 mg', '2.5 mg'), BottleVerdict.match);
      expect(check('AMLODIPINE 2.5MG', '2,5 mg'), BottleVerdict.match);
      expect(check('Amlodipine 2.50 Mg', '2.5 mg'), BottleVerdict.match);
    });

    test('strength printed only inside the directions is found', () {
      const label = 'AMLODIPINE\nTAKE ONE 5 MG TABLET ONCE DAILY';
      expect(check(label, '5 mg'), BottleVerdict.match);
    });

    test('name alone never matches when the strength is unreadable', () {
      expect(
        check('AMLODIPINE  TAKE ONE TABLET DAILY', '5 mg'),
        BottleVerdict.noMatch,
      );
    });
  });

  group('same name, different strengths', () {
    // Two items: Metformin 500 mg and Metformin 1000 mg.
    BottleVerdict check(String ocr, String strength) =>
        LabelMatcher.labelExact(ocr, name: 'Metformin', strength: strength);

    test('each bottle matches only its own item', () {
      const small = 'METFORMIN 500 MG  take 1 tablet twice daily';
      const big = 'METFORMIN 1000 MG  take 1 tablet twice daily';
      expect(check(small, '500 mg'), BottleVerdict.match);
      expect(check(small, '1000 mg'), BottleVerdict.differentStrength);
      expect(check(big, '1000 mg'), BottleVerdict.match);
      expect(check(big, '500 mg'), BottleVerdict.differentStrength);
    });

    test('100 mg is not found inside 1000 mg', () {
      expect(
        check('METFORMIN 1000 MG', '100 mg'),
        BottleVerdict.differentStrength,
      );
    });
  });

  group('names', () {
    test('brand or generic alias matches', () {
      expect(
        LabelMatcher.labelExact(
          'NORVASC 5 mg',
          name: 'Amlodipine',
          aliases: ['Norvasc'],
          strength: '5 mg',
        ),
        BottleVerdict.match,
      );
    });

    test('French and Turkish accents fold', () {
      expect(
        LabelMatcher.labelExact(
          'ACÉTAMINOPHÈNE 500 mg',
          name: 'Acetaminophen',
          aliases: ['Acétaminophène'],
          strength: '500 mg',
        ),
        BottleVerdict.match,
      );
      expect(
        LabelMatcher.labelExact(
          'İBUPROFEN 200 mg',
          name: 'Ibuprofen',
          strength: '200 mg',
        ),
        BottleVerdict.match,
      );
    });

    test('small OCR slips and split words are tolerated', () {
      for (final ocr in [
        'Metfonnin 500 mg',
        'Met formin 500 mg',
        'METFORMlN 500MG',
      ]) {
        expect(
          LabelMatcher.labelExact(ocr, name: 'Metformin', strength: '500 mg'),
          BottleVerdict.match,
          reason: ocr,
        );
      }
    });

    test('a different medication with the same strength does not match', () {
      expect(
        LabelMatcher.labelExact(
          'Metoprolol 50 mg',
          name: 'Metformin',
          strength: '50 mg',
        ),
        BottleVerdict.noMatch,
      );
      expect(
        LabelMatcher.labelExact(
          'Losartan 50 mg',
          name: 'Lisinopril',
          strength: '50 mg',
        ),
        BottleVerdict.noMatch,
      );
    });

    test('short names need an exact word', () {
      expect(
        LabelMatcher.labelExact('ASA 81 mg', name: 'ASA', strength: '81 mg'),
        BottleVerdict.match,
      );
      expect(
        LabelMatcher.labelExact('AXA 81 mg', name: 'ASA', strength: '81 mg'),
        BottleVerdict.noMatch,
      );
    });
  });

  group('tapped words (vitamins)', () {
    test('numeric tokens must be exact; others tolerate OCR noise', () {
      const tokens = ['Vitamin', 'D3', '1000 IU'];
      expect(
        LabelMatcher.tappedWords('VITAMIN D3 1000IU softgels', tokens),
        isTrue,
      );
      expect(LabelMatcher.tappedWords('Vitamln D 3  1000 IU', tokens), isTrue);
      expect(LabelMatcher.tappedWords('VITAMIN D3 10000 IU', tokens), isFalse);
      expect(LabelMatcher.tappedWords('VITAMIN D3 400 IU', tokens), isFalse);
      expect(LabelMatcher.tappedWords('VITAMIN D2 1000 IU', tokens), isFalse);
    });

    test('order and position do not matter', () {
      expect(
        LabelMatcher.tappedWords('1000 IU per softgel ... vitamin D3', [
          'Vitamin',
          'D3',
          '1000 IU',
        ]),
        isTrue,
      );
    });

    test('at least half of the non-numeric tokens, rounded up', () {
      const tokens = ['Omega', 'Fish', 'Oil', 'Lemon'];
      expect(LabelMatcher.tappedWords('OMEGA-3 FISH OIL', tokens), isTrue);
      expect(LabelMatcher.tappedWords('OMEGA blend', tokens), isFalse);
    });

    test('no tokens never matches', () {
      expect(LabelMatcher.tappedWords('anything', const []), isFalse);
      expect(LabelMatcher.tappedWords('anything', const ['  ']), isFalse);
    });
  });

  group('strengthsIn', () {
    test('reads every strength and nothing glued to another number', () {
      expect(
        LabelMatcher.strengthsIn(
          'HCTZ 12.5 mg / Losartan 50 mg, 0.5mg, 2,5 MG',
        ),
        {'12.5 mg', '50 mg', '0.5 mg', '2.5 mg'},
      );
      expect(LabelMatcher.strengthsIn('1000 IU, 500 UI, 25 mcg, 5 mL'), {
        '1000 iu',
        '500 iu',
        '25 mcg',
        '5 ml',
      });
      expect(LabelMatcher.strengthsIn('5 mgx'), isEmpty);
    });
  });

  group('stable frames', () {
    test('needs two agreeing frames by default; a change resets', () {
      final s = FrameStability<BottleVerdict>();
      expect(s.add(BottleVerdict.match), isNull);
      expect(s.add(BottleVerdict.noMatch), isNull);
      expect(s.add(BottleVerdict.match), isNull);
      expect(s.add(BottleVerdict.match), BottleVerdict.match);
    });

    test('three frames when configured', () {
      final s = FrameStability<BottleVerdict>(frames: 3);
      expect(s.add(BottleVerdict.match), isNull);
      expect(s.add(BottleVerdict.match), isNull);
      expect(s.add(BottleVerdict.match), BottleVerdict.match);
      s.reset();
      expect(s.add(BottleVerdict.match), isNull);
    });
  });

  group('token candidates', () {
    test('amounts stay whole; words in order without repeats', () {
      expect(
        LabelMatcher.tokenCandidates(
          'NATUREX Vitamin D3\n1000 IU per softgel\nVITAMIN D3 1000IU\n90 softgels',
        ),
        [
          'NATUREX',
          'Vitamin',
          'D3',
          '1000 IU',
          'per',
          'softgel',
          '90',
          'softgels',
        ],
      );
    });

    test('single characters and punctuation are left out', () {
      expect(LabelMatcher.tokenCandidates('B - 12 / * x'), ['12']);
    });

    test('tapped candidates match the same bottle again', () {
      const label = 'Omega-3 Fish Oil\n1,000 mg';
      final tokens = LabelMatcher.tokenCandidates(label);
      expect(tokens, ['Omega-3', 'Fish', 'Oil', '1,000 mg']);
      expect(LabelMatcher.tappedWords(label, tokens), isTrue);
      expect(
        LabelMatcher.tappedWords('Omega-3 Fish Oil 500 mg', tokens),
        isFalse,
      );
    });
  });
}
