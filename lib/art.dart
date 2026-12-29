import 'game_clock.dart';
import 'simulation.dart';
import 'source.dart';
import 'package:flutter/material.dart';

// 僅縮短境界名稱，保留選單值與計算用鍵值。
String realmLabel(String text) {
  for (final realm in stageExp.keys) {
    if (text.contains(realm)) {
      return text.replaceAll(realm, realm.substring(0, realm.length - 1));
    }
  }
  return text;
}

const jade = Color(0xff005640);
const mint = Color(0xffeff8f3);
const grades = {
  '白': 'assets/altar_white.png',
  '綠': 'assets/altar_green.png',
  '藍': 'assets/altar_blue.png',
  '紫': 'assets/altar_purple.png',
  '金': 'assets/altar_gold.png',
  '紅': 'assets/altar_red.png',
};

Widget symbol(String? grade) => ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.asset(
        grades[grade] ?? 'assets/cultivation.png',
        width: 52,
        height: 52,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );

class SummaryCard extends StatefulWidget {
  final Widget? clock;
  final Forecast? forecast;
  final VoidCallback invalidate;
  final void Function(String realm, String stage)? onMainRealmChanged;
  static const defaultRealm = '真仙境';
  const SummaryCard(
      {super.key,
      this.clock,
      required this.forecast,
      required this.invalidate,
      this.onMainRealmChanged});

  @override
  State<SummaryCard> createState() => SummaryCardState();
}

class SummaryCardState extends State<SummaryCard>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const names = paths;
  final realms = List.filled(3, SummaryCard.defaultRealm);
  final stages = List.filled(3, '前期');
  final inputs = List.generate(3, (_) => TextEditingController());
  Goal goal = Goal.full;
  List<int> gaps = const [];
  String get realm => realms.first;

  @override
  void dispose() {
    for (final input in inputs) {
      input.dispose();
    }
    super.dispose();
  }

  void checkPercentage(int i) {
    final c = inputs[i];

    // 允許完全清空
    if (c.text.trim().isEmpty) {
      return;
    }

    final v = double.tryParse(c.text.trim());

    if (v == null || !v.isFinite) {
      c.clear();
    } else if (v > 1000) {
      c.text = '1000';
    } else if (v < 0) {
      c.text = '0';
    }

    setState(() {});
  }

  InputDecoration box() => InputDecoration(
        filled: true,
        fillColor: Colors.white.withAlpha(235),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xffbed8cd))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: jade)),
      );

  Widget menu(String label, String value, Iterable<String> options,
          double width, ValueChanged<String> select) =>
      Semantics(
        label: label,
        child: SizedBox(
            width: width,
            child: InputDecorator(
              decoration: box(),
              child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                value: value,
                isDense: true,
                isExpanded: true,
                iconSize: 18,
                style: const TextStyle(
                    fontSize: 15, color: jade, fontWeight: FontWeight.w600),
                items: [
                  for (final s in options)
                    DropdownMenuItem(
                        value: s,
                        child: FittedBox(
                            fit: BoxFit.scaleDown, child: Text(realmLabel(s))))
                ],
                onChanged: (s) {
                  if (s != null && s != value) {
                    setState(() => select(s));
                    widget.invalidate();
                  }
                },
              )),
            )),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final result = widget.forecast;
    final days = result?.days;
    const label =
        TextStyle(color: jade, fontSize: 15, fontWeight: FontWeight.w600);

    return Material(
      clipBehavior: Clip.antiAlias,
      color: mint,
      borderRadius: BorderRadius.circular(20),
      child: Stack(children: [
        Positioned.fill(
            child: Align(
                alignment: Alignment.centerRight,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(
                    colors: [Colors.transparent, Colors.white],
                  ).createShader(r),
                  child: Image.asset('assets/background.png',
                      width: 210,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true),
                ))),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            child: LayoutBuilder(builder: (context, limits) {
              final small = limits.maxWidth < 420;
              final gap = small ? 4.0 : 8.0;
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < names.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      Wrap(
                          spacing: gap,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text('${names[i]}：', style: label),
                            menu('${names[i]}大境界', realms[i], stageExp.keys,
                                small ? 84 : 108, (s) {
                              if (realms[i] == s) return;
                              realms[i] = s;
                              if (i == 0) {
                                goal = Goal.full;
                                widget.onMainRealmChanged?.call(s, stages[0]);
                              }
                            }),
                            menu('${names[i]}階段', stages[i], phases,
                                small ? 69 : 86, (s) {
                              stages[i] = s;
                              if (i == 0)
                                widget.onMainRealmChanged?.call(realms[0], s);
                            }),
                            SizedBox(
                                width: small ? 88 : 100,
                                child: TextField(
                                  key: ValueKey(names[i]),
                                  controller: inputs[i],
                                  style: label,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: box().copyWith(
                                      suffix: const Text('%'),
                                      hintText: '0–1000'),
                                  onChanged: (_) {
                                    widget.invalidate(); /*setState(() {});*/
                                  },
                                  onSubmitted: (_) => checkPercentage(i),
                                  onTapOutside: (_) {
                                    FocusScope.of(context).unfocus();
                                    checkPercentage(i);
                                  },
                                )),
                          ]),
                      if ((double.tryParse(inputs[i].text) ?? 0) > 100)
                        Text(
                            '折算後 · ${realmLabel(progressLabel(progressExp(realms[i], stages[i], double.parse(inputs[i].text))))}',
                            style: const TextStyle(color: jade, fontSize: 13)),
                    ],
                    const Divider(height: 24, color: Color(0xffc9ded5)),
                    Wrap(
                        spacing: gap,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                              days == null
                                  ? '目標'
                                  : days == 0
                                      ? '已抵達'
                                      : '預計 ${result!.waitLabel} 內抵達',
                              style: label),
                          menu(
                              '目標修為',
                              targetNames(realm)[goal]!,
                              targetNames(realm).values,
                              small ? 113 : 136,
                              (s) => goal = targetNames(realm)
                                  .entries
                                  .firstWhere((e) => e.value == s)
                                  .key),
                          const Text('修為', style: label),
                        ]),
                    const SizedBox(height: 8),
                    Text(realmLabel(goalHint(realm, goal)),
                        style: const TextStyle(color: jade)),
                    if (widget.clock != null) widget.clock!,
                    if (result != null) ...[
                      const SizedBox(height: 8),
                      if (result.deadline case final int n)
                        Text(
                            '計畫共 $n 天 · 截至 ${atDay(resetAt(result.start), n.toDouble())}'),
                      if (days == 0)
                        const Text('已達成設定目標', style: label)
                      else if (days == null)
                        Text('未達標 · 經驗缺口 ${formatExp(result.shortfall)}',
                            style:
                                label.copyWith(color: const Color(0xff974624)))
                      else if (result.arrival != null)
                        Text('預計達標時間 ${result.arrival}', style: label)
                      else
                        Text('預計第 $days 天達標', style: label),
                      const SizedBox(height: 6),
                      Text('起始差額 ${formatExp(result.need)}'),
                      for (int i = 0; i < gaps.length; i++)
                        Text('${names[i]} · 起始缺口 ${formatExp(gaps[i])}'),
                      if (result.deadline == null && result.recurring > 0)
                        Text('末段每日收益 ${formatExp(result.recurring.round())}'),
                      if (result.changes.isNotEmpty)
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: const Text('修練順序與吸收率',
                              style: TextStyle(color: jade)),
                          children: [
                            if (result.changes.length >= 300)
                              const Text('僅顯示前 300 筆變化'),
                            for (final line in result.changes)
                              Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(line)),
                          ],
                        ),
                      if (result.afterDeadline > 0)
                        Text('未計入計畫結束後的萬妖果 ${result.afterDeadline} 筆。'),
                      if (result.ignored > 0)
                        Text('已略過 ${result.ignored} 筆過去日期的萬妖果。'),
                    ],
                  ]);
            })),
      ]),
    );
  }
}
