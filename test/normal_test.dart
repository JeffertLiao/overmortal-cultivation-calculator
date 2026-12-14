import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:overmortal_cultivation_calculator/main.dart';
import 'package:overmortal_cultivation_calculator/normal/normal_data.dart';
import 'package:overmortal_cultivation_calculator/source.dart';

void main() {
  final entry = NormalEntry(
      days: 2,
      aura: 200,
      absorption: 50,
      bonus: 150,
      breaths: 2,
      stone: '紅',
      redExp: 1000,
      quantities: [1, 2, 3, 4, 5],
      pillExp: [10, 20, 30, 40, 50],
      owned: [true, true],
      stars: [0, 0]);

  test('五項收益、跨境界與清單加總', () {
    expect(NormalData.yields.first, [1.96, 2.25, 2.54, 2.92, 3.30, 4.56]);
    expect(NormalData.yields.last, [1.48, 1.71, 1.86, 2.18, 2.39, 3.12]);
    expect(entry.speed, 100);
    expect(entry.meditation, 1080000);
    expect(entry.breathing('真仙境'), closeTo(264354.6, 1e-6));
    expect(entry.breathing('返墟境'), entry.breathing('返虛境'));
    expect(entry.pills, 550);
    expect(entry.crystal, closeTo(302400, 1e-6));
    expect(entry.relics, closeTo(3440, 1e-6));
    expect(entry.daily('真仙境'), closeTo(1650744.6, 1e-6));
    expect(totalExperience([entry, const Entry(1, 10)], '真仙境'), 3301499);
  });

  testWidgets('一般修為加入清單後可編輯', (tester) async {
    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const CalculatorApp());
    await tester.pumpAndSettle();
    Future<void> tap(String t) async {
      final f = find.text(t).first;
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap('新增');
    await tap('一般修為');
    String input(String key) =>
        tester.widget<TextField>(find.byKey(ValueKey(key))).controller!.text;
    expect(input('days'), isEmpty);
    expect(input('bonus'), '100');
    for (final key in [
      'aura',
      'rate',
      'times',
      'red',
      for (int i = 0; i < 5; i++) ...['q$i', 'e$i']
    ]) {
      expect(double.parse(input(key)), 0);
    }
    await tester.enterText(find.byKey(const ValueKey('aura')), '200');
    await tester.enterText(find.byKey(const ValueKey('rate')), '50');
    await tester.pumpAndSettle();
    expect(find.text('每日 1,080,000'), findsOneWidget);
    await tap('加入清單');
    expect(find.text('需要計算'), findsOneWidget);
    await tap('計算');
    expect(find.textContaining('預計達標日期'), findsOneWidget);
    await tap('一般修為');
    expect(find.text('編輯一般修為'), findsOneWidget);
    expect(find.text('每日 1,080,000'), findsOneWidget);
  });
}
