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

  static double expected(int index, bool owned, int stars) =>
      owned ? NormalData.yields[index][stars] : 0.0;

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
