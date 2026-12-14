import 'normal_data.dart';

class NormalCalculator {
  static double speed(double aura, double absorption) => aura * absorption / 100;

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
  }) => meditation + breathing + pills + crystal + relics;
}
