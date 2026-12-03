import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_service.dart';

/// All persisted state: settings, API keys (encrypted), memory, chat, history.
class Store {
  static late SharedPreferences p;
  static const _s = FlutterSecureStorage();
  static final rev = ValueNotifier<int>(0); // bump to rebuild app theme
  static Future<void> init() async => p = await SharedPreferences.getInstance();

  static bool get onboarded => p.getBool('onboarded') ?? false;
  static set onboarded(bool v) => p.setBool('onboarded', v);
  static String get userName => p.getString('name') ?? '';
  static set userName(String v) => p.setString('name', v);

  static int get paletteId => p.getInt('palette') ?? 0;
  static set paletteId(int v) { p.setInt('palette', v); rev.value++; }
  static int get themeMode => p.getInt('mode') ?? 0; // 0 system, 1 light, 2 dark
  static set themeMode(int v) { p.setInt('mode', v); rev.value++; }

  static bool get adblock => p.getBool('adblock') ?? true;
  static set adblock(bool v) => p.setBool('adblock', v);
  static int get adsHidden => p.getInt('adsHidden') ?? 0;
  static set adsHidden(int v) => p.setInt('adsHidden', v);

  static String get voice => p.getString('voice') ?? 'female';
  static set voice(String v) => p.setString('voice', v);
  static bool get autoSpeak => p.getBool('autospeak') ?? false;
  static set autoSpeak(bool v) => p.setBool('autospeak', v);

  static AiProvider get provider => AiProvider.values[p.getInt('provider') ?? 0];
  static set provider(AiProvider v) => p.setInt('provider', v.index);
  static String model(AiProvider x) => p.getString('model_${x.name}') ?? x.defaultModel;
  static Future<void> setModel(AiProvider x, String m) => p.setString('model_${x.name}', m);
  static Future<String?> key(AiProvider x) => _s.read(key: 'key_${x.name}');
  static Future<void> setKey(AiProvider x, String k) => _s.write(key: 'key_${x.name}', value: k);

  // AI memory
  static List<String> get memories => p.getStringList('mem') ?? [];
  static void addMemory(String f) {
    final m = memories;
    if (f.trim().isEmpty || m.contains(f.trim())) return;
    p.setStringList('mem', [...m, f.trim()].take(60).toList());
  }
  static void removeMemory(String f) => p.setStringList('mem', memories..remove(f));

  static List<Map<String, dynamic>> _list(String k) => (jsonDecode(p.getString(k) ?? '[]') as List).cast<Map<String, dynamic>>();
  static void _put(String k, List l) => p.setString(k, jsonEncode(l));

  // AI chat history
  static List<Map<String, dynamic>> get chat => _list('chat');
  static void addChat(String role, String text) => _put('chat', [...chat, {'r': role, 't': text}].reversed.take(80).toList().reversed.toList());
  static void clearChat() => p.remove('chat');

  // Browsing history
  static List<Map<String, dynamic>> get history => _list('history');
  static void addHistory(String title, String url) {
    if (!url.startsWith('http')) return;
    final h = history;
    if (h.isNotEmpty && h.first['u'] == url) {
      h.first['t'] = title;
    } else {
      h.insert(0, {'t': title, 'u': url, 'ts': DateTime.now().millisecondsSinceEpoch});
    }
    _put('history', h.take(500).toList());
  }
  static void removeHistory(String url) => _put('history', history..removeWhere((e) => e['u'] == url));
  static void clearHistory() => p.remove('history');

  // Bookmarks
  static List<Map<String, dynamic>> get bookmarks => _list('bookmarks');
  static bool isBookmarked(String? url) => url != null && bookmarks.any((b) => b['u'] == url);
  /// Adds or removes a bookmark. Returns true if the page is now bookmarked.
  static bool toggleBookmark(String title, String url) {
    final b = bookmarks;
    final i = b.indexWhere((e) => e['u'] == url);
    if (i >= 0) {
      b.removeAt(i);
      _put('bookmarks', b);
      return false;
    }
    b.insert(0, {'t': title.isEmpty ? url : title, 'u': url, 'ts': DateTime.now().millisecondsSinceEpoch});
    _put('bookmarks', b);
    return true;
  }
  static void removeBookmark(String url) => _put('bookmarks', bookmarks..removeWhere((e) => e['u'] == url));
  static void clearBookmarks() => p.remove('bookmarks');

  static List<Map<String, dynamic>> get downloads => _list('downloads');
  static void saveDownloads(List<Map<String, dynamic>> l) => _put('downloads', l);
}
