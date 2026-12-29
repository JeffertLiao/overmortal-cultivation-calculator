import 'game_clock.dart';
import 'boat.dart';
import 'dart:collection';
import 'source.dart';
import 'myriad_demon_fruit/plan.dart';

// 每一欄都是完成該階段所需經驗，不含基礎吸收率。
const stageExp = <String, List<int>>{
  '化神境': [12326300, 26155400, 61792200],
  '返墟境': [68014736, 142093920, 307715027],
  '合體境': [186813569, 263951236, 304450551],
  '大乘境': [469855611, 690774727, 915460544],
  '渡劫境': [1119067845, 1430384211, 1795072703],
  '真仙境': [2923599210, 3856472371, 5215416675],
  '金仙境': [8427284627, 9849448919, 12813035158],
  '太乙境': [19860204495, 25818265843, 34854658889],
  '大羅境': [43727627770, 76523348599, 100354905734],
};

// 各修別以同一條累積經驗軸計算，跨期或跨境界都不捨棄餘量。
int progressExp(String realm, String stage, double percent) {
  final key = realm.replaceAll('返虛', '返墟');
  final i = phases.indexOf(stage);
  return threshold(key, i) +
      (stageExp[key]![i] * percent.clamp(0, 1000) / 100).floor();
}

String progressLabel(int exp) {
  for (final row in stageExp.entries) {
    for (int i = 0; i < phases.length; i++) {
      final cost = row.value[i];
      if (exp < cost) {
        final pct = (exp * 10000 ~/ cost) / 100;
        return '${row.key}${phases[i]} ${pct.toStringAsFixed(2)}%';
      }
      exp -= cost;
    }
  }
  return exp == 0 ? '大羅圓滿' : '大羅圓滿，另溢出 $exp 經驗';
}

int remainingExp(String realm, String stage, double percent) {
  final gap = threshold(realm.replaceAll('返虛', '返墟'), 3) -
      progressExp(realm, stage, percent);
  return gap > 0 ? gap : 0;
}

enum Goal { full, mastery, perfect, half, triple }

String previousRealm(String realm) {
  final ranks = stageExp.keys.toList();
  final i = ranks.indexOf(realm);
  if (i <= 0) throw ArgumentError('前一境界不在支援範圍');
  return ranks[i - 1];
}

Map<Goal, String> targetNames(String realm) {
  final ranks = stageExp.keys.toList();
  final i = ranks.indexOf(realm);
  if (i < 0) throw ArgumentError.value(realm);
  final next = i + 1 < ranks.length ? ranks[i + 1].replaceFirst('境', '') : '';
  return {
    Goal.full: '${realm}圓滿',
    Goal.mastery: '${realm}大成',
    Goal.perfect: '完美${realm}',
    if (realm != '化神境') Goal.half: next.isEmpty ? '${realm}極顛' : '半步$next',
    if (realm != '化神境' && realm != '返墟境')
      Goal.triple: next.isEmpty ? '無上${realm}' : '準$next',
  };
}

const paths = ['主修', '次修', '三修'];
const phases = ['前期', '中期', '後期'];

// 回傳每一修的目標階段，3 表示後期修滿，0 表示剛進前期。
List<int> requiredStages(String realm, Goal goal) {
  if (!targetNames(realm).containsKey(goal)) {
    throw ArgumentError('此境界不支援該目標');
  }
  return switch (goal) {
    Goal.full => [3],
    // 化神大成預設次修已達元嬰後期，不模擬元嬰經驗。
    Goal.mastery => realm == '化神境' ? [3] : [3, realm == '返墟境' ? 2 : 1],
    Goal.perfect => [3, perfectPhase(realm)],
    Goal.half => [3, 3],
    Goal.triple => [3, 3, 3],
  };
}

int perfectPhase(String realm) => realm == '化神境' || realm == '返墟境' ? 1 : 0;

String goalHint(String realm, Goal goal) => switch (goal) {
      Goal.full => '主修圓滿',
      Goal.mastery => realm == '化神境'
          ? '主修圓滿，次修預設已達元嬰後期，不另計天數'
          : '主修圓滿，次修抵達${previousRealm(realm)}${phases[requiredStages(realm, goal)[1]]}',
      Goal.perfect => '主修圓滿，次修抵達${realm}${phases[perfectPhase(realm)]}',
      Goal.half => '主修、次修皆達${realm}圓滿',
      Goal.triple => '主修、次修、三修皆達${realm}圓滿',
    };

int threshold(String realm, int phase) {
  int exp = 0;
  for (final row in stageExp.entries) {
    if (row.key == realm) {
      return exp + row.value.take(phase).fold<int>(0, (a, b) => a + b);
    }
    exp += row.value.fold<int>(0, (a, b) => a + b);
  }
  throw ArgumentError.value(realm);
}

// 分別扣除各修已有進度，超出門檻的部分不可轉給另一修。
List<int> deficits(Goal goal, List<String> realms, List<String> stages,
    List<double> percentages) {
  final limits = requiredStages(realms.first, goal);
  return List.generate(limits.length, (i) {
    final current = progressExp(realms[i], stages[i], percentages[i]);
    final targetRealm = goal == Goal.mastery && i == 1
        ? previousRealm(realms.first)
        : realms.first;
    final gap = threshold(targetRealm, limits[i]) - current;
    return gap > 0 ? gap : 0;
  });
}

String scheduleDate(DateTime start, int offset) {
  if (offset > 2900000) return '第 ${offset + 1} 天';
  return start
      .add(Duration(days: offset))
      .toIso8601String()
      .split('T')
      .first
      .replaceAll('-', '/');
}

class Forecast {
  final List<String> changes;
  final int? deadline;
  final int afterDeadline;
  final double plannedTotal;
  final Map<int, DailyStats> stats;
  final Map<int, String> schedule;
  int get shortfall => days == null ? (need - earned).ceil() : 0;
  final int? days;
  final double earned;
  final int need;
  final double recurring;
  final int ignored;
  final DateTime start;
  final int? minutes;
  String get waitLabel {
    if (minutes == null) return '—';
    final h = (minutes! + 59) ~/ 60;
    return h >= 24 ? '${h ~/ 24} 天 ${h % 24} 小時' : '$h 小時';
  }

  String? get arrival => minutes == null || minutes! > 2900000 * 1440
      ? null
      : stamp(start.add(Duration(minutes: minutes!)));
  const Forecast(this.days, this.earned, this.need, this.recurring,
      this.ignored, this.start,
      {this.minutes,
      this.stats = const {},
      this.deadline,
      this.afterDeadline = 0,
      this.plannedTotal = 0,
      this.changes = const [],
      this.schedule = const {}});
}

DateTime calendarDate(DateTime d) => DateTime.utc(d.year, d.month, d.day);

Forecast simulate(
    List<Entry> items, String realm, List<int> gaps, DateTime start,
    {Goal goal = Goal.full, bool usedToday = true}) {
  final need = gaps.reduce((a, b) => a + b);
  final today = gameDay(start);
  final base = resetAt(start);
  final initial = gameFraction(start);
  double elapsed = initial;
  double nextReset = usedToday ? 1 : initial;
  double when(AltarEntry a) =>
      (calendarDate(a.eatDate).difference(today).inDays * 1440 +
          (a.minute ?? 480) -
          480) /
      1440;
  final fruit = SplayTreeMap<double, double>();
  final stats = <int, DailyStats>{};
  final config = items
      .whereType<NormalEntry>()
      .map((e) => e.boat)
      .whereType<BoatConfig>()
      .firstOrNull;
  final boat = config == null || costsFor(realm).isEmpty
      ? null
      : BoatState(config, realm);
  final fixedIds = <int>[];
  final fixed = <NormalEntry>[];
  double recurring = 0;
  int ignored = 0, afterDeadline = 0, duration = 0;
  double planned = 0;
  final schedule = <int, String>{};
  final ongoing = <int>[];
  for (final (index, item) in items.indexed) {
    if (item is! NormalEntry) continue;
    if (item.recurring) {
      ongoing.add(index);
    } else {
      final first =
          duration == 0 ? stamp(wall(start)) : atDay(base, duration.toDouble());
      duration += item.count;
      final last = atDay(base, duration.toDouble());
      schedule[index] = '$first ～ $last';

      fixedIds.add(index);
      fixed.add(item);
    }
  }
  final deadline = ongoing.isEmpty && duration > 0 ? duration : null;
  for (final index in ongoing) {
    schedule[index] =
        '${duration == 0 ? stamp(wall(start)) : atDay(base, duration.toDouble())} 起';
  }
  final weekly = <double, double>{};
  final unclaimed = <AltarEntry>{};
  final meals = items.whereType<AltarEntry>().toList();
  for (final plan in items.whereType<FruitPlan>()) {
    meals.addAll(plan.meals);
    if (!plan.claimed && plan.start == today) unclaimed.addAll(plan.meals);
    for (final weekday in [DateTime.wednesday, DateTime.sunday]) {
      final entry = plan.weekly(weekday, today);
      if (entry.count == 0) continue;
      var day = when(entry);
      if (day < initial) day += 7;
      if (deadline != null && day >= deadline) continue;
      final value = entry.calculate(realm);
      weekly[day] = (weekly[day] ?? 0) + value;
      fruit[day] = (fruit[day] ?? 0) + value;
      if (deadline != null) planned += value * (((deadline - day) / 7).ceil());
    }
  }
  for (final item in meals) {
    var day = when(item);
    if (day < initial) {
      if ((item.minute == null && day == 0) || unclaimed.contains(item)) {
        day = initial;
      } else {
        ignored++;
        continue;
      }
    }
    if (deadline != null && day >= deadline) {
      afterDeadline++;
      continue;
    }
    final value = item.calculate(realm);
    fruit[day] = (fruit[day] ?? 0.0) + value;
    planned += value;
  }
  final left = gaps.map((g) => g.toDouble()).toList();
  final full = threshold(realm, 3);
  final mid = full - threshold(realm, 1);
  final late = full - threshold(realm, 2);
  final perfect = full - threshold(realm, perfectPhase(realm));
  final changes = <String>[];
  final repeat = ongoing.map((i) => items[i] as NormalEntry).toList();
  int? reached = need == 0 ? 0 : null;
  int? minutes = need == 0 ? 0 : null;
  int index = 0;
  int? end = fixed.isEmpty ? null : fixed.first.count;
  List<NormalEntry> previous = const [];
  String last = '';
  int active(int from) => left.indexWhere((g) => g > 0, from);
  void credit(double amount, int from) {
    for (int i = from; i < left.length && amount > 0; i++) {
      final used = amount.clamp(0, left[i]).toDouble();
      left[i] -= used;
      amount -= used;
      if (left[i] < 0.00001) left[i] = 0;
    }
  }

  // 經驗可先超過當期上限，已突破的階段則不可倒退。
  int phase =
      items.whereType<NormalEntry>().firstOrNull?.absorptionSettings.phase ?? 0;
  // 按突破、換方案、食用日分段，保留未用完的當日時間。
  while (true) {
    // 同一時刻的果子先入帳，再按新的主修階段計算當日重置。
    if (fruit.isNotEmpty && fruit.firstKey()! <= elapsed + 1e-10) {
      final key = fruit.firstKey()!;
      credit(fruit.remove(key)!, 0);
      final w = weekly.remove(key);
      final next = ((key + 7) * 1440).round() / 1440;
      if (w != null &&
          active(0) >= 0 &&
          (deadline == null || next < deadline)) {
        weekly[next] = (weekly[next] ?? 0) + w;
        fruit[next] = (fruit[next] ?? 0) + w;
      }
    }
    final path = active(0);
    final aux = active(1);
    final unlocked = left.first > mid
        ? 0
        : left.first > late
            ? 1
            : 2;
    final track = left.length > 1 && goal != Goal.mastery;
    final points = left.first > 0 || !track
        ? 0
        : left[1] == 0 && goal != Goal.perfect
            ? 40
            : goal == Goal.perfect
                ? (left[1] == 0 ? 20 : 0)
                : left[1] <= perfect
                    ? 20
                    : 0;
    final raw =
        end == null ? (repeat.isEmpty ? previous : repeat) : [fixed[index]];
    previous = raw;
    final ids = end == null ? ongoing : [fixedIds[index]];
    final entries = [
      for (final e in raw)
        if (e.boat != null && boat != null)
          e.forMain(realm, phases[phase], shipRate: boat.bonus)
        else
          e
    ];
    final adjusted = <NormalEntry>[];
    double shipSpeed = 0;
    // 多筆每日修為並行時，以各筆洞府靈氣加權比較打坐速度。
    final noAura = entries.every((e) => e.aura == 0);
    double rateAt(int i) => entries.fold<double>(
        0,
        (total, e) =>
            total +
            (noAura ? 1 : e.aura) * e.forMain(realm, phases[i]).absorption);
    if (entries.isEmpty) {
      phase = unlocked;
    } else {
      while (phase < unlocked) {
        if (rateAt(phase + 1) >= rateAt(phase)) {
          phase++;
        } else if (unlocked >= phase + 2) {
          phase += 2;
        } else {
          break;
        }
      }
    }
    final holding = left.first > 0 && phase < unlocked;
    final atFull = left.first == 0;
    final displayPhase = atFull ? 2 : phase;
    bool retained = false;
    double rate = 0, auxiliary = 0;
    final rates = <String>{};
    for (final item in entries) {
      var e = item.forMain(realm, phases[displayPhase], milestone: points);
      // 轉修只改變經驗流向。保留卡境時的吸收率，與當前精進取高，不疊加。
      if (atFull && phase < 2) {
        final held = item.forMain(realm, phases[phase]);
        if (held.absorption > e.absorption) {
          e = held;
          retained = true;
        }
      }
      adjusted.add(e);
      if (e.boat != null) shipSpeed += e.shipFlow;
      rate += e.meditation + e.crystal + e.mirrorFlow;
      auxiliary += e.furnaceExp + e.beadExp - e.beadReset;
      final a = e.absorptionSettings;
      rates.add('${a.base}% ＋ ${a.extra}% → ${a.rate.toStringAsFixed(2)}%');
    }
    if (end == null && repeat.isNotEmpty && path >= 0) {
      recurring = adjusted.fold<double>(
          0,
          (v, e) =>
              v + e.daily(realm) - (aux < 0 ? e.furnaceExp + e.beadExp : 0));
    }
    if (ids.isNotEmpty &&
        elapsed + 1e-10 >= nextReset &&
        (path >= 0 || end != null)) {
      double gain = 0, extra = 0, ship = 0;
      for (int j = 0; j < ids.length; j++) {
        final e = adjusted[j];
        gain += e.resetIncome(realm);
        extra += e.beadReset;
        if (e.boat != null) ship += e.breathing(realm);
        final stat = stats[ids[j]] ??= DailyStats();
        stat.nonSitting += e.resetIncome(realm);
        stat.meditation += e.beadReset;
      }
      credit(gain, 0);
      credit(extra, 1);
      if (end != null) planned += gain + extra;
      boat?.advance(elapsed, ship);
      nextReset = elapsed.floor() + 1.0;
      continue;
    }
    final name = points == 0
        ? ''
        : targetNames(realm)[points == 20 ? Goal.perfect : Goal.half]!;
    final state =
        '${path < 0 ? "達標" : paths[path]} · ${realm.replaceAll("境", "")}${phases[displayPhase]} ${name.replaceAll("境", "")}';
    final note = retained
        ? "（沿用${phases[phase]}吸收率）"
        : holding
            ? (phase == 0 ? "（暫緩突破，存至後期）" : "（暫緩突破，存至圓滿）")
            : "";
    final line = '$state  ${rates.join("、")}$note';
    if (changes.length < 300 &&
        last != line &&
        reached == null &&
        (path < 0 || end != null || repeat.isNotEmpty)) {
      changes.add('${atDay(base, elapsed)} · $line');
      last = line;
    }
    if (path < 0) {
      minutes ??= ((elapsed - initial) * 1440 - 1e-7).ceil();
      reached ??= (minutes + 1439) ~/ 1440;
      if (end == null) break;
    }
    if (end == null && repeat.isEmpty && fruit.isEmpty) break;
    final fruitDay = fruit.isEmpty ? null : fruit.firstKey();
    double? stop = end?.toDouble();
    if (ids.isNotEmpty && (stop == null || nextReset < stop)) stop = nextReset;
    if (fruitDay != null && (stop == null || fruitDay < stop)) stop = fruitDay;
    double span = stop == null ? double.infinity : stop - elapsed;
    // 主動收益只流向第一個未滿的修別，輔修收益從次修開始。
    final targets = List<double>.filled(left.length, 0);
    targets[0] = (unlocked == 0
            ? mid
            : unlocked == 1
                ? late
                : 0)
        .toDouble();
    if (track && goal != Goal.perfect && left[1] > perfect)
      targets[1] = perfect.toDouble();
    final times = List<double>.filled(left.length, double.infinity);
    for (int i = 0; i < left.length; i++) {
      final speed = (i == path ? rate : 0.0) + (i == aux ? auxiliary : 0.0);
      if (speed <= 0 || (end == null && repeat.isEmpty)) continue;
      times[i] = (left[i] - targets[i]) / speed;
      if (times[i] < span) span = times[i];
    }
    if (!span.isFinite) break;
    if (boat != null && ids.isNotEmpty) {
      final next = boat.next(elapsed, shipSpeed);
      if (next < span) span = next;
    }
    for (int j = 0; j < ids.length; j++) {
      final e = adjusted[j];
      final st = stats[ids[j]] ??= DailyStats();
      st.nonSitting += span * e.mirrorFlow;
      st.add(base, elapsed, span, e.sitting - e.beadReset,
          e.boat == null ? null : boat);
    }
    if (boat != null && ids.isNotEmpty)
      boat.advance(elapsed + span, span * shipSpeed);
    if (end != null) planned += (rate + auxiliary) * span;
    for (int i = 0; i < left.length; i++) {
      if (times[i] == span) {
        left[i] = targets[i];
      } else {
        if (end == null && repeat.isEmpty) continue;
        if (i == path) left[i] -= rate * span;
        if (i == aux) left[i] -= auxiliary * span;
        if (left[i] < targets[i] + 0.00001) left[i] = targets[i];
      }
    }
    elapsed += span;
    if ((elapsed - elapsed.round()).abs() < 1e-10)
      elapsed = elapsed.roundToDouble();
    if (elapsed == end) {
      index++;
      end = index == fixed.length ? null : fixed[index].count + elapsed.toInt();
    }
  }
  final earned = need - left.reduce((a, b) => a + b);
  return Forecast(reached, earned, need, recurring, ignored, wall(start),
      minutes: minutes,
      deadline: deadline,
      afterDeadline: afterDeadline,
      plannedTotal: planned,
      stats: stats,
      schedule: schedule,
      changes: changes);
}
