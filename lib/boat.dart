import 'game_clock.dart';
import 'dart:math' as math;

// 索引 0 為 1 → 2，每筆為單級消耗。
const _gold = [
  39024100,
  40435700,
  41847300,
  108000000,
  93575700,
  96398900,
  99222100,
  255000000,
  218000000,
  224000000,
  229000000,
  441000000,
  374000000,
  382000000,
  391000000,
  399000000,
  595000000
];
final boatCosts = <String, List<int>>{
  '大乘': [
    6181000,
    6556300,
    6931600,
    18267200,
    16490200,
    17240700,
    17991300,
    46854700,
    41236700,
    42737800,
    44239000,
    85762700,
    74239500,
    76491200,
    78742900,
    80994700,
    99102800,
    106000000,
    116000000,
    95340700,
    98457700,
    113000000,
    136000000,
    159000000
  ],
  '渡劫': [
    10554300,
    11195100,
    11839500,
    31198000,
    28157500,
    29439200,
    30720800,
    80006000,
    70413000,
    72976300,
    75539500,
    146000000,
    127000000,
    131000000,
    134000000,
    138000000,
    169000000,
    181000000,
    197000000,
    163000000,
    168000000,
    194000000,
    232000000,
    271000000
  ],
  '真仙': [
    18994600,
    20147900,
    21301100,
    56136000,
    50675200,
    52981800,
    55288400,
    144000000,
    127000000,
    131000000,
    136000000,
    264000000,
    228000000,
    235000000,
    242000000,
    249000000,
    305000000,
    325000000,
    355000000,
    293000000,
    303000000,
    349000000,
    418000000,
    487000000
  ],
  '金仙': _gold,
// 暫估，取得實測表後直接替換。
  '太乙': [for (final n in _gold) n * 18 ~/ 10],
  '大羅': [for (final n in _gold) n * 324 ~/ 100],
};
const boatBuffs = <double>[
  15,
  17,
  21,
  23,
  28.5,
  31,
  36.5,
  39,
  45,
  48,
  54,
  57,
  63.5,
  67,
  70.5,
  74,
  78,
  85
];
double boatBuff(int level) => boatBuffs[math.min(level, 18) - 1];
String boatLabel(int level) =>
    '$level 級 · 仙舟增幅 +${boatBuff(level).toString().replaceFirst(RegExp(r"\.0$"), "")}%';
List<int> costsFor(String realm) =>
    boatCosts[realm.replaceAll('境', '')] ?? const [];

class BoatConfig {
  final int level, day, xp;
  final bool weekly, claimed;
  const BoatConfig(this.level, this.day,
      {this.xp = 0, this.weekly = true, this.claimed = false});
  Map<String, dynamic> toJson() => {
        'level': level,
        'day': day,
        'xp': xp,
        'weekly': weekly,
        'claimed': claimed
      };
}

// 賽季日期由輸入值定位，時間為自起算日起的天數。
int boatGift(String realm) =>
    const {
      '大乘': 28000000,
      '渡劫': 40000000,
      '真仙': 80000000,
      '金仙': 160000000,
      '太乙': 320000000,
      '大羅': 640000000
    }[realm.replaceAll('境', '')] ??
    0;

class BoatState {
  final int gift;
  final BoatConfig config;
  final List<int> costs;
  int level;
  double xp;
  int boundary = 0;
  BoatState(this.config, String realm)
      : gift = boatGift(realm),
        costs = costsFor(realm),
        level = config.level,
        xp = config.xp.toDouble() {
    level = math.min(level, costs.length + 1);
    final offset = (config.day - 1) % 7;
    if (config.weekly && !config.claimed && offset == 0) xp += gift;
    _upgrade();
    boundary = 7 - offset;
    _skip();
  }
  bool get capped => level > costs.length;
  double get bonus => boatBuff(level);
  void _upgrade() {
    while (!capped && xp + 1e-5 >= costs[level - 1]) {
      xp = math.max(0.0, xp - costs[level - 1]);
      level++;
    }
    if (capped) xp = 0;
  }

  void _skip() {
    if (capped || !config.weekly)
      boundary += (56 - (boundary + config.day - 1) % 56) % 56;
  }

  double next(double elapsed, double speed) {
    final time = boundary - elapsed;
    if (capped || speed <= 0) return time;
    return math.min(time, (costs[level - 1] - xp) / speed);
  }

  void advance(double now, double gain) {
    xp += gain;
    if (now + 1e-10 >= boundary) {
      if ((boundary + config.day - 1) % 56 == 0) {
        level = 1;
        xp = 0;
      }
      if (config.weekly) xp += gift;
      boundary += 7;
    }
    _upgrade();
    _skip();
  }
}

class DailyStats {
  double nonSitting = 0;
  double duration = 0, meditation = 0, bonus = 0;
  final details = <String>[];
  int? lastLevel;
  void add(DateTime base, double elapsed, double span, double daily,
      BoatState? boat) {
    duration += span;
    meditation += daily * span;
    if (boat == null) return;
    bonus += span * boat.bonus;
    if (lastLevel != boat.level && details.length < 120) {
      details.add('${atDay(base, elapsed)} · ${boatLabel(boat.level)}');
    }
    lastLevel = boat.level;
  }
}
