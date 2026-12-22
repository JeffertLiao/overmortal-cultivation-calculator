class NormalData {
  // 各階段以百分點記錄，前期、中期、後期。
  static const absorptionRates = <String, List<double>>{
    '化神': [31.7, 35.8, 40],
    '返墟': [50, 65, 80],
    '合體': [85, 90, 95],
    '大乘': [130, 160, 180],
    '渡劫': [200, 220, 240],
    '真仙': [260, 280, 300],
    '金仙': [400, 420, 440],
    '太乙': [500, 520, 540],
    '大羅': [620, 660, 700],
  };

  static const tiers = ['2星', '3星', '4星', '5星', '覺醒'];
  static const furnaceRates = [7, 11, 15, 19, 20];
  static const sealRates = [17, 26, 36, 46, 50];
  static const ticksPerDay = 10800;
  static const baseBreaths = 12;
  static const criticalMultiplier = 1.9;
  static const breathBase = <String, int>{
    '化神': 4838,
    '返虛': 7203,
    '合體': 10498,
    '大乘': 13407,
    '渡劫': 24877,
    '真仙': 46378,
    '金仙': 85800,
    '太乙': 159000,
    '大羅': 334000,
  };
  static const stoneRates = <String, double>{
    '無': 0,
    '白': .10,
    '綠': .13,
    '藍': .16,
    '紫': .20,
    '金': .24,
    '紅': .28,
  };
  static const pillColors = ['白', '綠', '藍', '紫', '金'];
  static const relicNames = ['星海瓶', '雙星鏡'];
  // 索引為星級。0～5 星。
  static const bottleYields = [1.96, 2.25, 2.54, 2.92, 3.30, 4.46];
  static const yearsPerDay = 96;
  static const resetEnergy = 100;
  static const energyPerYear = [1.0, 1.3, 1.6, 2.0, 2.4, 3.0];
  static const beadCost = [10, 10, 10, 10, 10, 9];
  static const beadCycles = [100, 120, 120, 120, 120, 120];
  static const mirrorBaseCost = 200;
  static const mirrorSkinDiscount = 10;
  static const mirrorByStar = {
    0: (discount: 0, multiplier: 1.0),
    1: (discount: 5, multiplier: 1.0),
    2: (discount: 5, multiplier: 1.0),
    3: (discount: 10, multiplier: 1.0),
    4: (discount: 10, multiplier: 1.0),
    5: (discount: 10, multiplier: 1.15),
  };
}
