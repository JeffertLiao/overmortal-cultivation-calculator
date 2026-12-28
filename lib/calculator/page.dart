import '../game_clock.dart';
import '../boat.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import '../art.dart';
import '../source.dart';
import 'normal_data.dart';
import 'calculator.dart';

class NormalPage extends StatefulWidget {
  final String realm, stage;
  final DateTime? start;
  final bool usedToday;
  final BoatConfig? shared;
  final NormalEntry? old;
  const NormalPage(
      {super.key,
      this.start,
      this.usedToday = true,
      required this.realm,
      required this.stage,
      this.old,
      this.shared});
  @override
  State<NormalPage> createState() => _NormalPageState();
}

class _NormalPageState extends State<NormalPage> {
  late final DateTime origin = widget.start ?? DateTime.now();
  final fields = <String, TextEditingController>{};
  late List<int> stars;
  late List<bool> owned;
  late bool mirrorTransformed;
  late bool beadEnabled, beadTransformed;
  late int beadStars;
  late String stone;
  late Refinement refinement;
  final selectedBuffs = <AbsorptionBuff>{};
  final enabled = [false, false],
      useAdd = [false, false],
      useFactor = [false, false];
  final tier = [0, 0];
  static const gap = SizedBox(height: 14);
  static const bold =
      TextStyle(color: jade, fontWeight: FontWeight.bold, fontSize: 17);

  @override
  void initState() {
    super.initState();
    final o = widget.old;
    stone = o?.stone ?? '無';
    stars = List<int>.of(o?.stars ?? [0, 0]);
    beadEnabled = o?.beadEnabled ?? false;
    beadTransformed = o?.beadTransformed ?? false;
    beadStars = o?.beadStars ?? 0;
    mirrorTransformed = o?.mirrorTransformed ?? false;
    owned = List<bool>.of(o?.owned ?? [false, false]);
    void init(String key, num? n) {
      fields[key] = TextEditingController(
          text: n == null
              ? ''
              : key == 'aura'
                  ? n.toStringAsFixed(2)
                  : n.toString().replaceFirst(RegExp(r'\.0$'), ''));
    }

    for (int i = 0; i < 2; i++) {
      final old = i == 0 ? o?.furnace : o?.seal;
      enabled[i] = old?.enabled ?? false;
      tier[i] = old?.tier ?? 0;
      useAdd[i] = old?.useAdd ?? false;
      useFactor[i] = old?.useFactor ?? false;
      init('add$i', old?.add ?? (i == 0 ? 6.75 : 4.5));
      init('factor$i', old?.factor ?? (i == 0 ? 1.18 : 1.15));
    }
    final ship = o?.boat ?? widget.shared;
    legacy = o != null &&
        o.boat == null &&
        o.absorptionSettings.buffs.containsKey(AbsorptionBuff.ship);
    init('boatLevel', ship?.level ?? 1);
    init('boatDay', ship?.day ?? gameDay(origin).weekday);
    init('boatXp', ship?.xp);
    weekly = ship?.weekly ?? true;
    claimed = ship?.claimed ?? false;
    init('days', o?.days);
    init('aura', o?.aura ?? 0);
    final saved = o?.absorptionSettings;
    refinement = saved?.refinement ?? Refinement.none;
    for (final buff in AbsorptionBuff.values) {
      final amount = saved?.buffs[buff];
      if (amount != null) selectedBuffs.add(buff);
      init(buff.name, amount);
    }
    init('bonus', o?.bonus ?? 100);
    init('times', o?.breaths ?? 0);
    init('red', o?.redExp ?? 0);
    for (int i = 0; i < NormalData.pillColors.length; i++) {
      init('q$i', o?.quantities[i] ?? 0);
      init('e$i', o?.pillExp[i] ?? 0);
    }
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  double value(String k) => double.tryParse(fields[k]!.text.trim()) ?? 0.0;
  Enhancement enhancement(int i) => Enhancement(
      enabled: enabled[i],
      tier: tier[i],
      useAdd: useAdd[i],
      useFactor: useFactor[i],
      add: value('add$i'),
      factor: double.tryParse(fields['factor$i']!.text) ?? 1);
  NormalEntry snapshot() {
    final boat = config;
    return NormalEntry(
      boat: boat,
      furnace: enhancement(0),
      seal: enhancement(1),
      days: int.tryParse(fields['days']!.text.trim(), radix: 10),
      aura: value('aura'),
      absorptionSettings: Absorption(widget.realm, widget.stage, refinement, {
        for (final b in selectedBuffs)
          if (b != AbsorptionBuff.ship || legacy) b: value(b.name),
        if (boat != null)
          AbsorptionBuff.ship: BoatState(boat, widget.realm).bonus,
      }),
      bonus: value('bonus'),
      breaths: value('times').toInt(),
      stone: stone,
      quantities: List.generate(
          NormalData.pillColors.length, (i) => value('q$i').toInt()),
      pillExp: List.generate(NormalData.pillColors.length, (i) => value('e$i')),
      redExp: value('red'),
      stars: stars,
      owned: owned,
      mirrorTransformed: mirrorTransformed,
      beadEnabled: beadEnabled,
      beadTransformed: beadTransformed,
      beadStars: beadStars,
    );
  }

  InputDecoration decoration(String label) => InputDecoration(
        labelText: label,
        isDense: true,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
      );

  Widget field(String key, String label, {String? unit, double? maximum}) {
    final integer = key.startsWith('boat') ||
        key == 'days' ||
        key == 'times' ||
        key.startsWith('q');
    void finish() {
      final c = fields[key]!;
      if (key == 'aura' && c.text.isNotEmpty) {
        c.text = value(key).toStringAsFixed(2);
      }
    }

    return TextField(
      key: ValueKey(key),
      controller: fields[key],
      keyboardType: TextInputType.numberWithOptions(decimal: !integer),
      decoration: decoration(label).copyWith(suffixText: unit),
      inputFormatters: [
        TextInputFormatter.withFunction((old, next) {
          if (next.text.isEmpty) return next;
          if (next.text.length > 15) return old;
          if (maximum != null && (double.tryParse(next.text) ?? 0) > maximum) {
            final limit = maximum.toInt().toString();
            return TextEditingValue(
                text: limit,
                selection: TextSelection.collapsed(offset: limit.length));
          }
          final pattern = integer
              ? (key == 'days' ? RegExp(r'^[1-9][0-9]*$') : RegExp(r'^[0-9]+$'))
              : (key == 'aura'
                  ? RegExp(r'^[0-9]*\.?[0-9]{0,2}$')
                  : RegExp(r'^[0-9]*\.?[0-9]*$'));
          return pattern.hasMatch(next.text) ? next : old;
        })
      ],
      onTap: () {
        final c = fields[key]!;
        if (double.tryParse(c.text) == 0) {
          c.selection =
              TextSelection(baseOffset: 0, extentOffset: c.text.length);
        }
      },
      onChanged: (_) => setState(() {}),
      onSubmitted: (_) => finish(),
      onTapOutside: (_) {
        finish();
        FocusScope.of(context).unfocus();
      },
    );
  }

  Widget pair(Widget left, Widget right, [String op = '×']) => Row(children: [
        Expanded(child: left),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(op, style: bold)),
        Expanded(child: right),
      ]);

  Widget section(String title, double? amount, List<Widget> body) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xffcadbd5))),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(title, style: bold),
            const SizedBox(width: 8),
            Expanded(
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                        amount == null || !amount.isFinite
                            ? '—'
                            : '${formatExp(amount.round())} / 天',
                        style: bold))),
          ]),
          gap,
          ...body,
        ]),
      );

  Widget dropdown<T>(String label, T selected, Map<T, String> options,
          ValueChanged<T>? change) =>
      InputDecorator(
        decoration: decoration(label),
        child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
          isDense: true,
          isExpanded: true,
          value: selected,
          items: [
            for (final e in options.entries)
              DropdownMenuItem<T>(value: e.key, child: Text(e.value))
          ],
          onChanged: change == null
              ? null
              : (v) {
                  if (v != null) change(v);
                },
        )),
      );

  bool weekly = true, claimed = false, legacy = false;
  bool get automatic =>
      selectedBuffs.contains(AbsorptionBuff.ship) &&
      AbsorptionBuff.ship.available(widget.realm) &&
      !legacy;
  int get level => int.tryParse(fields['boatLevel']!.text) ?? 0;
  int get day => int.tryParse(fields['boatDay']!.text) ?? 0;
  List<int> get costs => costsFor(widget.realm);
  String? get boatError {
    if (!automatic) return null;
    if (level < 1 || level > costs.length + 1)
      return '仙舟等級請填 1～${costs.length + 1}';
    if (day < 1 || day > 56) return '賽季日請填 1～56';
    if ((day - 1) % 7 + 1 != gameDay(origin).weekday)
      return '每日 08:00 換日，請填 ${[
        for (int i = gameDay(origin).weekday; i <= 56; i += 7) i
      ].join("、")} 其中一天';
    if (level <= costs.length && value('boatXp') >= costs[level - 1])
      return '本級經驗須小於 ${formatExp(costs[level - 1])}';
    return null;
  }

  BoatConfig? get config => !automatic || boatError != null
      ? null
      : BoatConfig(level, day,
          xp: level > costs.length ? 0 : value('boatXp').toInt(),
          weekly: weekly,
          claimed: weekly && day % 7 == 1 && claimed);

  Widget boatPanel(NormalEntry m) {
    final realm = widget.realm;
    final key = Absorption.realmKey(realm);
    final boat = m.boat == null ? null : BoatState(m.boat!, realm);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (legacy) ...[
        field('ship', '舊存檔固定增幅', unit: '%', maximum: 85),
        TextButton(
            onPressed: () => setState(() => legacy = false),
            child: const Text('改用仙舟自動升級')),
      ] else ...[
        pair(field('boatLevel', '仙舟等級'), field('boatDay', '賽季第幾日'), ''),
        const SizedBox(height: 6),
        Text(
            '1～${costs.length + 1} 級 · 每期 56 天，第 1 天從週一 08:00 開始。所有啟用仙舟的方案共用起始進度。',
            style: const TextStyle(fontSize: 13, color: jade)),
        if (key == '太乙' || key == '大羅')
          Text('升級經驗暫估為金仙 × ${key == "太乙" ? "1.8" : "3.24"}'),
        if (level >= 1 && level <= costs.length) ...[
          gap,
          field('boatXp', '本級已累積經驗（選填）')
        ],
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text('每週一 08:00 領取 ${formatExp(boatGift(realm))} 仙舟經驗'),
            value: weekly,
            onChanged: (v) => setState(() => weekly = v!)),
        if (weekly && day % 7 == 1)
          CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('本週一已領取，起始進度已包含獎勵'),
              value: claimed,
              onChanged: (v) => setState(() => claimed = v!)),
        if (boatError != null)
          Text(boatError!,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (boat != null)
          Material(
              color: mint,
              borderRadius: BorderRadius.circular(12),
              child: ExpansionTile(
                title: Text(boatLabel(boat.level), style: bold),
                subtitle: Text(
                    '本期第 $day 天 · ${boat.capped ? "已滿級" : "經驗 ${formatExp(boat.xp.floor())} / ${formatExp(costs[boat.level - 1])}"}'),
                childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                      '起始每日仙舟經驗 ${formatExp(m.shipExperience(realm).round())}'),
                  Text(
                      '打坐 ${formatExp(m.meditation.round())} ＋ 合道爐 ${formatExp(m.furnaceExp.round())}'),
                  Text(
                      '納晶石（含納靈印）${formatExp(m.crystal.round())} ＋ 吐納 ${formatExp(m.breathing(realm).round())}'),
                  const Divider(),
                  const Text('本期升級預覽', style: bold),
                  const Text('依這筆方案與目前主修階段推估，實際進度以首頁模擬為準。'),
                  ...preview(m),
                  const Divider(),
                  for (int i = 1; i <= costs.length + 1; i++)
                    Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                            '${boatLabel(i)}  ·  ${i > costs.length ? "滿級" : "下級需 ${formatExp(costs[i - 1])}"}',
                            style: i == boat.level
                                ? const TextStyle(
                                    color: jade, fontWeight: FontWeight.bold)
                                : null))
                ],
              )),
      ]
    ]);
  }

  List<Widget> preview(NormalEntry m) {
    final b = BoatState(m.boat!, widget.realm);
    final rows = <Widget>[];
    double t = gameFraction(origin);
    double reset = widget.usedToday ? 1 : t;
    int last = 0;
    while (t < 57 - day) {
      if (t >= reset) {
        b.advance(t, m.breathing(widget.realm));
        reset = t.floor() + 1.0;
      }
      if (last != b.level)
        rows.add(Text('${atDay(resetAt(origin), t)} · ${boatLabel(b.level)}'));
      last = b.level;
      if (b.capped) break;
      final speed =
          m.forMain(widget.realm, widget.stage, shipRate: b.bonus).shipFlow;
      final span = b.next(t, speed).clamp(0.0, reset - t).toDouble();
      t += span;
      b.advance(t, speed * span);
    }
    return rows;
  }

  Widget absorptionPanel(NormalEntry m) {
    final a = m.absorptionSettings;
    final available =
        AbsorptionBuff.values.where((b) => b.available(widget.realm));
    String pct(num n) => '${n.toStringAsFixed(2)}%';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      dropdown<Refinement>(
          '起始精進',
          refinement,
          {
            for (final r in Refinement.values)
              r: r == Refinement.none ? '無' : '${r.label}（+${r.points}%）',
          },
          (r) => setState(() => refinement = r)),
      const SizedBox(height: 6),
      Text(
          refinement != Refinement.none && a.extra == 0
              ? '主修${widget.stage}不適用此精進，本次加成為 0%。'
              : '完美僅前期生效，半步適用前期與中期。',
          style: const TextStyle(fontSize: 13, color: jade)),
      gap,
      const Text('模擬時依主修階段換算吸收率，達完美、半步後自動套用 +20%、+40%，兩者不疊加。',
          style: TextStyle(fontSize: 13, color: jade)),
      gap,
      const Text('吸收率增益（可複選）', style: TextStyle(fontWeight: FontWeight.bold)),
      Wrap(spacing: 12, children: [
        for (final b in available)
          FilterChip(
            key: ValueKey('enable-${b.name}'),
            label: Text(b.label),
            selected: selectedBuffs.contains(b),
            onSelected: (v) => setState(() {
              if (v) {
                selectedBuffs.add(b);
              } else {
                selectedBuffs.remove(b);
              }
            }),
          ),
      ]),
      for (final b in available)
        if (selectedBuffs.contains(b)) ...[
          gap,
          if (b == AbsorptionBuff.ship)
            boatPanel(m)
          else
            field(b.name, '${b.label}（上限 ${b.max.toInt()}%）',
                unit: '%', maximum: b.max),
        ],
      gap,
      Container(
        decoration:
            BoxDecoration(color: mint, borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('（境界吸收率 ＋ 精進）×（1 ＋ 增益）',
              style: TextStyle(fontSize: 13, color: jade)),
          Text('（${pct(a.base)} ＋ ${a.extra}%）×（1 ＋ ${pct(a.bonus)}）'),
          const SizedBox(height: 6),
          Text('吸收率  ${pct(a.rate)}', style: bold),
          Text('打坐修練速度  ${m.speed.toStringAsFixed(2)}', style: bold),
        ]),
      ),
    ]);
  }

  Widget upgrade(int i, NormalEntry m) {
    final furnace = i == 0;
    final name = furnace ? '合道爐' : '納靈印';
    final rates = furnace ? NormalData.furnaceRates : NormalData.sealRates;
    final effect = furnace ? m.furnace : m.seal;
    final rate = furnace ? effect.furnaceRate : effect.stoneRate(stone);
    String pct(double v) => '${(v * 100).toStringAsFixed(2)}%';
    Widget toggle(String label, bool checked, ValueChanged<bool> change) =>
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(label),
            value: checked,
            onChanged: (v) => setState(() => change(v ?? false)));
    final formula = furnace
        ? '(${rates[tier[i]]}% + ${pct(effect.extra)}) × ${effect.multiplier}'
        : '(${pct(NormalData.stoneRates[stone]!)} + ${pct(effect.extra)}) × ${effect.multiplier} × (1 + ${rates[tier[i]]}%)';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Divider(height: 22),
      toggle(furnace ? '啟用紫闕合道爐' : '啟用納靈印', enabled[i], (v) => enabled[i] = v),
      if (enabled[i]) ...[
        gap,
        dropdown<int>(
            '${name}星級',
            tier[i],
            {
              for (int n = 0; n < rates.length; n++)
                n: '${NormalData.tiers[n]}（${rates[n]}%）'
            },
            (v) => setState(() => tier[i] = v)),
        toggle(furnace ? '鍛靈① · 加成' : '鍛靈① · 繼承修煉速度', useAdd[i],
            (v) => useAdd[i] = v),
        if (useAdd[i]) field('add$i', furnace ? '加成' : '吸收率加成', unit: '%'),
        toggle(furnace ? '鍛靈② · 倍率' : '鍛靈② · 靈氣吸收提升', useFactor[i],
            (v) => useFactor[i] = v),
        if (useFactor[i]) field('factor$i', '倍率', unit: '×'),
        gap,
        Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: mint, borderRadius: BorderRadius.circular(12)),
            child: !furnace && stone == '無'
                ? const Text('請先選擇納靈石品質。未裝備時收益為 0。')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                        Text('$formula ＝ ${pct(rate)}'),
                        const SizedBox(height: 6),
                        Text(
                            '${furnace ? "輔修額外收益" : "納靈石總收益"}  ${formatExp((furnace ? m.furnaceExp : m.crystal).round())} / 天',
                            style: const TextStyle(
                                color: jade, fontWeight: FontWeight.bold))
                      ]))
      ]
    ]);
  }

  Widget bead(NormalEntry item) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(height: 22),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('啟用逆塵珠'),
            value: beadEnabled,
            onChanged: (v) => setState(() => beadEnabled = v ?? false),
          ),
          if (beadEnabled) ...[
            gap,
            dropdown<int>(
                '逆塵珠星級',
                beadStars,
                {for (int n = 0; n <= 5; n++) n: '$n 星'},
                (v) => setState(() => beadStars = v)),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('逆塵珠幻化'),
              value: beadTransformed,
              onChanged: (v) => setState(() => beadTransformed = v ?? false),
            ),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: mint, borderRadius: BorderRadius.circular(12)),
              child: Text('輔修額外收益  ${formatExp(item.beadExp.round())} / 天',
                  style: const TextStyle(
                      color: jade, fontWeight: FontWeight.bold)),
            ),
          ],
        ],
      );

  Widget mirrorDetails() {
    final info = NormalCalculator.mirror(
      stars[1],
      transformed: mirrorTransformed,
    );
    final bonus = info.multiplier == 1 ? '' : ' × 1.15';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          key: const ValueKey('mirrorTransformed'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('雙星鏡幻化'),
          subtitle: const Text('額外減耗 10%，與星級減耗相加'),
          value: mirrorTransformed,
          onChanged: (v) => setState(() => mirrorTransformed = v ?? false),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: mint,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '每日能量 ${info.energy.toStringAsFixed(1)} ÷ 每顆消耗 ${info.cost}$bonus'
            ' ＝ ${info.yieldPerDay.toStringAsFixed(2)} 顆／天'
            '${stars[1] == 5 ? "\n五星已計入 15% 不耗能效果" : ""}',
            style: const TextStyle(color: jade),
          ),
        ),
      ],
    );
  }

  Widget treasure(int i, NormalEntry item) => Column(children: [
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(NormalData.relicNames[i]),
            value: owned[i],
            onChanged: (v) => setState(() => owned[i] = v ?? false)),
        pair(
            dropdown<int>(
                '星級',
                stars[i],
                {for (int n = 0; n <= 5; n++) n: '$n 星'},
                owned[i] ? (n) => setState(() => stars[i] = n) : null),
            TextFormField(
              key: ValueKey('yield-$i-${item.expected(i)}'),
              readOnly: true,
              initialValue: item.expected(i).toStringAsFixed(2),
              decoration: decoration('期望顆數'),
            ),
            ''),
        if (i == 1 && owned[i]) mirrorDetails(),
      ]);

  @override
  Widget build(BuildContext context) {
    final m = snapshot();
    final realm = widget.realm;
    return Scaffold(
      appBar: AppBar(title: Text(widget.old == null ? '新增每日修為選單' : '編輯每日修為選單')),
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Column(children: [
          Expanded(
              child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: mint, borderRadius: BorderRadius.circular(16)),
                      child: Row(children: [
                        symbol(null),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(
                                '主修 · ${realmLabel(realm)}${widget.stage}',
                                style: bold)),
                        SizedBox(width: 92, child: field('days', '天數')),
                      ])),
                  const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                          '每日 08:00 換日，首日算到下次重置。天數可留空。模擬會先依序計入有天數的項目，再以所有留空項目的每日合計持續修練。')),
                  section('打坐修練', m.meditation, [
                    field('aura', '洞府靈氣'),
                    gap,
                    absorptionPanel(m),
                    upgrade(0, m),
                    bead(m),
                  ]),
                  section('吐納', m.breathing(realm), [
                    pair(field('bonus', '吐納加乘', unit: '%'),
                        field('times', '額外吐納次數')),
                    gap,
                    const Text(
                        '已計入每日基礎 ${NormalData.baseBreaths} 次，只需填寫額外次數。\n吐納加乘已包含基礎100%，直接填入額外加乘即可。'),
                  ]),
                  section('每日丹藥', m.pills, [
                    for (int i = 0; i < NormalData.pillColors.length; i++) ...[
                      if (i > 0) gap,
                      Row(children: [
                        Text('${NormalData.pillColors[i]}丹  '),
                        Expanded(
                            child:
                                pair(field('q$i', '數量'), field('e$i', '每顆經驗'))),
                      ]),
                    ],
                  ]),
                  section('納靈石', m.crystal, [
                    dropdown<String>(
                        '品質',
                        stone,
                        {
                          for (final e in NormalData.stoneRates.entries)
                            e.key: '${e.key}  ·  ${(e.value * 100).round()}%',
                        },
                        (s) => setState(() => stone = s)),
                    gap,
                    const Text('依每日打坐經驗計算，假設每日吃滿。'),
                    upgrade(1, m),
                  ]),
                  section('至寶紅丹', m.relics, [
                    field('red', '每顆紅丹經驗（兩件共用）'),
                    treasure(0, m),
                    treasure(1, m),
                  ]),
                ]),
          )),
          Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                      Text(
                          '${automatic ? "起始" : ""}每日 ${formatExp(m.daily(realm).round())}'),
                      FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                              automatic || !m.recurring
                                  ? "實際收益請於首頁計算"
                                  : m.recurring
                                      ? '每日持續收益'
                                      : '${m.count} 天合計 ${formatExp(m.calculate(realm).round())}',
                              style: bold)),
                    ])),
                const SizedBox(width: 8),
                FilledButton(
                    onPressed: boatError != null
                        ? null
                        : () {
                            Navigator.pop<Entry>(context, m);
                          },
                    child: Text(widget.old == null ? '加入清單' : '儲存變更')),
              ])),
        ]),
      ))),
    );
  }
}
