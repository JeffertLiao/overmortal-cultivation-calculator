import '../game_clock.dart';
import 'auto_form.dart';
import 'plan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../art.dart';
import '../source.dart';
import 'spirit_altar_data.dart';
import 'calculator.dart';

class AltarPage extends StatefulWidget {
  final DateTime? start;
  final String realm;
  final AltarEntry? old;
  final FruitPlan? plan;
  const AltarPage(
      {super.key, this.start, required this.realm, this.old, this.plan});

  @override
  State<AltarPage> createState() => _AltarPageState();
}

class _AltarPageState extends State<AltarPage> {
  late bool automatic;
  late String grade;
  late DateTime eatDate;
  late TimeOfDay mealTime;
  Future<void> pickTime() async {
    final t = await showTimePicker(context: context, initialTime: mealTime);
    if (mounted && t != null) setState(() => mealTime = t);
  }

  Future<void> pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      currentDate: today,
      initialDate: eatDate,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: automatic ? '排程起算日' : '萬妖果食用日期',
      cancelText: '取消',
      confirmText: '確定',
    );
    if (mounted && selected != null) setState(() => eatDate = selected);
  }

  late bool maxRealm;
  late List<int> levels;
  late TextEditingController quantity;
  static const labels = ['修為', '品質', '靈湧'];

  @override
  void initState() {
    super.initState();
    final old = widget.old;
    automatic = widget.plan != null || old == null;
    final now = widget.start ?? DateTime.now();
    final day = automatic ? gameDay(now) : now;
    eatDate = old?.eatDate ?? DateTime(day.year, day.month, day.day);
    final mins =
        old?.minute ?? (old == null ? now.hour * 60 + now.minute : 480);
    mealTime = TimeOfDay(hour: mins ~/ 60, minute: mins % 60);
    grade = old?.grade ?? '白';
    maxRealm = old?.maxRealm ?? false;
    levels = [old?.cultivation ?? 0, old?.quality ?? 0, old?.surge ?? 0];
    quantity = TextEditingController(text: old?.count.toString() ?? '1');
  }

  @override
  void dispose() {
    quantity.dispose();
    super.dispose();
  }

  int get tier => SpiritAltarData.spiritPurificationPlatform.indexOf(grade);
  int get min => tier == 0 ? 0 : (tier - 1) * 5 + 1;
  int get max => (tier + 1) * 5;

  void selectGrade(String? value) {
    if (value == null) return;
    setState(() {
      grade = value;
      levels = [
        for (int i = 0; i < 3; i++)
          i < SpiritAltarCalculator.unlockedCount(grade)
              ? levels[i].clamp(min, max).toInt()
              : 0
      ];
    });
  }

  Widget level(int i) => InputDecorator(
        decoration: InputDecoration(
            labelText: labels[i],
            border: const OutlineInputBorder(),
            isDense: true),
        child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
          isExpanded: true,
          isDense: true,
          value: levels[i],
          items: [
            for (int n = min; n <= max; n++)
              DropdownMenuItem(value: n, child: Text('$n'))
          ],
          onChanged: (n) {
            if (n != null) setState(() => levels[i] = n);
          },
        )),
      );

  @override
  Widget build(BuildContext context) {
    final item = AltarEntry(int.tryParse(quantity.text) ?? 0, grade, levels[0],
        levels[1], levels[2], maxRealm,
        minute: automatic ? null : mealTime.hour * 60 + mealTime.minute,
        eatDate: eatDate);
    final error = item.error;
    final realm = widget.realm;
    const gap = SizedBox(height: 18);
    return Scaffold(
      appBar:
          AppBar(title: Text(widget.old == null ? '新增萬妖果計算選單' : '編輯萬妖果計算選單')),
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: mint, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              symbol(grade),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('主修 · ${realmLabel(realm)}',
                        style: const TextStyle(
                            color: jade,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const Text('隨首頁主修境界更新'),
                  ])),
            ]),
          ),
          gap,
          SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('自動排程')),
                ButtonSegment(value: false, label: Text('手動食用')),
              ],
              selected: {
                automatic
              },
              onSelectionChanged: (s) => setState(() {
                    automatic = s.first;
                    if (widget.old == null) {
                      final now = widget.start ?? DateTime.now();
                      final d = automatic ? gameDay(now) : now;
                      eatDate = DateTime(d.year, d.month, d.day);
                    }
                  })),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('主修境界與位面最高境界相同'),
            subtitle: const Text('符合時修為 × 1.5'),
            value: maxRealm,
            onChanged: (v) => setState(() => maxRealm = v ?? false),
          ),
          gap,
          InputDecorator(
            decoration: const InputDecoration(
                labelText: '化靈台', border: OutlineInputBorder()),
            child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
              value: grade,
              isExpanded: true,
              isDense: true,
              items: [
                for (final g in SpiritAltarData.spiritPurificationPlatform)
                  DropdownMenuItem(value: g, child: Text('$g色'))
              ],
              onChanged: selectGrade,
            )),
          ),
          gap,
          Row(children: [
            for (int i = 0; i < item.unlocked; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: level(i)),
            ],
          ]),
          const SizedBox(height: 6),
          Text('${grade}色屬性範圍 $min～$max 級。切換顏色時，超出範圍的等級會調整至最近的有效值。'),
          gap,
          if (automatic)
            AutoForm(
                altar: item, old: widget.plan, realm: realm, pickDate: pickDate)
          else ...[
            OutlinedButton.icon(
              onPressed: pickDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text('食用日期  ${item.dateLabel}'),
            ),
            OutlinedButton.icon(
                onPressed: pickTime,
                icon: const Icon(Icons.schedule),
                label: Text('食用時間  ${item.timeLabel.split(" ").last}')),
            gap,
            TextField(
              controller: quantity,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                  labelText: '萬妖果數量',
                  suffixText: '顆',
                  border: const OutlineInputBorder(),
                  errorText: error),
              onChanged: (_) => setState(() {}),
            ),
            gap,
            if (error == null) ...[
              const Text('本筆期望修為'),
              SelectableText(formatExp(item.calculate(realm).round()),
                  style: const TextStyle(
                      color: jade, fontWeight: FontWeight.bold, fontSize: 26)),
              Text('每顆基礎修為  ${formatExp(item.baseExp(realm))}'),
              Text('每顆非靈湧期望修為  ${item.perFruit(realm).toStringAsFixed(2)}'),
              if (item.unlocked == 3)
                Text('靈湧期望倍率  × ${item.multiplier.toStringAsFixed(4)}'),
              gap,
            ],
            FilledButton(
              onPressed: error == null
                  ? () => Navigator.pop<Entry>(context, item)
                  : null,
              child: Text(widget.old == null ? '加入清單' : '儲存變更'),
            ),
          ],
        ]),
      ))),
    );
  }
}
