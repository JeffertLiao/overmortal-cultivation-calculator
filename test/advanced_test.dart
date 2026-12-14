import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/normal/calculator.dart';
import '../lib/normal/page.dart';
import '../lib/main.dart';
import '../lib/simulation.dart';
import '../lib/source.dart';

void main() {
  test('跨修煉階段、跨大境界與各修別獨立', () {
    final a = stageExp['返墟境']!;
    expect(remainingExp('返墟境', '前期', 200), a[1] + a[2] - a[0]);
    expect(deficits(Goal.half, ['合體境', '返墟境'], ['後期', '後期'], [1000, 150]),
        [0, stageExp['合體境']!.reduce((a, b) => a + b) - a.last ~/ 2]);
    expect(
        deficits(Goal.triple, ['合體境', '返墟境', '返墟境'], ['後期', '後期', '後期'],
            [1000, 1000, 100]),
        [0, 0, stageExp['合體境']!.reduce((a, b) => a + b)]);
    expect(progressLabel(progressExp('大羅境', '後期', 1000)), contains('溢出'));
  });
  const furnace = Enhancement(
      enabled: true,
      tier: 3,
      useAdd: true,
      add: 6.75,
      useFactor: true,
      factor: 1.18);
  const seal = Enhancement(
      enabled: true,
      tier: 3,
      useAdd: true,
      add: 4.5,
      useFactor: true,
      factor: 1.15);
  final m = NormalEntry(
      days: null,
      aura: 100,
      absorption: 100,
      bonus: 100,
      breaths: 0,
      stone: '紅',
      redExp: 0,
      quantities: List.filled(5, 0),
      pillExp: List.filled(5, 0),
      owned: [false, false],
      stars: [0, 0],
      furnace: furnace,
      seal: seal);
  test('五星收益、每日合計及模擬', () {
    expect(m.furnaceExp, closeTo(328212, 1e-6));
    expect(m.crystal, closeTo(589329, 1e-6));
    expect(m.daily('真仙境'), closeTo(1997541, 1e-6));
    expect(simulate([m], '真仙境', 1997541, DateTime(2026)).days, 1);
    expect(seal.stoneRate('無'), 0);
    for (int i = 0; i < 5; i++) {
      final e = Enhancement(enabled: true, tier: i);
      expect(e.furnaceRate, [0.07, 0.11, 0.15, 0.19, 0.20][i]);
      expect(e.stoneRate('白'),
          closeTo([0.117, 0.126, 0.136, 0.146, 0.15][i], 1e-9));
    }
  });
  testWidgets('編輯頁帶入兩項鍛靈且可關閉', (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(home: NormalPage(realm: '真仙境', old: m)));
    await t.pumpAndSettle();
    expect(find.text('每日 1,997,541'), findsOneWidget);
    for (final label in ['啟用紫闕合道爐', '啟用納靈印']) {
      final f = find.text(label);
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }
    expect(find.text('每日 1,382,400'), findsOneWidget);
  });
  testWidgets('主次三修支援1000%', (t) async {
    await t.pumpWidget(const CalculatorApp());
    await t.pumpAndSettle();
    for (final name in paths) {
      final f = find.byKey(ValueKey(name));
      await t.enterText(f, '1000');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(t.widget<TextField>(f).controller!.text, '1000');
    }
    expect(find.textContaining('折算後'), findsNWidgets(3));
  });
}
