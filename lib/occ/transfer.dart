import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'model.dart';
import 'store_io.dart' if (dart.library.js_interop) 'store_web.dart' as store;

Future<String?> exportOcc(Occ occ) async {
  final data = occ.encode();
  check(utf8.encode(data).length <= limit);
  Occ.decode(data);
  final stamp = DateTime.now()
      .toIso8601String()
      .replaceAll(':', '-')
      .replaceAll('T', '_')
      .replaceAll('.', '-');
  return store.save('一念小助手-修為_$stamp.occ', data);
}

Future<Occ?> importOcc(BuildContext context) async {
  String data;
  if (store.mobile) {
    final names = await store.listSaves();
    if (!context.mounted) return null;
    final name = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text(folder),
                content: SizedBox(
                    width: 420,
                    child: names.isEmpty
                        ? const Text('尚無存檔，請先匯出設定。')
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: names.length,
                            itemBuilder: (_, i) => ListTile(
                                title: Text(names[i]),
                                onTap: () => Navigator.pop(ctx, names[i])))),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('取消'))
                ]));
    if (name == null) return null;
    data = await store.loadSave(name);
  } else {
    final f = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'OCC', extensions: ['occ'])
    ]);
    if (f == null) return null;
    if (!f.name.toLowerCase().endsWith('.occ') || await f.length() > limit)
      throw const FormatException('請選擇 4 MB 以內的 .occ 存檔');
    data = utf8.decode(await f.readAsBytes());
  }
  final occ = Occ.decode(data);
  if (!context.mounted) return null;
  final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
              title: const Text('匯入設定？'),
              content: Text(
                  '主修 ${occ.realms.first.replaceAll("境", "")}${occ.stages.first}，共 ${occ.entries.length} 筆。\n\n將取代目前進度、目標和清單，並保留存檔中的原始日期。'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('取消')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('確認匯入'))
              ]));
  return ok == true ? occ : null;
}
