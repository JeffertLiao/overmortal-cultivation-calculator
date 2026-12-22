import 'package:flutter/material.dart';
import 'model.dart';

String? saveName(String input) {
  final stem = input
      .trim()
      .replaceFirst(RegExp(r'(\.occ)+$', caseSensitive: false), '')
      .trim();
  if (stem.isEmpty ||
      stem.startsWith('.') ||
      stem.endsWith('.') ||
      stem.length > 64 ||
      RegExp(r'[\\/:*?"<>|\x00-\x1f]').hasMatch(stem)) return null;
  return '$stem.occ';
}

Future<String?> askName(
    BuildContext context, String suggested, List<String> names) async {
  final used = names.map((e) => e.toLowerCase()).toSet();
  String input = suggested;
  return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
            final name = saveName(input);
            final error = name == null
                ? '請輸入 1～64 字的有效檔名'
                : used.contains(name.toLowerCase())
                    ? '已有同名存檔，請換個名稱'
                    : null;
            return AlertDialog(
                scrollable: true,
                title: const Text('匯出設定'),
                content: TextFormField(
                    initialValue: suggested,
                    autofocus: true,
                    decoration: InputDecoration(
                        labelText: '存檔名稱',
                        helperText: '自動加上 .occ',
                        errorText: error),
                    onChanged: (v) => update(() => input = v),
                    onFieldSubmitted: (v) {
                      final n = saveName(v);
                      if (n != null && !used.contains(n.toLowerCase()))
                        Navigator.pop(ctx, n);
                    }),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('取消')),
                  FilledButton(
                      onPressed:
                          error == null ? () => Navigator.pop(ctx, name) : null,
                      child: const Text('匯出'))
                ]);
          }));
}

Future<String?> chooseSave(BuildContext context, List<String> initial,
    Future<void> Function(String) remove) async {
  final names = [...initial];
  bool busy = false;
  String? error;
  return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
            Future<void> confirm(String name) async {
              if (busy) return;
              final ok = await showDialog<bool>(
                  context: ctx,
                  builder: (dialog) => AlertDialog(
                          scrollable: true,
                          title: const Text('刪除存檔？'),
                          content: Text('「$name」將永久刪除，無法復原。\n目前的修為設定和清單會保留。'),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(dialog, false),
                                child: const Text('取消')),
                            FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor:
                                        Theme.of(dialog).colorScheme.error),
                                onPressed: () => Navigator.pop(dialog, true),
                                child: const Text('確認刪除'))
                          ]));
              if (ok != true || !ctx.mounted) return;
              update(() {
                busy = true;
                error = null;
              });
              try {
                await remove(name);
                if (ctx.mounted) update(() => names.remove(name));
              } catch (_) {
                if (ctx.mounted) update(() => error = '刪除失敗，請重新開啟清單後再試。');
              } finally {
                if (ctx.mounted) update(() => busy = false);
              }
            }

            return AlertDialog(
                title: const Text(folder),
                content: SizedBox(
                    width: 420,
                    height: names.isEmpty
                        ? 70
                        : MediaQuery.sizeOf(ctx).height * .45,
                    child: names.isEmpty
                        ? const Text('尚無存檔，請先匯出設定。')
                        : ListView(children: [
                            if (error != null)
                              Text(error!,
                                  style: TextStyle(
                                      color: Theme.of(ctx).colorScheme.error)),
                            for (final name in names)
                              ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(name),
                                  onTap: busy
                                      ? null
                                      : () => Navigator.pop(ctx, name),
                                  trailing: IconButton(
                                      tooltip: '刪除 $name',
                                      icon: const Icon(Icons.delete_outline),
                                      color: Theme.of(ctx).colorScheme.error,
                                      onPressed:
                                          busy ? null : () => confirm(name)))
                          ])),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('關閉'))
                ]);
          }));
}
