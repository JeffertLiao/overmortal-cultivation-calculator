class Rewards {
  final int perRun, rankFruit, rankSoul;
  final bool fruitPack, ticketPack, stopTicketsAtMax;
  Rewards get afterMax => ticketPack && stopTicketsAtMax
      ? Rewards(
          perRun: perRun,
          rankFruit: rankFruit,
          rankSoul: rankSoul,
          fruitPack: fruitPack)
      : this;
  const Rewards(
      {required this.perRun,
      this.rankFruit = 0,
      this.rankSoul = 0,
      this.fruitPack = false,
      this.stopTicketsAtMax = false,
      this.ticketPack = false});
  int get runs => ticketPack ? 5 : 3;
  int get wedFruit => runs * 3 + (fruitPack ? 6 : 0);
  int get wedSoul => runs * perRun;
  int get weeklyFruit => wedFruit + rankFruit;
  int get weeklySoul => wedSoul + rankSoul;
}

DateTime rewardDate(DateTime date, int weekday, {bool inclusive = false}) {
  final day = DateTime.utc(date.year, date.month, date.day);
  final offset = (weekday - day.weekday) % 7;
  return day.add(Duration(days: offset == 0 && !inclusive ? 7 : offset));
}

// 各資源只計入已發放的獎勵。整週跳算，最後一週再比較兩次發放。
class RewardCalendar {
  final Rewards rewards;
  final DateTime start, wed, sun;
  RewardCalendar(DateTime date, this.rewards, bool claimed)
      : start = DateTime.utc(date.year, date.month, date.day),
        wed = rewardDate(date, 3, inclusive: !claimed),
        sun = rewardDate(date, 7, inclusive: !claimed);
  int occurrences(DateTime first, DateTime until) =>
      until.isBefore(first) ? 0 : 1 + until.difference(first).inDays ~/ 7;
  int fruits(DateTime until) =>
      occurrences(wed, until) * rewards.wedFruit +
      occurrences(sun, until) * rewards.rankFruit;
  DateTime available(int required, int w, int s) {
    if (required <= 0) return start;
    if (w + s == 0) throw StateError('萬妖魄不足，請確認每場與每週排名獎勵。');
    final weeks = (required - 1) ~/ (w + s);
    final early = wed.isBefore(sun);
    final first = required - weeks * (w + s) <= (early ? w : s);
    final date = early == first ? wed : sun;
    if (weeks > 410000 || date.year > 9999)
      throw StateError('預計日期超過支援範圍，請檢查獎勵。');
    final result = date.add(Duration(days: 7 * weeks));
    if (result.year > 9999) throw StateError('預計日期超過支援範圍，請檢查獎勵。');
    return result;
  }

  DateTime ready(int fruit, int soul) {
    final a = available(fruit, rewards.wedFruit, rewards.rankFruit);
    final b = available(soul, rewards.wedSoul, rewards.rankSoul);
    return a.isAfter(b) ? a : b;
  }
}
