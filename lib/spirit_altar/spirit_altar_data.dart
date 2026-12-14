class SpiritAltarData {

  // 境界列表
  static const List<String> majorRealms = [
    '人界',
    '返墟',
    '合體',
    '大乘',
    '渡劫',
    '真仙',
    '金仙',
    '太乙',
    '大羅'
  ];

  // 化靈台等級列表
  static const List<String> spiritPurificationPlatform = [
    '白',
    '綠',
    '藍',
    '紫',
    '金',
    '紅'
  ];

  // 化靈台增幅列表
  static final List<int> spiritPurificationPlatformAttributeLevel = List.generate(31, (index) => index);

  // 化靈台基礎經驗 (from 人界 to 大羅)
  static const List<int> spiritPurificationBaseExp = [
    65000,
    96000,
    130000,
    240000,
    420000,
    800000,
    1810000,
    3600000,
    7020000
  ];

  // 吐納基礎經驗 (from 人界 to 大羅, 人界部分套用化神)
  /*static const List<int> baseTuna = [
    4838,
    7203,
    10498,
    13407,
    24877,
    46378,
    85800,
    159000,
    334000
  ];*/
}