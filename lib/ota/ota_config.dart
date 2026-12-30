class OtaConfig {
  OtaConfig._();

  static const String versionUrl =
      'https://raw.githubusercontent.com/'
      'JeffertLiao/overmortal-cultivation-calculator/'
      'feature/ota/ota_test/version.json';

  static const Duration requestTimeout =
      Duration(seconds: 10);
}