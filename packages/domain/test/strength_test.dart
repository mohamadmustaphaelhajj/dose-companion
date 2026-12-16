// Ported from the pilot's strength-key checks (AgreementChecks, LabelDraftChecks)
// plus the spec 8.1 traps. A leading-dot amount (".5 mg") is rejected: a
// lost leading digit ("2.5" read as ".5") must never become a value.
import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  group('normalizes', () {
    final cases = {
      '2.5 mg': '2.5 mg',
      '2.50 MG': '2.5 mg',
      '2,5 mg': '2.5 mg',
      '2.5mg': '2.5 mg',
      '500.0 mg': '500 mg',
      '25 µg': '25 mcg',
      '25 μg': '25 mcg',
      '25 ug': '25 mcg',
      '1000 IU': '1000 iu',
      '0.5 mg': '0.5 mg',
      '007 mg': '7 mg',
    };
    cases.forEach((input, expected) {
      test(
        '"$input" -> "$expected"',
        () => expect(Strength.key(input), expected),
      );
    });
  });

  group('rejects (unknown, never guessed)', () {
    for (final bad in [
      '0 mg',
      '-2.5 mg',
      '2.5/25 mg',
      '5 mg/ml',
      '5 mg + 1 mg',
      'five mg',
      '900',
      '2.5 mg daily',
      '2,500 mg',
      '1,250 mg',
      '',
      '50Omg',
    ]) {
      test('"$bad"', () => expect(Strength.key(bad), isEmpty));
    }
  });

  group('exact-match traps', () {
    test(
      '25 mg never matches 2.5 mg',
      () => expect(Strength.same('25 mg', '2.5 mg'), isFalse),
    );
    test(
      '0.5 mg never matches 5 mg',
      () => expect(Strength.same('0.5 mg', '5 mg'), isFalse),
    );
    test(
      'mg never matches mcg',
      () => expect(Strength.same('25 mg', '25 mcg'), isFalse),
    );
    test(
      'no unit conversion (1 g vs 1000 mg)',
      () => expect(Strength.same('1 g', '1000 mg'), isFalse),
    );
    test(
      'no unit conversion (0.0025 g vs 2.5 mg)',
      () => expect(Strength.same('0.0025 g', '2.5 mg'), isFalse),
    );
    test(
      'mcg and µg are equal',
      () => expect(Strength.same('10 mcg', '10 µg'), isTrue),
    );
    test(
      'formatting differences agree',
      () => expect(Strength.same('2,50mg', '2.5 MG'), isTrue),
    );
    test(
      'unknown never matches unknown',
      () => expect(Strength.same('', ''), isFalse),
    );
  });
}
