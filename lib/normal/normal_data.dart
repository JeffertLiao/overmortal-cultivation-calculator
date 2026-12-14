class NormalData {
  static const tiers = ['2星', '3星', '4星', '5星', '覺醒'];
  static const furnaceRates = [7, 11, 15, 19, 20];
  static const sealRates = [17, 26, 36, 46, 50];
  static const ticksPerDay = 10800;
  static const criticalMultiplier = 1.9;
  static const breathBase = <String, int>{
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
  static const yields = <List<double>>[
    [1.96, 2.25, 2.54, 2.92, 3.30, 4.56],
    [1.48, 1.71, 1.86, 2.18, 2.39, 3.12],
  ];
}
