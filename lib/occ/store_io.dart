import 'dart:io';
import 'dart:convert';
import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';
import 'model.dart';

bool get mobile => Platform.isAndroid || Platform.isIOS;
Future<Directory> local() async {
  final root = await getApplicationDocumentsDirectory();
  return Directory('${root.path}/$folder').create(recursive: true);
}

Future<List<String>> listSaves() async {
  final files = await (await local())
      .list(followLinks: false)
      .where((f) => f is File && f.path.endsWith('.occ'))
      .map((f) => f.uri.pathSegments.last)
      .toList();
  return files..sort((a, b) => b.compareTo(a));
}

Future<File> existingSave(String name) async {
  check(!name.contains('/') && !name.contains('\\') && name.endsWith('.occ'));
  final file = File('${(await local()).path}/$name');
  check(await FileSystemEntity.type(file.path, followLinks: false) ==
      FileSystemEntityType.file);
  return file;
}

Future<void> deleteSave(String name) async {
  final file = await existingSave(name);
  await file.delete();
}

Future<String> loadSave(String name) async {
  final file = await existingSave(name);
  check(await file.length() <= limit);
  return file.readAsString();
}

Future<String?> save(String name, String data) async {
  if (mobile) {
    check(!name.contains('/') && !name.contains('\\') && name.endsWith('.occ'));
    final dir = await local();
    final f = File('${dir.path}/$name');
    final temp = File('${f.path}.tmp');
    await temp.writeAsString(data, flush: true);
    if (await f.exists()) {
      await temp.delete();
      throw const FormatException('同名存檔已存在，請重新匯出');
    }
    await temp.rename(f.path);
    return '已存到 $folder／$name';
  }
  final place =
      await getSaveLocation(suggestedName: name, acceptedTypeGroups: const [
    XTypeGroup(label: 'OCC', extensions: ['occ'])
  ]);
  if (place == null) return null;
  final file = File(place.path.toLowerCase().endsWith('.occ')
      ? place.path
      : '${place.path}.occ');
  if (file.path != place.path && await file.exists())
    throw const FormatException('同名 .occ 已存在，請選取完整檔名或另存新檔');
  await XFile.fromData(utf8.encode(data), name: name).saveTo(file.path);
  return '已匯出至 ${file.path}';
}
