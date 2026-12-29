import 'costs.dart';
import '../source.dart';
import 'rewards.dart';

class FruitPlan extends Entry {
  final String? error;
  final Rewards rewards;
  final List<int> costs;
  final DateTime start;
  final int stock, souls;
  final AltarEntry initial;
  final bool claimed;
  final List<AltarEntry> meals;
  final DateTime complete;
  FruitPlan(
      {this.error,
      this.costs = const [],
      required this.rewards,
      required this.start,
      required this.stock,
      required this.souls,
      required this.initial,
      required this.claimed,
      required List<AltarEntry> events,
      required this.complete})
      : meals = List.unmodifiable(events),
        super(events.fold<int>(0, (v, e) => v + e.count), 0);
  FruitPlan forRealm(String realm) {
    try {
      return generate(
          initial, rewards, stock, souls, claimed, stageCosts(realm, initial));
    } on StateError catch (e) {
      return FruitPlan(
          error: e.message,
          rewards: rewards,
          start: start,
          stock: stock,
          souls: souls,
          initial: initial,
          claimed: claimed,
          events: const [],
          complete: start);
    }
  }

  @override
  String get grade => initial.grade;
  @override
  String get name => '萬妖果 · 自動排程';
  @override
  String get detail =>
      error ??
      [
        for (final e in meals)
          '${e.timeLabel}  ${e.grade} · ${e.cultivation}/${e.quality}/${e.surge} · ${e.count} 顆',
        '滿級後每週 ${rewards.afterMax.weeklyFruit} 顆',
      ].join('\n');

  // 僅供摘要顯示。模擬依各發放日逐次入帳。
  double weeklyExp(String realm) => AltarEntry(
          rewards.afterMax.weeklyFruit, '紅', 30, 30, 30, initial.maxRealm)
      .calculate(realm);
  String weeklyLabel(String realm) =>
      '滿級後每週 ＋${formatExp(weeklyExp(realm).round())} 修為';
  String get previewDetail => [
        for (final e in meals)
          '${e.timeLabel}  ${e.grade} · ${e.cultivation}/${e.quality}/${e.surge} · ${e.count} 顆',
        '週三 ${weekly(3, start).timeLabel} 起，每週 ${rewards.afterMax.wedFruit} 顆',
        if (rewards.rankFruit > 0)
          '週日結算 · 週一 ${weekly(7, start).timeLabel} 起，每週 ${rewards.rankFruit} 顆',
      ].join('\n');
  @override
  double calculate(String mainRealm) =>
      meals.fold<double>(0, (v, e) => v + e.calculate(mainRealm));
  AltarEntry weekly(int weekday, DateTime onOrAfter) {
    final first = rewardDate(complete, weekday);
    final date = first.isBefore(onOrAfter)
        ? rewardDate(onOrAfter, weekday, inclusive: true)
        : first;
    return AltarEntry(
        weekday == DateTime.wednesday
            ? rewards.afterMax.wedFruit
            : rewards.rankFruit,
        '紅',
        30,
        30,
        30,
        initial.maxRealm,
        minute: weekday == 3 ? 480 : 0,
        eatDate: weekday == 7 ? date.add(const Duration(days: 1)) : date);
  }
}

const amounts = [6, 6, 8, 10, 20, 0];
const colors = ['綠', '藍', '紫', '金', '紅', '紅'];
String targetLabel(int i) {
  final n = 5 * (i + 1);
  return '$n/$n/${i < 2 ? 0 : n}';
}

int firstStep(AltarEntry a) {
  for (int i = 0; i < 5; i++) {
    final n = (i + 1) * 5;
    if (a.cultivation <= n && a.quality <= n && a.surge <= (i < 2 ? 0 : n))
      return i;
  }
  return 5;
}

FruitPlan generate(AltarEntry initial, Rewards rewards, int stock, int souls,
    bool claimed, List<int> costs) {
  final alreadyMax =
      initial.cultivation == 30 && initial.quality == 30 && initial.surge == 30;
  final c = RewardCalendar(
      initial.eatDate, alreadyMax ? rewards.afterMax : rewards, claimed);
  int spent = costs.take(firstStep(initial)).fold<int>(0, (v, e) => v + e),
      consumed = 0;
  final events = <AltarEntry>[];
  final first = firstStep(initial);
  var date = c.start;
  for (int i = first; i < 6; i++) {
    spent += costs[i];
    final level = (i + 1) * 5;
    int amount = amounts[i];
    date = c.ready(consumed + amount - stock, spent - souls);
    final readyNow =
        date == c.start && stock >= consumed + amount && souls >= spent;
    if (i == 5) {
      amount = stock + c.fruits(date) - consumed;
      // 週日已有滿級庫存可先吃，排名果必須等到週一零點。
      if (readyNow &&
          date.weekday == 7 &&
          stock > consumed &&
          c.fruits(date) > 0) {
        events.add(AltarEntry(
            stock - consumed, '紅', 30, 30, 30, initial.maxRealm,
            eatDate: date));
        consumed = stock;
        amount = c.fruits(date);
      }
    }
    if (amount > 0) {
      final pending = !readyNow || stock < consumed + amount;
      final midnight = pending && date.weekday == 7;
      final meal = AltarEntry(
          amount, colors[i], level, level, i < 2 ? 0 : level, initial.maxRealm,
          minute: !pending
              ? null
              : midnight
                  ? 0
                  : 480,
          eatDate: midnight ? date.add(const Duration(days: 1)) : date);
      if (meal.error != null) throw StateError(meal.error!);
      events.add(meal);
      consumed += amount;
    }
  }
  return FruitPlan(
      rewards: rewards,
      start: c.start,
      stock: stock,
      souls: souls,
      initial: initial,
      claimed: claimed,
      events: events,
      complete: date,
      costs: List.unmodifiable(costs));
}
