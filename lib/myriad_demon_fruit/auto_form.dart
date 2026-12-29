import 'costs.dart';
import 'package:flutter/material.dart';

import '../art.dart';
import '../source.dart';
import 'plan.dart';
import 'rewards.dart';

class AutoForm extends StatefulWidget {
  final AltarEntry altar;
  final FruitPlan? old;
  final String realm;
  final VoidCallback pickDate;
  const AutoForm(
      {super.key,
      required this.altar,
      required this.old,
      required this.realm,
      required this.pickDate});
  @override
  State<AutoForm> createState() => _AutoFormState();
}

class _AutoFormState extends State<AutoForm> {
  late final fields = <String, TextEditingController>{
    for (final e in {
      '萬妖果庫存': widget.old?.stock ?? 0,
      '萬妖魄庫存': widget.old?.souls ?? 0,
      '每場萬妖寶境取得萬妖魄': widget.old?.rewards.perRun,
      '排名萬妖果': widget.old?.rewards.rankFruit ?? 0,
      '排名萬妖魄': widget.old?.rewards.rankSoul ?? 0,
    }.entries)
      e.key: TextEditingController(text: e.value?.toString() ?? '')
  };
  late bool stopTickets = widget.old?.rewards.stopTicketsAtMax ?? false;
  late bool tickets = widget.old?.rewards.ticketPack ?? false;
  late bool pack = widget.old?.rewards.fruitPack ?? false;
  late bool claimed = widget.old?.claimed ?? false;
  @override
  void dispose() {
    for (final f in fields.values) {
      f.dispose();
    }
    super.dispose();
  }

  int? read(int i) {
    final v = int.tryParse(fields.values.elementAt(i).text.trim(), radix: 10);
    return v == null || v < 0 ? null : v;
  }

  Widget input(int i) {
    final name = fields.keys.elementAt(i);
    final controller = fields[name]!;
    return TextField(
        key: ValueKey(name),
        controller: controller,
        keyboardType: TextInputType.number,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
            labelText: name,
            border: const OutlineInputBorder(),
            errorText: controller.text.trim().isEmpty
                ? (i == 2 ? '必填' : null)
                : read(i) == null
                    ? '請輸入非負整數'
                    : null));
  }

  Widget pair(int i) => Row(children: [
        Expanded(child: input(i)),
        const SizedBox(width: 10),
        Expanded(child: input(i + 1))
      ]);
  Widget check(String title, bool value, ValueChanged<bool> change) =>
      CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(title),
          value: value,
          onChanged: (v) => setState(() => change(v!)));
  @override
  Widget build(BuildContext context) {
    final altar = widget.altar;
    final rewards = Rewards(
        perRun: read(2) ?? 0,
        rankFruit: read(3) ?? 0,
        rankSoul: read(4) ?? 0,
        fruitPack: pack,
        ticketPack: tickets,
        stopTicketsAtMax: tickets && stopTickets);
    const gap = SizedBox(height: 16);
    const bold =
        TextStyle(color: jade, fontSize: 16, fontWeight: FontWeight.bold);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      OutlinedButton.icon(
          onPressed: widget.pickDate,
          icon: const Icon(Icons.calendar_month),
          label: Text('起算遊戲日  ${altar.dateLabel}')),
      if ([3, 7].contains(altar.eatDate.weekday))
        check('起算日獎勵已包含在庫存', claimed, (v) => claimed = v),
      gap,
      pair(0),
      gap,
      const Text('週三 08:00 · 萬妖寶境與週禮包', style: bold),
      gap,
      input(2),
      check('萬妖果週禮包（＋6 顆）', pack, (v) => pack = v),
      check('萬妖令週禮包（＋2 場）', tickets, (v) => tickets = v),
      if (tickets) check('滿級後停止使用萬妖令', stopTickets, (v) => stopTickets = v),
      if (rewards.stopTicketsAtMax)
        Text(
            '滿級後每週三改為 3 場，共 ${rewards.afterMax.wedFruit} 顆果、${rewards.afterMax.wedSoul} 萬妖魄。'),
      Text(
          '${rewards.stopTicketsAtMax ? "升級期間" : ""}每週 ${rewards.runs} 場，每場 3 顆果。共 ${rewards.wedFruit} 顆果、${rewards.wedSoul} 萬妖魄。'),
      gap,
      const Text('週日 24:00（週一 00:00）· 排名結算', style: bold),
      gap,
      pair(3),
      gap,
      ...preview(rewards),
    ]);
  }

  @override
  void didUpdateWidget(AutoForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.altar.eatDate != widget.altar.eatDate) claimed = false;
  }

  List<Widget> preview(Rewards rewards) {
    final a = widget.altar;
    final first = firstStep(a);
    const gap = SizedBox(height: 12);
    List<int>? values;
    FruitPlan? plan;
    String? error;
    try {
      final costs = stageCosts(widget.realm, a);
      values = costs;
      if (read(2) != null &&
          List.generate(fields.length, (i) => i).every((i) =>
              fields.values.elementAt(i).text.trim().isEmpty ||
              read(i) != null)) {
        plan = generate(a, rewards, read(0) ?? 0, read(1) ?? 0, claimed, costs);
      }
    } on StateError catch (e) {
      error = e.message;
    }
    final result = plan;
    return [
      if (values != null)
        ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title:
                Text('升滿尚需 ${formatExp(values.reduce((a, b) => a + b))} 萬妖魄'),
            children: [
              for (int i = first; i < 6; i++)
                ListTile(
                    dense: true,
                    title: Text(targetLabel(i)),
                    trailing: Text('${formatExp(values[i])} 萬妖魄'))
            ]),
      gap,
      const Text('門檻果湊齊才吃，30 級吃完庫存，之後於週三 08:00 和週一 00:00 食用。'),
      gap,
      if (error != null) Text(error, style: const TextStyle(color: Colors.red)),
      if (result != null)
        Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: mint, borderRadius: BorderRadius.circular(14)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('食用排程 · ${result.meals.length} 筆',
                  style: const TextStyle(
                      color: jade, fontWeight: FontWeight.bold)),
              gap,
              Text(result.previewDetail),
              Text(result.weeklyLabel(widget.realm)),
              gap,
              Text(
                  '階段修為 ${formatExp(result.calculate(widget.realm).round())}（未含後續週獎勵）'),
            ])),
      gap,
      FilledButton(
          onPressed: result == null
              ? null
              : () => Navigator.pop<Entry>(context, result),
          child: Text(widget.old == null ? '加入排程' : '儲存排程')),
    ];
  }
}
