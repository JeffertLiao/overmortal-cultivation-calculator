import '../boat.dart';
import 'dart:convert';
import '../source.dart';
import '../simulation.dart';
import '../calculator/calculator.dart';
import '../calculator/normal_data.dart';
import '../myriad_demon_fruit/plan.dart';
import '../myriad_demon_fruit/rewards.dart';
import '../myriad_demon_fruit/costs.dart';

typedef Obj = Map<String, dynamic>;
const limit = 4 * 1024 * 1024;
const folder = '一念逍遙-小助手';
void check(bool ok) {
  if (!ok) throw const FormatException('存檔欄位錯誤或版本不支援');
}

int integer(dynamic x, [int max = 9007199254740991]) {
  check(x is int && x >= 0 && x <= max);
  return x as int;
}

double value(dynamic x) {
  check(x is num && x.isFinite && x >= 0 && x <= 9007199254740991);
  return (x as num).toDouble();
}

List<T> vector<T>(dynamic a, int size, T Function(dynamic) f) {
  check(a is List && a.length == size);
  return (a as List).map<T>(f).toList();
}

Obj effect(Enhancement a) => {
      'enabled': a.enabled,
      'tier': a.tier,
      'useAdd': a.useAdd,
      'useFactor': a.useFactor,
      'add': a.add,
      'factor': a.factor
    };
Enhancement readEffect(Obj m) => Enhancement(
    enabled: m['enabled'],
    tier: integer(m['tier'], 4),
    useAdd: m['useAdd'],
    useFactor: m['useFactor'],
    add: value(m['add']),
    factor: value(m['factor']));
Obj encodeEntry(Entry e) {
  if (e is NormalEntry)
    return {
      'type': 'normal',
      if (e.boat != null) 'boat': e.boat!.toJson(),
      'days': e.days,
      'aura': e.aura,
      'refinement': e.absorptionSettings.refinement.name,
      'buffs': {
        for (final b in e.absorptionSettings.buffs.entries) b.key.name: b.value
      },
      'bonus': e.bonus,
      'extraBreaths': e.breaths,
      'stone': e.stone,
      'redExp': e.redExp,
      'quantities': e.quantities,
      'pillExp': e.pillExp,
      'stars': e.stars,
      'owned': e.owned,
      'mirrorTransformed': e.mirrorTransformed,
      'beadEnabled': e.beadEnabled,
      'beadTransformed': e.beadTransformed,
      'beadStars': e.beadStars,
      'furnace': effect(e.furnace),
      'seal': effect(e.seal)
    };
  final a = e is FruitPlan ? e.initial : e as AltarEntry;
  return {
    'type': e is FruitPlan ? 'plan' : 'altar',
    'grade': a.grade,
    if (a.minute != null) 'minute': a.minute,
    'date': a.dateLabel.replaceAll('/', '-'),
    'cultivation': a.cultivation,
    'quality': a.quality,
    'surge': a.surge,
    'maxRealm': a.maxRealm,
    if (e is FruitPlan) ...{
      'stock': e.stock,
      'souls': e.souls,
      'claimed': e.claimed,
      'perRun': e.rewards.perRun,
      'rankFruit': e.rewards.rankFruit,
      'rankSoul': e.rewards.rankSoul,
      'fruitPack': e.rewards.fruitPack,
      'stopTicketsAtMax': e.rewards.stopTicketsAtMax,
      'ticketPack': e.rewards.ticketPack
    } else
      'count': a.count
  };
}

Entry decodeEntry(Obj m, String realm, String stage) {
  if (m['type'] == 'normal') {
    final buffs = <AbsorptionBuff, double>{};
    for (final b in (m['buffs'] as Obj).entries) {
      final k = AbsorptionBuff.values.byName(b.key);
      check(value(b.value) <= k.max);
      buffs[k] = value(b.value);
    }
    check(NormalData.stoneRates.containsKey(m['stone']));
    final days = m['days'] == null ? null : integer(m['days'], 2900000);
    check(days != 0);
    BoatConfig? boat;
    if (m['boat'] != null) {
      final b = m['boat'] as Obj;
      final level = integer(b['level'], 25), day = integer(b['day'], 56);
      check(level > 0 && day > 0);
      boat = BoatConfig(level, day,
          xp: integer(b['xp']), weekly: b['weekly'], claimed: b['claimed']);
      buffs[AbsorptionBuff.ship] = BoatState(boat, realm).bonus;
    }
    return NormalEntry(
        boat: boat,
        days: days,
        aura: value(m['aura']),
        absorptionSettings: Absorption(
            realm, stage, Refinement.values.byName(m['refinement']), buffs),
        bonus: value(m['bonus']),
        breaths: integer(m['extraBreaths']),
        stone: m['stone'],
        redExp: value(m['redExp']),
        quantities: vector(m['quantities'], 5, (x) => integer(x)),
        pillExp: vector(m['pillExp'], 5, value),
        stars: vector(m['stars'], 2, (x) => integer(x, 5)),
        owned: vector(m['owned'], 2, (x) => x as bool),
        mirrorTransformed: m['mirrorTransformed'],
        beadEnabled: m['beadEnabled'],
        beadTransformed: m['beadTransformed'],
        beadStars: integer(m['beadStars'], 5),
        furnace: readEffect(m['furnace']),
        seal: readEffect(m['seal']));
  }
  final auto = m['type'] == 'plan';
  check(auto || m['type'] == 'altar');
  final date = DateTime.parse(m['date']);
  final a = AltarEntry(
      auto ? 1 : integer(m['count']),
      m['grade'],
      integer(m['cultivation'], 30),
      integer(m['quality'], 30),
      integer(m['surge'], 30),
      m['maxRealm'],
      minute: m['minute'] == null ? null : integer(m['minute'], 1439),
      eatDate: date);
  check(date.year >= 1 &&
      date.year <= 9999 &&
      a.dateLabel.replaceAll('/', '-') == m['date'] &&
      a.error == null);
  if (!auto) return a;
  final rewards = Rewards(
      perRun: integer(m['perRun']),
      rankFruit: integer(m['rankFruit']),
      rankSoul: integer(m['rankSoul']),
      fruitPack: m['fruitPack'],
      stopTicketsAtMax: m['stopTicketsAtMax'] ?? false,
      ticketPack: m['ticketPack']);
  return generate(a, rewards, integer(m['stock']), integer(m['souls']),
      m['claimed'], stageCosts(realm, a));
}

class Occ {
  final List<String> realms, stages, percent;
  final Goal goal;
  final List<Entry> entries;
  final DateTime? custom;
  final bool usedToday;
  Occ(this.realms, this.stages, this.percent, this.goal, this.entries,
      {this.custom, this.usedToday = true});
  String encode() => const JsonEncoder.withIndent('  ').convert({
        'format': 'occ',
        'version': 1,
        if (custom != null) 'startTime': custom!.toIso8601String(),
        'usedToday': usedToday,
        'realms': realms,
        'stages': stages,
        'percent': percent,
        'goal': goal.name,
        'entries': entries.map(encodeEntry).toList()
      });
  static Occ decode(String data) {
    try {
      check(data.length <= limit);
      final m = jsonDecode(data) as Obj;
      check(m['format'] == 'occ' && m['version'] == 1);
      final realms = vector(m['realms'], 3, (x) => x as String),
          stages = vector(m['stages'], 3, (x) => x as String),
          percent = vector(m['percent'], 3, (x) => x as String);
      check(
          realms.every(stageExp.containsKey) && stages.every(phases.contains));
      for (final s in percent) {
        if (s.isNotEmpty) check(value(double.tryParse(s)) <= 1000);
      }
      final goal = Goal.values.byName(m['goal']);
      check(targetNames(realms.first).containsKey(goal));
      final entries = <Entry>[
        for (final row in m['entries'] as List)
          decodeEntry(row, realms.first, stages.first)
      ];
      final d = m['startTime'] == null ? null : DateTime.parse(m['startTime']);
      check(d == null || d.year >= 2000 && d.year < 2100);
      return Occ(realms, stages, percent, goal, entries,
          custom: d, usedToday: m['usedToday'] ?? true);
    } catch (_) {
      throw const FormatException('檔案損毀、欄位不正確或版本不支援');
    }
  }
}
