import 'calculator/normal_data.dart';
import 'boat.dart';
import 'calculator/calculator.dart';
import 'myriad_demon_fruit/calculator.dart';
import 'myriad_demon_fruit/spirit_altar_data.dart';

abstract class CultivationSource {
  String get name;
  String get detail;
  num calculate(String mainRealm);
}

class Entry implements CultivationSource {
  final int count;
  final int amount;
  const Entry(this.count, this.amount);
  String? get grade => null;
  @override
  String get name => '每日修為';
  @override
  String get detail => '$count 天';
  @override
  num calculate(String mainRealm) => amount;
}

class NormalEntry extends Entry {
  final BoatConfig? boat;
  double shipExperience(String realm) =>
      meditation + crystal + furnaceExp + breathing(realm);
  double get sitting => meditation + crystal + furnaceExp + beadExp;
  double other(String realm) => breathing(realm) + pills + relics;
  // 固定期望產量的星海瓶於重置計入。雙星鏡與逆塵珠分開計入自然恢復及重置能量。
  double get mirrorFlow =>
      redExp *
      expected(1) *
      (1 - NormalData.resetEnergy / NormalCalculator.dailyEnergy(stars[1]));
  double get beadReset =>
      beadExp *
      NormalData.resetEnergy /
      NormalCalculator.dailyEnergy(beadStars);
  double get shipFlow => meditation + crystal + furnaceExp;
  double resetIncome(String realm) => other(realm) - mirrorFlow;
  final Enhancement furnace, seal;
  final int? days;
  bool get recurring => days == null;
  @override
  String get detail => recurring ? '每日修為' : '$days 天';
  final double aura, bonus, redExp;
  final Absorption absorptionSettings;
  double get absorption => absorptionSettings.rate;
  final int breaths;
  final String stone;
  final List<int> quantities, stars;
  final List<double> pillExp;
  final List<bool> owned;
  final bool mirrorTransformed;
  final bool beadEnabled, beadTransformed;
  final int beadStars;

  NormalEntry({
    this.boat,
    this.mirrorTransformed = false,
    this.beadEnabled = false,
    this.beadTransformed = false,
    this.beadStars = 0,
    this.furnace = const Enhancement(),
    this.seal = const Enhancement(),
    required this.days,
    required this.aura,
    required this.absorptionSettings,
    required this.bonus,
    required this.breaths,
    required this.stone,
    required this.redExp,
    required List<int> quantities,
    required List<double> pillExp,
    required List<bool> owned,
    required List<int> stars,
  })  : quantities = List.unmodifiable(quantities),
        pillExp = List.unmodifiable(pillExp),
        owned = List.unmodifiable(owned),
        stars = List.unmodifiable(stars),
        super(days ?? 0, 0);

  NormalEntry forMain(String realm, String stage,
          {int milestone = 0, double? shipRate, BoatConfig? shared}) =>
      NormalEntry(
        boat: shared ?? boat,
        absorptionSettings: Absorption(
            realm,
            stage,
            absorptionSettings.refinement,
            {
              ...absorptionSettings.buffs,
              if (shared != null || shipRate != null)
                AbsorptionBuff.ship: shipRate ?? BoatState(shared!, realm).bonus
            },
            milestone: milestone),
        days: days,
        aura: aura,
        bonus: bonus,
        breaths: breaths,
        stone: stone,
        redExp: redExp,
        quantities: quantities,
        pillExp: pillExp,
        owned: owned,
        stars: stars,
        mirrorTransformed: mirrorTransformed,
        furnace: furnace,
        seal: seal,
        beadEnabled: beadEnabled,
        beadStars: beadStars,
        beadTransformed: beadTransformed,
      );

  double get speed => NormalCalculator.speed(aura, absorption);
  double get meditation => NormalCalculator.meditation(speed);
  double breathing(String realm) =>
      NormalCalculator.breathing(realm, bonus, breaths);
  double get pills => NormalCalculator.pills(pillExp, quantities);
  double get furnaceExp => meditation * furnace.furnaceRate;
  double get crystal => meditation * seal.stoneRate(stone);
  double expected(int i) => NormalCalculator.expected(i, owned[i], stars[i],
      mirrorTransformed: mirrorTransformed);
  double get relics =>
      NormalCalculator.relics(redExp, expected(0), expected(1));

  double get beadExp => beadEnabled
      ? NormalCalculator.beadExp(speed, beadStars, transformed: beadTransformed)
      : 0;

  double daily(String realm) => baseDaily(realm) + beadExp;

  double baseDaily(String realm) => NormalCalculator.daily(
        meditation: meditation + furnaceExp,
        breathing: breathing(realm),
        pills: pills,
        crystal: crystal,
        relics: relics,
      );

  @override
  double calculate(String mainRealm) => daily(mainRealm) * count;
}

class AltarEntry extends Entry {
  @override
  final String grade;
  final int cultivation, quality, surge;
  final bool maxRealm;

  final int? minute;
  String get timeLabel => minute == null
      ? dateLabel
      : '$dateLabel ${(minute! ~/ 60).toString().padLeft(2, "0")}:${(minute! % 60).toString().padLeft(2, "0")}';
  final DateTime eatDate;

  AltarEntry(int quantity, this.grade, this.cultivation, this.quality,
      this.surge, this.maxRealm,
      {DateTime? eatDate, this.minute})
      : eatDate = dateOnly(eatDate ?? DateTime.now()),
        super(quantity, 0);

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  String get dateLabel =>
      eatDate.toIso8601String().split('T').first.replaceAll('-', '/');
  int get unlocked => SpiritAltarCalculator.unlockedCount(grade);

  @override
  String get name => '化靈台';
  @override
  String get detail => '${grade}色 · 萬妖果 $count 顆\n食用時間 $timeLabel';

  String? get error {
    if (count <= 0) return '萬妖果數量須大於 0';
    return SpiritAltarCalculator.checkAltarLevel(
        altarLevel: grade,
        cultivation: cultivation,
        quality: unlocked >= 2 ? quality : 0,
        spiritSurge: unlocked >= 3 ? surge : 0);
  }

  int baseExp(String mainRealm) {
    final realm = mainRealm.replaceFirst(RegExp(r"境$"), "");
    return SpiritAltarData
        .spiritPurificationBaseExp[SpiritAltarData.majorRealms.indexOf(realm)];
  }

  double perFruit(String mainRealm) {
    final realm = mainRealm.replaceFirst(RegExp(r'境$'), '');
    if (!SpiritAltarData.majorRealms.contains(realm)) {
      throw ArgumentError.value(mainRealm, '主修境界');
    }
    final message = error;
    if (message != null) throw StateError(message);
    return SpiritAltarCalculator.perAltar(
        realm: realm,
        altarLevel: grade,
        isMaxRealm: maxRealm,
        cultivation: cultivation,
        quality: unlocked >= 2 ? quality : 0,
        spiritSurge: unlocked >= 3 ? surge : 0);
  }

  double get multiplier => unlocked < 3
      ? 1.0
      : SpiritAltarCalculator.surgeEVMultiplier(spiritSurge: surge);

  @override
  double calculate(String mainRealm) =>
      perFruit(mainRealm) * multiplier * count;
}

// 個別卡片只在顯示時取整，總計先加總所有期望值。
int totalExperience(Iterable<Entry> entries, String mainRealm) =>
    entries.fold<num>(0, (sum, e) => sum + e.calculate(mainRealm)).round();

String formatExp(int value) => value.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]},',
    );
