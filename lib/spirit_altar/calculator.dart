import 'spirit_altar_data.dart';

class SpiritAltarCalculator {

  static int unlockedCount(String grade) {
    final index = SpiritAltarData.spiritPurificationPlatform.indexOf(grade);
    return index < 0 ? 0 : index == 0 ? 1 : index < 3 ? 2 : 3;
  }

  static List<double> qualitySlot = [1.0,1.3,1.6,2.0,2.4,3.0];

  // ==========================================
  // 檢查化靈台品質顏色與屬性等級是否符合限制
  // ==========================================
  static String? checkAltarLevel({
    required String altarLevel,
    required int cultivation,
    required int quality,
    required int spiritSurge,

  }) {
    final int index = SpiritAltarData.spiritPurificationPlatform.indexOf(altarLevel);

    if (index == -1) {
      return '未知的化靈台品質等級';

    }

    final int minLevel = index == 0 ? 0 : (index - 1) * 5 + 1;
    final int maxLevel = (index + 1) * 5;

    final values = [cultivation, quality, spiritSurge].take(unlockedCount(altarLevel));
    if (values.any((v) => v < minLevel || v > maxLevel)) {
      return '已解鎖屬性等級須在 $minLevel～$maxLevel 之間';
    }

    return null;
  }

  // ==========================================
  // 單顆萬妖果非靈湧經驗
  // ==========================================
  static double perAltar({
    required String realm,
    required String altarLevel,
    required bool isMaxRealm,
    required int cultivation,
    required int quality,
    required int spiritSurge
  }) {

    // 
    final List<double> cultivationSlot = List<double>.filled(6, 1.0);
    final List<double> qualityhappenSlot = List<double>.filled(6, 0.0);
    double attribureMultiplier = 0.0;
    double perAltarExp;

    //
    final int altarLevelIndex = SpiritAltarData.spiritPurificationPlatform.indexOf(altarLevel);
    final int baseExp = SpiritAltarData.spiritPurificationBaseExp[SpiritAltarData.majorRealms.indexOf(realm)];

    // baseExp x isMaxRealm (1.5) x cultivation (1.8 is maximum) x quality (1/1.3/1.6/2/2.4/3)
    // 1. 計算修為屬性倍率
    {
      // 1-1. 化靈台品質帶來的影響
      for(int i = 0; i <= altarLevelIndex; i++) {
        cultivationSlot[i] += 0.2;
      }
      // 1-2. 化靈台屬性-修為帶來的影響
      for (int j = 0; j < 6; j++) {
        cultivationSlot[j] += cultivation * 0.02;
      }
    }
    // 2. 計算品質屬性發生分布
    {
      qualityhappenSlot[altarLevelIndex] += 0.3;

      if (quality < 5) {
        // 品質 0~4，剩餘機率全部歸入白色
        qualityhappenSlot[0] += 0.7;
      }
      else if (quality % 5 == 0) {
        qualityhappenSlot[(quality ~/ 5) - 1] += 0.7;
      }
      else {
        final int index = quality ~/ 5;
        final double probability = (quality % 5) * 0.1 + 0.2;

        qualityhappenSlot[index] += probability;
        qualityhappenSlot[index - 1] += 0.7 - probability;
      }
    }
    // 3. 計算單顆期望基礎經驗
    {
      for(int i = 0; i < 6; i++){
        attribureMultiplier += cultivationSlot[i]*qualitySlot[i]*qualityhappenSlot[i];
      }
      if(isMaxRealm) attribureMultiplier *= 1.5;
      perAltarExp = attribureMultiplier*baseExp;
    }

    return perAltarExp;
  }

  // ==========================================
  // 靈湧期望倍率
  // ==========================================
  static double surgeEVMultiplier({
    required int spiritSurge
  }) {
    double happen;
    double surgeMulti = 1.5;
    double evSurgeMulti = 0.0;

    // 1. 計算一般靈湧發生機率
    happen = 0.1 + ((spiritSurge > 0 ? spiritSurge - 1 : 0) ~/ 5) * 0.05;

    // 2. 計算靈湧倍率
    surgeMulti += spiritSurge * 0.04;

    // 3. 計算保底機制下的長期平均發生率
    final double miss = 1.0 - happen;

    double expectedInterval = 0.0;
    double survivalProbability = 1.0;

    for (int i = 0; i < 6; i++) {
      expectedInterval += survivalProbability;
      survivalProbability *= miss;
    }

    final double actualHappen = 1.0 / expectedInterval;

    // 4. 計算靈湧期望倍率
    evSurgeMulti = 1.0 + actualHappen * (surgeMulti - 1.0);

    return evSurgeMulti;
  }

  // ==========================================
  // 化靈台總經驗計算
  // ==========================================
}
