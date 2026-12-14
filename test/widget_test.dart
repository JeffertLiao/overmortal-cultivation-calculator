import 'dart:ui' show Size;
import 'package:overmortal_cultivation_calculator/simulation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overmortal_cultivation_calculator/main.dart';
import 'package:overmortal_cultivation_calculator/source.dart';
import 'package:overmortal_cultivation_calculator/art.dart';

void main() {
  test('境界簡稱只影響顯示', () {
    for (final r in stageExp.keys) {
      expect(realmLabel(r), r.substring(0, r.length - 1));
      for (final e in targetNames(r).entries) {
        expect(realmLabel(e.value), isNot(contains('境')));
        expect(realmLabel(goalHint(r, e.key)), isNot(contains('境')));
      }
    }
    expect(realmLabel('半步金仙'), '半步金仙');
    expect(realmLabel('主修境界'), '主修境界');
  });
  final white = AltarEntry(1, '白', 0, 0, 0, false);
  test('主修連動、位面加成及靈湧保底', () {
    for (final r in stageExp.keys) {
      expect(white.calculate(r), greaterThan(0));
    }
    expect(white.perFruit('真仙境'), closeTo(960000, 0.001));
    expect(white.perFruit('金仙境'), closeTo(2172000, 0.001));
    expect(white.multiplier, 1.0);
    expect(white.calculate('真仙境'), white.perFruit('真仙境'));
    final boosted = AltarEntry(2, '白', 0, 0, 0, true);
    expect(
        boosted.calculate('真仙境'), closeTo(white.calculate('真仙境') * 3, 0.001));
    expect(totalExperience([const Entry(1, 10), white, boosted], '真仙境'),
        (10 + white.calculate('真仙境') * 4).round());
  });
  test('屬性解鎖與日期', () {
    final blue =
        AltarEntry(10, '藍', 6, 6, 0, false, eatDate: DateTime(2028, 2, 29, 12));
    expect(blue.error, isNull);
    expect(blue.detail, contains('2028/02/29'));
    expect(blue.eatDate.hour, 0);
    expect(blue.multiplier, 1);
    expect(AltarEntry(1, '紫', 11, 11, 0, false).error, isNotNull);
    expect(AltarEntry(1, '紫', 11, 11, 11, false).multiplier, greaterThan(1));
    expect([
      for (final g in grades.keys) AltarEntry(1, g, 0, 0, 0, false).unlocked
    ], [
      1,
      2,
      2,
      3,
      3,
      3
    ]);
  });
  test('六色上下界及數量', () {
    expect(AltarEntry(0, '白', 0, 0, 0, false).error, isNotNull);
    for (final pair in grades.keys.indexed) {
      final low = pair.$1 == 0 ? 0 : (pair.$1 - 1) * 5 + 1;
      final high = (pair.$1 + 1) * 5;
      AltarEntry sample(int n) => AltarEntry(1, pair.$2, n, n, n, false);
      expect(sample(low - 1).error, isNotNull);
      expect(sample(high + 1).error, isNotNull);
      for (int n = low; n <= high; n++) {
        expect(sample(n).calculate('真仙境'), greaterThan(0));
      }
    }
  });
  testWidgets('新增化靈台直接使用主修', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CalculatorApp());
    await tester.pumpAndSettle();
    Future<void> tap(String text) async {
      final f = find.text(text).first;
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap('新增');
    await tap('化靈台');
    expect(find.text('主修 · 真仙'), findsOneWidget);
    await tap('加入清單');
    await tap('計算');
    expect(find.text(formatExp(white.calculate('真仙境').round())), findsWidgets);
  });
}
