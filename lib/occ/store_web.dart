import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:web/web.dart' as web;

bool get mobile => false;
Future<List<String>> listSaves() async => [];
Future<String> loadSave(String name) => throw UnsupportedError('web');
@JS('window.showSaveFilePicker')
external JSPromise<web.FileSystemFileHandle> pick(JSObject options);
Future<String?> save(String name, String data) async {
  if (web.window.has('showSaveFilePicker')) {
    try {
      final handle = await pick({
        'suggestedName': name,
        'types': [
          {
            'description': 'OCC',
            'accept': {
              'application/octet-stream': ['.occ']
            }
          }
        ]
      }.jsify() as JSObject)
          .toDart;
      if (!handle.name.toLowerCase().endsWith('.occ'))
        throw const FormatException('請保留 .occ 副檔名');
      final stream = await handle.createWritable().toDart;
      await stream.write(data.toJS).toDart;
      await stream.close().toDart;
      return '已匯出 ${handle.name}';
    } catch (e) {
      if (e.toString().contains('AbortError')) return null;
      rethrow;
    }
  }
  final url = web.URL.createObjectURL(web.Blob(
      [data.toJS].toJS, web.BlobPropertyBag(type: 'application/octet-stream')));
  web.HTMLAnchorElement()
    ..href = url
    ..download = name
    ..click();
  Future.delayed(
      const Duration(seconds: 30), () => web.URL.revokeObjectURL(url));
  return '已交給瀏覽器下載，儲存位置依瀏覽器設定';
}

Future<void> deleteSave(String name) => throw UnsupportedError('web');
