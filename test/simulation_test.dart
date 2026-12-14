import 'package:flutter_test/flutter_test.dart';
import 'package:overmortal_cultivation_calculator/source.dart';
import 'package:overmortal_cultivation_calculator/simulation.dart';

NormalEntry daily(int amount, [int? days]) => NormalEntry(
      days: days,
      aura: 0,
      absorption: 0,
      bonus: 100,
      breaths: 0,
      stone: '無',
      quantities: [1, 0, 0, 0, 0],
      pillExp: [amount.toDouble(), 0, 0, 0, 0],
      owned: [false, false],
      stars: [0, 0],
      redExp: 0,
    );

void main() {
  final now = DateTime(2028, 2, 28, 23);
  AltarEntry fruit(int offset) => AltarEntry(1, '白', 0, 0, 0, false,
      eatDate: DateTime(2028, 2, 28 + offset));
  Forecast run(List<Entry> list, int need) => simulate(list, '真仙境', need, now);

  test('各階段只扣目前進度', () {
    expect(stageExp.length, 8);
    for (final realm in stageExp.keys) {
      final x = stageExp[realm]!;
      expect(remainingExp(realm, '前期', 100), x[1] + x[2]);
      expect(remainingExp(realm, '中期', 0), x[1] + x[2]);
      expect(remainingExp(realm, '後期', 100), 0);
    }
    expect(remainingExp('真仙境', '後期', 50), 2607708338);
  });
  test('持續收益、固定區段、零收益', () {
    expect(run([daily(10), daily(15)], 101).days, 5);
    expect(run([daily(50, 2), daily(10)], 120).days, 4);
    expect(run([daily(0)], 1).days, isNull);
    expect(run([daily(0)], 0).days, 0);
  });
  test('食用日跨閏日，同日合併，排除過去和達標之後', () {
    final a =
        run([daily(10), fruit(-1), fruit(0), fruit(0), fruit(3)], 1500000);
    expect(a.days, 1);
    expect(a.ignored, 1);
    expect(a.earned, 1920010);
    expect(run([daily(0), fruit(2)], 500000).days, 3);
    expect(run([daily(10), fruit(2)], 20).earned, 20);
    expect(run([daily(10), fruit(1)], 20).earned, 960020);
  });
}
