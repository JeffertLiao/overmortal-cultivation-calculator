import 'package:flutter_test/flutter_test.dart';
import 'package:overmortal_cultivation_calculator/simulation.dart';

void main() {
  test('返墟不支援大成，其餘大成要求次修前一境界中期', () {
    expect(targetNames('返墟境').containsKey(Goal.mastery), isFalse);
    expect(() => requiredStages('返墟境', Goal.mastery), throwsArgumentError);
    final ranks = stageExp.keys.toList();
    for (int i = 1; i < ranks.length; i++) {
      final main = ranks[i], sub = ranks[i - 1];
      expect(targetNames(main)[Goal.mastery], '${main}大成');
      expect(deficits(Goal.mastery, [main, sub], ['後期', '前期'], [100, 0]),
          [0, stageExp[sub]!.first]);
      expect(
          deficits(Goal.mastery, [main, sub], ['後期', '中期'], [100, 0]), [0, 0]);
      expect(deficits(Goal.mastery, [main, main], ['後期', '前期'], [0, 0]),
          [stageExp[main]!.last, 0]);
    }
  });

  test('真仙大成跨階段補足至渡劫中期', () {
    expect(deficits(Goal.mastery, ['真仙境', '大乘境'], ['後期', '後期'], [100, 0]),
        [0, 915460544 + 1119067845]);
  });

  test('返墟最高半步，完美需次修進入中期', () {
    expect(targetNames('返墟境').values.toList(), ['返墟境圓滿', '完美返墟境', '半步合體']);
    expect(() => requiredStages('返墟境', Goal.triple), throwsArgumentError);
    for (final percent in [0.0, 50.0, 100.0]) {
      expect(
          deficits(Goal.perfect, ['返墟境', '返墟境'], ['後期', '前期'], [100, percent]),
          [0, (68014736 * (1 - percent / 100)).round()]);
    }
    expect(
        deficits(Goal.perfect, ['返墟境', '返墟境'], ['後期', '中期'], [100, 0]), [0, 0]);
  });

  test('完美只需進入同境界，跨境界需補完中間各期', () {
    expect(
        deficits(Goal.perfect, ['真仙境', '真仙境'], ['後期', '前期'], [100, 0]), [0, 0]);
    expect(deficits(Goal.perfect, ['真仙境', '渡劫境'], ['後期', '後期'], [100, 0]),
        [0, 1795072703]);
    expect(deficits(Goal.perfect, ['真仙境', '大乘境'], ['後期', '後期'], [100, 100]),
        [0, 1119067845 + 1430384211 + 1795072703]);
    expect(deficits(Goal.perfect, ['真仙境', '真仙境'], ['後期', '後期'], [0, 100]),
        [5215416675, 0]);
  });

  test('半步、準分別只計兩修和三修', () {
    for (final r in stageExp.keys) {
      final last = stageExp[r]!.last;
      final stages = ['後期', '後期', '後期'];
      final ranks = [r, r, r];
      expect(deficits(Goal.half, ranks, stages, [0, 0, 0]), [last, last]);
      if (r != '返墟境') {
        expect(
            deficits(Goal.triple, ranks, stages, [100, 0, 0]), [0, last, last]);
      }
    }
  });
}
