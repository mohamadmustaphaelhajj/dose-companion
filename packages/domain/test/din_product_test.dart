import 'package:domain/domain.dart';
import 'package:test/test.dart';

// Fictional products; the shapes follow Health Canada's DPD responses.
void main() {
  const single = DinProduct(
    din: '02345678',
    brandName: 'FICTIONOL',
    ingredients: [
      DinIngredient(name: 'FICTIONOLOL MALEATE', strength: '2.5', unit: 'MG'),
    ],
  );

  test('the label strength is checked against the listed one', () {
    expect(single.mismatches('2.5 mg'), isFalse);
    expect(single.mismatches('2,5 MG'), isFalse);
    expect(single.mismatches('25 mg'), isTrue);
    expect(single.mismatches('2.5 mcg'), isTrue);
  });

  test('unknown on either side is never a mismatch', () {
    expect(single.mismatches(null), isFalse);
    expect(single.mismatches('one tablet'), isFalse);
    const odd = DinProduct(
      din: '1',
      brandName: 'X',
      ingredients: [DinIngredient(name: 'X', strength: '5', unit: '%')],
    );
    expect(odd.strengthKeys, {'5 %'});
    const none = DinProduct(din: '1', brandName: 'X');
    expect(none.mismatches('5 mg'), isFalse);
  });

  test('one strength is suggested; a combination suggests none', () {
    expect(single.onlyStrength, '2.5 mg');
    const combo = DinProduct(
      din: '02000000',
      brandName: 'EXAMPLO-HCT',
      ingredients: [
        DinIngredient(name: 'EXAMPLOSARTAN', strength: '50', unit: 'MG'),
        DinIngredient(name: 'HYDROFICTIAZIDE', strength: '12.5', unit: 'MG'),
      ],
    );
    expect(combo.onlyStrength, isNull);
    expect(combo.mismatches('12.5 mg'), isFalse);
    expect(combo.mismatches('25 mg'), isTrue);
  });

  test('UNIT reads as IU; names are title-cased without repeats', () {
    const vit = DinProduct(
      din: '1',
      brandName: 'VITAMIN D',
      ingredients: [
        DinIngredient(name: 'VITAMIN D', strength: '1000', unit: 'UNIT'),
      ],
    );
    expect(vit.onlyStrength, '1000 iu');
    expect(vit.names, ['Vitamin D']);
    expect(single.names, ['Fictionol', 'Fictionolol Maleate']);
  });
}
