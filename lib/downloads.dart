import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'store.dart';
import 'theme.dart';

class DItem {
  String id, name, url, status; // downloading | done | failed
  String? path;
  int total, received;
  DItem(this.id, this.name, this.url, this.path, {this.total = 0, this.received = 0, this.status = 'downloading'});
  Map<String, dynamic> toJson() => {'id': id, 'n': name, 'u': url, 'p': path, 's': status, 'tot': total};
  factory DItem.fromJson(Map<String, dynamic> j) =>
      DItem(j['id'], j['n'], j['u'], j['p'], total: j['tot'] ?? 0, status: j['s'] == 'downloading' ? 'failed' : j['s']);
}

class Downloads extends ChangeNotifier {
  static final i = Downloads._();
  Downloads._() { items = Store.downloads.map(DItem.fromJson).toList(); }
  late List<DItem> items;

  static const _ext = ['.pdf', '.zip', '.apk', '.mp3', '.mp4', '.mkv', '.docx', '.xlsx', '.pptx', '.rar', '.7z', '.csv'];
  static bool isDownload(String u) {
    final p = Uri.tryParse(u)?.path.toLowerCase() ?? '';
    return _ext.any(p.endsWith);
  }

  void _save() => Store.saveDownloads(items.map((e) => e.toJson()).toList());

  Future<void> start(String url) async {
    final uri = Uri.parse(url);
    final name = Uri.decodeComponent(uri.pathSegments.isNotEmpty ? uri.pathSegments.last : 'download');
    final base = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/Macha');
    await dir.create(recursive: true);
    final item = DItem(DateTime.now().microsecondsSinceEpoch.toString(), name, url, '${dir.path}/$name');
    items.insert(0, item);
    notifyListeners();
    toast('Downloading $name');
    try {
      final res = await http.Client().send(http.Request('GET', uri));
      item.total = res.contentLength ?? 0;
      final sink = File(item.path!).openWrite();
      await for (final chunk in res.stream) {
        sink.add(chunk);
        item.received += chunk.length;
        notifyListeners();
      }
      await sink.close();
      item.status = 'done';
      toast('Downloaded $name');
    } catch (_) {
      item.status = 'failed';
      toast('Download failed: $name');
    }
    _save();
    notifyListeners();
  }

  Future<void> open(DItem d) async {
    if (d.path != null) await OpenFilex.open(d.path!);
  }

  void remove(DItem d) {
    try { if (d.path != null) File(d.path!).deleteSync(); } catch (_) {}
    items.remove(d);
    _save();
    notifyListeners();
  }
}
