// 用 UTC 欄位保存遊戲鐘面，避免跨日運算受裝置夏令時間影響。
DateTime wall(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day, d.hour, d.minute);
DateTime gameDay(DateTime d) {
  final a = wall(d).subtract(const Duration(hours: 8));
  return DateTime.utc(a.year, a.month, a.day);
}

DateTime resetAt(DateTime d) => gameDay(d).add(const Duration(hours: 8));
double gameFraction(DateTime d) =>
    wall(d).difference(resetAt(d)).inMinutes / 1440;
String stamp(DateTime d) => d
    .toIso8601String()
    .substring(0, 16)
    .replaceAll('-', '/')
    .replaceAll('T', ' ');
String atDay(DateTime base, double time) => time > 2900000
    ? '第 ${time.floor() + 1} 天'
    : stamp(base.add(Duration(minutes: (time * 1440 + 1e-7).floor())));
