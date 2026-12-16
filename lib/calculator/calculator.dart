import 'normal_data.dart';

class Enhancement {
  final bool enabled, useAdd, useFactor;
  final int tier;
  final double add, factor;
  const Enhancement(
      {this.enabled = false,
      this.tier = 0,
      this.useAdd = false,
      this.useFactor = false,
      this.add = 0,
      this.factor = 1});
  double get extra => useAdd ? add / 100 : 0;
  double get multiplier => useFactor ? factor : 1;
  // 合道爐先將百分比四捨五入到小數兩位，納靈印則保留原始精度。
  double get furnaceRate {
    if (!enabled) return 0;
    final percent = (NormalData.furnaceRates[tier] + (useAdd ? add : 0)) * multiplier;
    return (percent * 100 + 1e-9).roundToDouble() / 10000;
  }
  double stoneRate(String stone) {
    final base = NormalData.stoneRates[stone]!;
    if (!enabled || base == 0) return base;
    return (base + extra) * multiplier * (1 + NormalData.sealRates[tier] / 100);
  }
}

class NormalCalculator {
  static double speed(double aura, double absorption) =>
      aura * absorption / 100;

  static double meditation(double speed) => speed * NormalData.ticksPerDay;

  static double breathing(String realm, double bonus, int breaths) {
    final key = realm.replaceFirst(RegExp(r'境$'), '').replaceAll('返墟', '返虛');
    final base = NormalData.breathBase[key];
    if (base == null) throw ArgumentError.value(realm, '境界');
    return (bonus / 100) * base * breaths * NormalData.criticalMultiplier;
  }

  static double pills(List<double> pillExp, List<int> quantities) {
    double total = 0;
    for (int i = 0; i < NormalData.pillColors.length; i++) {
      total += pillExp[i] * quantities[i];
    }
    return total;
  }

  static double crystal(double meditation, String stone) =>
      meditation * NormalData.stoneRates[stone]!;

  static double dailyEnergy(int stars) =>
      NormalData.resetEnergy + NormalData.energyPerYear[stars] * NormalData.yearsPerDay;

  // 以可累積剩餘能量的長期日均計算，幻化每次固定少耗 1 能量。
  static double beadExp(double speed, int stars, {bool transformed = false}) {
    final cost = NormalData.beadCost[stars] - (transformed ? 1 : 0);
    return dailyEnergy(stars) * NormalData.beadCycles[stars] * speed / cost;
  }

  static ({double energy, int cost, double multiplier, double yieldPerDay})
  mirror(int stars, {bool transformed = false}) {
    final spec = NormalData.mirrorByStar[stars];
    if (spec == null) throw ArgumentError.value(stars, 'stars');
    final energy = dailyEnergy(stars);
    // 升星與幻化共享基礎消耗，減耗百分點先相加。
    final discount =
        spec.discount + (transformed ? NormalData.mirrorSkinDiscount : 0);
    final cost = NormalData.mirrorBaseCost * (100 - discount) ~/ 100;
    return (
      energy: energy,
      cost: cost,
      multiplier: spec.multiplier,
      yieldPerDay: energy / cost * spec.multiplier,
    );
  }

  static double expected(
    int index,
    bool owned,
    int stars, {
    bool mirrorTransformed = false,
  }) {
    if (!owned) return 0;
    return switch (index) {
      0 => NormalData.bottleYields[stars],
      1 => mirror(stars, transformed: mirrorTransformed).yieldPerDay,
      _ => throw ArgumentError.value(index, 'index'),
    };
  }

  static double relics(double redExp, double bottle, double mirror) =>
      redExp * (bottle + mirror);

  static double daily({
    required double meditation,
    required double breathing,
    required double pills,
    required double crystal,
    required double relics,
  }) =>
      meditation + breathing + pills + crystal + relics;
}
