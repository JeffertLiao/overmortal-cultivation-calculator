import 'dart:collection';
import 'source.dart';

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
  return threshold(key, i) + (stageExp[key]![i] * percent.clamp(0, 1000) / 100).floor();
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
  final gap = threshold(realm.replaceAll('返虛', '返墟'), 3) - progressExp(realm, stage, percent);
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

int perfectPhase(String realm) =>
    realm == '化神境' || realm == '返墟境' ? 1 : 0;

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
  return start.add(Duration(days: offset)).toIso8601String().split('T').first.replaceAll('-', '/');
}

class Forecast {
  final int? deadline;
  final int afterDeadline;
  final double plannedTotal;
  final Map<int,String> schedule;
  int get shortfall => days == null ? (need - earned).ceil() : 0;
  final int? days;
  final double earned;
  final int need;
  final double recurring;
  final int ignored;
  final DateTime start;
  String? get arrival {
    final n = days;
    if (n == null || n > 2900000) return null;
    final date = start.add(Duration(days: n == 0 ? 0 : n - 1));
    return date.toIso8601String().split('T').first.replaceAll('-', '/');
  }
  const Forecast(this.days, this.earned, this.need, this.recurring, this.ignored, this.start,
      {this.deadline, this.afterDeadline = 0, this.plannedTotal = 0,
       this.schedule = const {}});
}

DateTime calendarDate(DateTime d) => DateTime.utc(d.year, d.month, d.day);

Forecast simulate(List<Entry> items, String realm, int need, DateTime start,
    {int auxiliaryNeed = 0}) {
  final today = calendarDate(start);
  final fruit = SplayTreeMap<int, double>();
  final fixed = <NormalEntry>[];
  double recurring = 0, recurringBead = 0;
  int ignored = 0, afterDeadline = 0, duration = 0;
  double planned = 0;
  final schedule = <int,String>{};
  final ongoing = <int>[];
  for (final (index, item) in items.indexed) {
    if (item is! NormalEntry) continue;
    if (item.recurring) {
      ongoing.add(index);
    } else {
      final first = scheduleDate(today, duration);
      duration += item.count;
      final last = scheduleDate(today, duration - 1);
      schedule[index] = item.count == 1 ? first : '$first ～ $last';
      planned += item.calculate(realm);
      fixed.add(item);
    }
  }
  final deadline = ongoing.isEmpty && duration > 0 ? duration : null;
  for (final index in ongoing) {
    schedule[index] = '${scheduleDate(today, duration)} 起';
  }
  for (final item in items) {
    if (item is AltarEntry) {
      final offset = calendarDate(item.eatDate).difference(today).inDays;
      if (offset < 0) {
        ignored++;
        continue;
      }
      final day = offset + 1;
      if (deadline != null && day > deadline) {
        afterDeadline++;
        continue;
      }
      final value = item.calculate(realm);
      fruit[day] = (fruit[day] ?? 0.0) + value;
      planned += value;
    } else if (item is NormalEntry) {
      if (item.recurring) {
        recurring += item.baseDaily(realm);
        recurringBead += item.beadExp;
      }
    }
  }

  // 只在食用日和修練區間交界切換速率，避免逐日迴圈。
  int elapsed = 0;
  double earned = 0, beadEarned = 0;
  // 逆塵珠只能抵扣次修與三修的合計缺口，不能用來補主修。
  double getCredit() => beadEarned.clamp(0, auxiliaryNeed).toDouble();
  Forecast result(int? days) => Forecast(days, earned + getCredit(), need,
      recurring + (auxiliaryNeed > 0 ? recurringBead : 0), ignored, today,
      deadline: deadline, afterDeadline: afterDeadline,
      plannedTotal: planned, schedule: schedule);
  if (need <= 0) return result(0);
  int index = 0;
  int? end = fixed.isEmpty ? null : fixed.first.count;
  while (true) {
    final rate = end == null ? recurring : fixed[index].baseDaily(realm);
    final beadRate = end == null ? recurringBead : fixed[index].beadExp;
    final nextFruit = fruit.isEmpty ? null : fruit.firstKey();
    int? stop = end;
    if (nextFruit != null && (stop == null || nextFruit < stop)) stop = nextFruit;
    final span = stop == null ? null : stop - elapsed;
    // 同時滿足主修最低需求及全體需求，保留區間跳算與食用日邏輯。
    final mainGap = need - auxiliaryNeed - earned;
    final combined = rate + beadRate;
    if (combined > 0 && (rate > 0 || mainGap <= 0)) {
      final mainDays = mainGap <= 0 ? 0 : (mainGap / rate).ceil();
      final totalDays = ((need - earned - getCredit()) / combined).ceil();
      final days = mainDays > totalDays ? mainDays : totalDays;
      if (span == null || days < span) {
        earned += rate * days;
        beadEarned += beadRate * days;
        return result(elapsed + days);
      }
    }
    if (stop == null) return result(null);
    beadEarned += beadRate * (stop - elapsed);
    earned += rate * (stop - elapsed) + (fruit.remove(stop) ?? 0.0);
    elapsed = stop;
    if (earned + getCredit() >= need) return result(elapsed);
    if (elapsed == end) {
      index++;
      end = index == fixed.length ? null : elapsed + fixed[index].count;
    }
  }
}
