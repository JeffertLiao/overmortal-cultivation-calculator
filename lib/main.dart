import 'boat.dart';
import 'game_clock.dart';
import 'occ/model.dart';
import 'occ/transfer.dart';
import 'myriad_demon_fruit/plan.dart';
import 'simulation.dart';
import 'myriad_demon_fruit/page.dart';
import 'package:flutter/material.dart';
import 'art.dart';
import 'calculator/page.dart';
import 'source.dart';

//For OTA Test
//import 'ota/ota_version.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // OTA Version Test Start
  //final version = await OtaVersion.getLocalVersion();

  //debugPrint('[OTA] Version Name: ${version.versionName}');
  //debugPrint('[OTA] Build Number: ${version.buildNumber}');
  //debugPrint('[OTA] Package Name: ${version.packageName}');
  // OTA Version Test End

  runApp(const CalculatorApp());
}

class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: '一念逍遙-計算助手',
        theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: Colors.white,
            colorScheme:
                ColorScheme.fromSeed(seedColor: jade).copyWith(primary: jade)),
        home: const HomePage(),
      );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool usedToday = true;
  DateTime? custom;
  DateTime get start => custom ?? DateTime.now();
  Future<void> pickStart() async {
    final d = await showDatePicker(
        context: context,
        initialDate: start,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100));
    if (!mounted || d == null) return;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(start));
    if (mounted && t != null)
      change(() => custom = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  final items = <Entry>[];
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  int? total;
  final summary = GlobalKey<SummaryCardState>();
  Forecast? forecast;
  bool get fruitOnly =>
      items.any((e) => e is FruitPlan) && !items.any((e) => e is NormalEntry);
  bool get hasDaily =>
      fruitOnly || items.whereType<NormalEntry>().any((e) => e.recurring);

  bool transferring = false;
  Future<void> transfer(bool importing) async {
    if (transferring) return;
    transferring = true;
    void notify(String text) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(text)));
    }

    try {
      final c = summary.currentState!;
      if (!importing) {
        final msg = await exportOcc(
            context,
            Occ(c.realms, c.stages, c.inputs.map((v) => v.text).toList(),
                c.goal, items,
                custom: custom, usedToday: usedToday));
        if (msg != null) notify(msg);
        return;
      }
      final state = await importOcc(context);
      if (!mounted || state == null) return;
      final card = summary.currentState!;
      FocusScope.of(context).unfocus();
      setState(() {
        card.realms.setAll(0, state.realms);
        card.stages.setAll(0, state.stages);
        for (int i = 0; i < 3; i++) {
          card.inputs[i].text = state.percent[i];
        }
        custom = state.custom;
        usedToday = state.usedToday;
        card.goal = state.goal;
        card.gaps = const [];
        mainRealm = card.realm;
        mainStage = card.stages.first;
        items
          ..clear()
          ..addAll(state.entries);
        forecast = null;
        total = items.isEmpty ? 0 : null;
      });
      scroll.jumpTo(0);
      notify('已匯入 ${items.length} 筆，按「計算」更新結果');
    } on FormatException catch (e) {
      notify(e.message);
    } catch (_) {
      notify('無法讀寫存檔，請檢查檔案格式或儲存位置。');
    } finally {
      transferring = false;
    }
  }

  void invalidate() {
    if (forecast != null)
      setState(() {
        forecast = null;
        total = null;
      });
  }

  void runCalculation() {
    FocusScope.of(context).unfocus();
    scroll.jumpTo(0);
    for (final plan in items.whereType<FruitPlan>()) {
      if (plan.error != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(plan.error!)));
        return;
      }
    }
    if (items.isEmpty) {
      setState(() => total = sum());
      return;
    }
    final card = summary.currentState!;
    final percentages = <double>[];
    final limits = requiredStages(mainRealm, card.goal);
    for (int i = 0; i < limits.length; i++) {
      final text = card.inputs[i].text.trim();
      final v = text.isEmpty ? 0.0 : double.tryParse(text);
      if (v == null || !v.isFinite || v < 0 || v > 1000) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('${paths[i]}進度請填 0～1000%。')));
        return;
      }
      percentages.add(v);
    }
    final origin = start;
    for (final e in items.whereType<NormalEntry>()) {
      if (e.boat != null &&
          (e.boat!.day - 1) % 7 + 1 != gameDay(origin).weekday &&
          costsFor(mainRealm).isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('仙舟賽季日與起算時間不符。請依 08:00 換日更新仙舟進度。')));
        return;
      }
    }
    card.gaps = deficits(card.goal, card.realms, card.stages, percentages);
    final result = simulate(items, mainRealm, card.gaps, origin,
        goal: card.goal, usedToday: usedToday);
    setState(() {
      forecast = result;
      total = (hasDaily ? result.earned : result.plannedTotal).round();
    });
  }

  @override
  void initState() {
    super.initState();
    total = sum();
  }

  String mainRealm = SummaryCard.defaultRealm;

  int sum() => totalExperience(items, mainRealm);

  String mainStage = phases.first;

  void updateRealm(String realm, String stage) {
    setState(() {
      mainRealm = realm;
      mainStage = stage;
      for (int i = 0; i < items.length; i++) {
        final entry = items[i];
        if (entry is FruitPlan) items[i] = entry.forRealm(realm);
        if (entry is NormalEntry) items[i] = entry.forMain(realm, stage);
      }
      forecast = null;
      if (fruitOnly || items.any((item) => item is NormalEntry)) {
        total = null;
      } else if (total != null) {
        total = sum();
      }
    });
  }

  void change(VoidCallback update) => setState(() {
        forecast = null;
        update();
        total = items.isEmpty ? 0 : null;
      });

  Future<void> edit(bool altar, [int? index]) async {
    final old = index == null ? null : items[index];
    final result = await Navigator.push<Entry>(
      context,
      MaterialPageRoute<Entry>(
        builder: (_) => altar
            ? AltarPage(
                start: start,
                realm: mainRealm,
                old: old is FruitPlan ? old.initial : old as AltarEntry?,
                plan: old is FruitPlan ? old : null)
            : NormalPage(
                start: start,
                usedToday: usedToday,
                shared: items
                    .whereType<NormalEntry>()
                    .where((e) => e.boat != null)
                    .firstOrNull
                    ?.boat,
                realm: mainRealm,
                stage: mainStage,
                old: old as NormalEntry?),
      ),
    );
    if (!mounted || result == null) return;
    change(() {
      if (result is NormalEntry && result.boat != null) {
        for (int i = 0; i < items.length; i++) {
          final e = items[i];
          if (e is NormalEntry && e.boat != null)
            items[i] = e.forMain(mainRealm, mainStage, shared: result.boat);
        }
      }
      if (index == null) {
        items.add(result);
      } else {
        items[index] = result;
      }
    });
  }

  Future<void> add() async {
    final altar = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final type in [false, true])
          ListTile(
            leading:
                Icon(type ? Icons.spa : Icons.self_improvement, color: jade),
            title: Text(type ? '萬妖果' : '每日修為'),
            onTap: () => Navigator.pop(ctx, type),
          ),
      ])),
    );
    if (mounted && altar != null) await edit(altar);
  }

  Widget row(int i) {
    final item = items[i];
    return Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: Color(0xffcadbd5))),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
              onTap: () => edit(item.grade != null, i),
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 0, 10),
                  child: Row(children: [
                    symbol(item.grade),
                    const SizedBox(width: 12),
                    Expanded(child: LayoutBuilder(builder: (_, box) {
                      final description = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(item.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 18)),
                            if (forecast?.schedule[i] case final String dates)
                              Text(dates,
                                  style: const TextStyle(
                                      color: jade, fontSize: 12)),
                            Text(item.detail,
                                style: const TextStyle(
                                    color: Colors.black54, fontSize: 13)),
                          ]);
                      if (item is NormalEntry) {
                        final stats = forecast?.stats[i];
                        final other = stats != null && stats.duration > 0
                            ? stats.nonSitting / stats.duration
                            : item.other(mainRealm);
                        final average = stats == null || stats.duration <= 0
                            ? null
                            : stats.meditation / stats.duration;
                        final pending = forecast == null
                            ? '未計算'
                            : stats == null
                                ? '未執行'
                                : '立即達標';
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              description,
                              Text(
                                  '非打坐 ${formatExp(other.round())} ＋ 平均打坐 ${average == null ? pending : formatExp(average.round())}'),
                              Text(
                                  '每日平均 ${average == null ? pending : formatExp((average + other).round())}',
                                  style: const TextStyle(
                                      color: jade,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 17)),
                              if (!item.recurring && average != null)
                                Text(
                                    '合計 ${formatExp((stats!.meditation + stats.nonSitting).round())}'),
                              if (stats != null && stats.details.isNotEmpty)
                                ExpansionTile(
                                    tilePadding: EdgeInsets.zero,
                                    title: Text(
                                        '仙舟平均增幅 +${(stats.bonus / stats.duration).toStringAsFixed(2)}%'),
                                    expandedCrossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (final line in stats.details)
                                        Text(line),
                                      if (stats.details.length >= 120)
                                        const Text('僅顯示前 120 筆')
                                    ])
                            ]);
                      }
                      final amount = FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                              item is FruitPlan
                                  ? item.error != null
                                      ? "請編輯"
                                      : item.weeklyLabel(mainRealm)
                                  : formatExp(
                                      item.calculate(mainRealm).round()),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 17)));
                      if (item is FruitPlan ||
                          box.maxWidth < 226 ||
                          MediaQuery.textScalerOf(context).scale(16) > 18) {
                        return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [description, amount]);
                      }
                      return Row(children: [
                        Expanded(flex: 6, child: description),
                        Flexible(flex: 5, child: amount)
                      ]);
                    })),
                    PopupMenuButton<String>(
                      tooltip: '更多操作',
                      onSelected: (action) {
                        if (action == '編輯') {
                          edit(item.grade != null, i);
                        } else if (action == '複製') {
                          change(() => items.insert(i + 1, item));
                        } else {
                          change(() => items.removeAt(i));
                        }
                      },
                      itemBuilder: (_) => [
                        for (final s in ['編輯', '複製', '刪除'])
                          PopupMenuItem(value: s, child: Text(s))
                      ],
                    ),
                  ]))),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    return Scaffold(
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(children: [
            SizedBox(
                height: 60,
                child: Row(children: [
                  const SizedBox(width: 8),
                  const Expanded(
                      child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text('修為計算機',
                              style: TextStyle(
                                  fontSize: 24, fontWeight: FontWeight.w800)))),
                  IconButton(
                      tooltip: '選單',
                      icon: const Icon(Icons.grid_view_rounded,
                          color: jade, size: 28),
                      onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          builder: (ctx) => SafeArea(
                                  child: SingleChildScrollView(
                                      child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                    ListTile(
                                        leading: const Icon(
                                            Icons.calculate_outlined,
                                            color: jade),
                                        title: const Text('修為計算機'),
                                        trailing: const Icon(Icons.check,
                                            color: jade),
                                        onTap: () => Navigator.pop(ctx)),
                                    for (final importing in [true, false])
                                      ListTile(
                                          leading: Icon(
                                              importing
                                                  ? Icons.file_open_outlined
                                                  : Icons.save_alt,
                                              color: jade),
                                          title: Text(importing
                                              ? '匯入設定 (.occ)'
                                              : '匯出設定 (.occ)'),
                                          onTap: () {
                                            Navigator.pop(ctx);
                                            transfer(importing);
                                          }),
                                    ListTile(
                                      leading: const Icon(
                                          Icons.download_outlined,
                                          color: jade),
                                      title: const Text('下載與安裝'),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        showDialog<void>(
                                            context: context,
                                            builder: (dialog) => AlertDialog(
                                                  scrollable: true,
                                                  title: const Text('下載與安裝'),
                                                  content: const SelectableText(
                                                      '複製下方網址即可取得 Android APK、網頁版與 iPhone 加入主畫面的步驟。\n\nhttps://jeffertliao.github.io/overmortal-cultivation-calculator/download/'),
                                                  actions: [
                                                    TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                                dialog),
                                                        child: const Text('關閉'))
                                                  ],
                                                ));
                                      },
                                    ),
                                  ]))))),
                ])),
            Expanded(
                child: ListView.builder(
              controller: scroll,
              itemCount: items.length + 2 + (items.isEmpty ? 1 : 0),
              itemBuilder: (_, index) {
                if (index == 0)
                  return SummaryCard(
                      key: summary,
                      clock: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  TextButton.icon(
                                      onPressed: pickStart,
                                      icon: const Icon(Icons.schedule),
                                      label: Text(
                                          '${custom == null ? "現在" : "指定"}起算 · ${stamp(forecast?.start ?? start)}')),
                                  if (custom != null)
                                    TextButton(
                                        onPressed: () =>
                                            change(() => custom = null),
                                        child: const Text('改用現在'))
                                ]),
                            CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                value: usedToday,
                                onChanged: (v) => change(() => usedToday = v!),
                                title: const Text('本次重置後的每日資源已使用'),
                                subtitle: const Text(
                                    '每日 08:00 換日，首日只算剩餘時間。未勾選會立即計入吐納、丹藥與至寶重置收益。仙舟與萬妖獎勵另計。')),
                          ]),
                      forecast: forecast,
                      invalidate: invalidate,
                      onMainRealmChanged: updateRealm);
                if (index == 1)
                  return Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 18, horizontal: 8),
                      child: Row(children: [
                        const Text('待運算清單',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 10),
                        Chip(
                            label: Text('${items.length}'),
                            backgroundColor: mint,
                            side: BorderSide.none,
                            visualDensity: VisualDensity.compact),
                        const SizedBox(width: 6),
                        Expanded(
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Row(children: [
                                  Text(hasDaily
                                      ? "模擬合計  "
                                      : forecast == null
                                          ? "合計  "
                                          : "全期合計  "),
                                  Text(
                                      total == null ? "待計算" : formatExp(total!),
                                      style: const TextStyle(
                                          color: jade,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18))
                                ]))),
                      ]));
                if (items.isEmpty)
                  return const Center(child: Text('點選「新增」加入第一筆修為'));
                return row(index - 2);
              },
            )),
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SizedBox(
                    height: 54,
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                              flex: 4,
                              child: OutlinedButton.icon(
                                  onPressed: add,
                                  style: OutlinedButton.styleFrom(
                                      shape: shape,
                                      side: const BorderSide(
                                          color: jade, width: 1.5)),
                                  icon: const Icon(Icons.add),
                                  label: const Text('新增',
                                      style: TextStyle(fontSize: 18)))),
                          const SizedBox(width: 12),
                          Expanded(
                              flex: 5,
                              child: FilledButton.icon(
                                  onPressed: runCalculation,
                                  style: FilledButton.styleFrom(shape: shape),
                                  icon: const Icon(Icons.calculate_outlined),
                                  label: const Text('計算',
                                      style: TextStyle(fontSize: 18)))),
                        ]))),
          ])),
    ))));
  }
}
