import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'adblock.dart';
import 'downloads.dart';
import 'store.dart';

class BTab {
  final String id = DateTime.now().microsecondsSinceEpoch.toString();
  String? url;
  String title = 'New tab';
  int progress = 100;
  bool ads = false;
  WebViewController? c;
  bool get isHome => c == null;
}

class TabsController extends ChangeNotifier {
  final List<BTab> list = [BTab()];
  int index = 0;
  BTab? split; // second pane in split view
  BTab get cur => list[index];

  WebViewController _mk(BTab t) => WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setNavigationDelegate(NavigationDelegate(
      onProgress: (p) {
        t.progress = p;
        if (p >= 35 && !t.ads) { t.ads = true; Adblock.inject(t.c); }
        notifyListeners();
      },
      onPageStarted: (u) { t.url = u; t.ads = false; notifyListeners(); },
      onPageFinished: (u) async {
        t.url = u;
        final title = await t.c?.getTitle();
        t.title = (title == null || title.isEmpty) ? hostName(u) : title;
        Adblock.inject(t.c);
        Store.addHistory(t.title, u);
        notifyListeners();
      },
      onNavigationRequest: (r) {
        if (Adblock.shouldBlock(r.url)) return NavigationDecision.prevent;
        if (Downloads.isDownload(r.url)) {
          Downloads.i.start(r.url);
          return NavigationDecision.prevent;
        }
        return NavigationDecision.navigate;
      },
    ));

  static String hostName(String u) => Uri.tryParse(u)?.host.replaceFirst('www.', '') ?? u;

  void load(BTab t, String url) {
    t.c ??= _mk(t);
    t.url = url;
    t.progress = 0;
    t.title = hostName(url);
    t.c!.loadRequest(Uri.parse(url));
    notifyListeners();
  }

  /// Opens in a new tab (reusing a blank current tab) or in the current tab.
  void openUrl(String url, {bool newTab = true}) {
    if (newTab && !cur.isHome) {
      list.add(BTab());
      index = list.length - 1;
    }
    load(cur, url);
  }

  void newBlank() {
    if (cur.isHome) return;
    list.add(BTab());
    index = list.length - 1;
    notifyListeners();
  }

  void _fix() { if (split != null && (split == cur || !list.contains(split))) split = null; }

  void select(int i) { index = i.clamp(0, list.length - 1); _fix(); notifyListeners(); }

  void setSplit(int i) { if (i == index) return; split = list[i]; notifyListeners(); }

  BTab newSplit() { final t = BTab(); list.add(t); split = t; notifyListeners(); return t; }

  void closeSplit() {
    final s = split;
    split = null;
    if (s != null && s.isHome) {
      final si = list.indexOf(s);
      if (si >= 0) { list.removeAt(si); if (si < index) index--; }
    }
    notifyListeners();
  }

  void swapSplit() {
    final s = split;
    if (s == null) return;
    final old = cur;
    index = list.indexOf(s);
    split = old;
    notifyListeners();
  }

  void close(int i) {
    if (i < 0 || i >= list.length) return;
    list.removeAt(i);
    if (list.isEmpty) list.add(BTab());
    if (i < index) index--;
    index = index.clamp(0, list.length - 1);
    _fix();
    notifyListeners();
  }

  void goHome() {
    cur..c = null..url = null..title = 'New tab';
    notifyListeners();
  }
}

final tabs = TabsController();
