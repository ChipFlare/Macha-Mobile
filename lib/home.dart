import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'agent.dart';
import 'ai_panel.dart';
import 'archive.dart';
import 'settings.dart';
import 'spotlight.dart';
import 'store.dart';
import 'tab_switcher.dart';
import 'tabs.dart';
import 'theme.dart';
import 'voice.dart';

class BrowserShell extends StatelessWidget {
  const BrowserShell({super.key});

  Widget _pane(BTab t) => t.isHome ? const _HomeView() : WebViewHost(key: ValueKey(t.id), tab: t);

  Widget _splitPane(BuildContext context, BTab s) => s.isHome
      ? Center(child: FilledButton.tonalIcon(icon: const Icon(Icons.search), label: const Text('Open a page'), onPressed: () => showSpotlight(context, newTab: false, target: s)))
      : WebViewHost(key: ValueKey(s.id), tab: s);

  void _push(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

  void _menu(BuildContext context) {
    final t = tabs.cur;
    Widget b(IconData i, String tip, VoidCallback f) => Tooltip(
          message: tip,
          child: IconButton.filledTonal(iconSize: 26, padding: const EdgeInsets.all(14), icon: Icon(i), onPressed: () { Navigator.pop(context); f(); }),
        );
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Wrap(alignment: WrapAlignment.center, spacing: 16, runSpacing: 16, children: [
          b(Icons.arrow_back, 'Back', () async { if (await t.c?.canGoBack() ?? false) t.c?.goBack(); }),
          b(Icons.arrow_forward, 'Forward', () async { if (await t.c?.canGoForward() ?? false) t.c?.goForward(); }),
          b(Icons.refresh, 'Reload', () => t.c?.reload()),
          b(Icons.home_outlined, 'Home', tabs.goHome),
          b(Icons.splitscreen, tabs.split == null ? 'Split view' : 'Close split view', () {
            if (tabs.split != null) {
              tabs.closeSplit();
            } else {
              final s = tabs.newSplit();
              showSpotlight(context, newTab: false, target: s);
            }
          }),
          b(Store.adblock ? Icons.shield : Icons.shield_outlined, Store.adblock ? 'Ad blocker: on' : 'Ad blocker: off', () {
            Store.adblock = !Store.adblock;
            toast(Store.adblock ? 'Ad blocker on' : 'Ad blocker off');
            tabs.cur.c?.reload();
          }),
          b(Store.isBookmarked(t.url) ? Icons.star : Icons.star_border, Store.isBookmarked(t.url) ? 'Remove bookmark' : 'Bookmark this page', () {
            if (t.isHome || t.url == null) { toast('Open a page first'); return; }
            toast(Store.toggleBookmark(t.title, t.url!) ? 'Bookmarked' : 'Bookmark removed');
          }),
          b(Icons.bookmarks_outlined, 'Bookmarks', () => _push(context, const ArchivePage(initialTab: 2))),
          b(Icons.history, 'History', () => _push(context, const ArchivePage())),
          b(Icons.download_outlined, 'Downloads', () => _push(context, const ArchivePage(initialTab: 1))),
          b(Icons.link, 'Copy link', () { if (t.url != null) { Clipboard.setData(ClipboardData(text: t.url!)); toast('Link copied'); } }),
          b(Icons.psychology_alt_outlined, 'AI memory', () => _push(context, const MemoryPage())),
          b(Icons.settings_outlined, 'Settings', () => _push(context, const SettingsPage())),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: tabs,
      builder: (_, __) {
        final t = tabs.cur;
        return PopScope(
          canPop: t.isHome,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            if (await t.c!.canGoBack()) { t.c!.goBack(); } else { tabs.goHome(); }
          },
          child: Scaffold(
            body: Container(
              decoration: BoxDecoration(gradient: bgGradient(context)),
              child: SafeArea(
                child: Stack(children: [
                  Column(children: [
                    if (!t.isHome)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                        child: Material(
                          color: cs.surface.withOpacity(.85),
                          borderRadius: BorderRadius.circular(22),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () => showSpotlight(context, newTab: false),
                            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [
                              Icon(Icons.lock_outline, size: 16, color: cs.onSurfaceVariant),
                              const SizedBox(width: 8),
                              Expanded(child: Text(hostOf(t.url), maxLines: 1, overflow: TextOverflow.ellipsis)),
                            ])),
                          ),
                        ),
                      ),
                    if (!t.isHome && t.progress < 100) LinearProgressIndicator(value: t.progress / 100, minHeight: 2),
                    Expanded(
                      child: tabs.split == null
                          ? _pane(t)
                          : Column(children: [
                              Expanded(child: _pane(t)),
                              _SplitBar(tabs.split!),
                              Expanded(child: _splitPane(context, tabs.split!)),
                            ]),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _push(context, const TabSwitcher()),
                          child: Container(width: 36, height: 36, alignment: Alignment.center, decoration: BoxDecoration(border: Border.all(color: cs.onSurface, width: 2), borderRadius: BorderRadius.circular(10)), child: Text('${tabs.list.length}', style: const TextStyle(fontWeight: FontWeight.w800))),
                        ),
                        FilledButton.tonal(style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 12)), onPressed: () => showSpotlight(context), child: const Icon(Icons.add)),
                        IconButton(icon: const Icon(Icons.auto_awesome), tooltip: 'Macha AI', onPressed: () => showAiPanel(context)),
                        IconButton(icon: const Icon(Icons.keyboard_arrow_up), tooltip: 'Menu', onPressed: () => _menu(context)),
                      ]),
                    ),
                  ]),
                  Positioned(left: 12, right: 12, top: t.isHome ? 8 : 60, child: const _AgentBanner()),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

class WebViewHost extends StatelessWidget {
  final BTab tab;
  const WebViewHost({super.key, required this.tab});
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(16), child: WebViewWidget(controller: tab.c!));
}

class _HomeView extends StatelessWidget {
  const _HomeView();
  String _greet() {
    final h = DateTime.now().hour;
    final g = h < 12 ? 'Good morning' : h < 18 ? 'Good afternoon' : 'Good evening';
    return Store.userName.isEmpty ? g : '$g, ${Store.userName}';
  }
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const sites = [('Google', 'google.com'), ('YouTube', 'youtube.com'), ('Wikipedia', 'wikipedia.org'), ('GitHub', 'github.com')];
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Logo(size: 120),
      const SizedBox(height: 22),
      Text(_greet(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: cs.onSurface)),
      const SizedBox(height: 26),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final s in sites)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Tooltip(message: s.$1, child: InkWell(customBorder: const CircleBorder(), onTap: () => tabs.openUrl('https://${s.$2}', newTab: false), child: letterAvatar(s.$1, cs, r: 26))),
          ),
      ]),
      if (Store.bookmarks.isNotEmpty) ...[
        const SizedBox(height: 26),
        Text('BOOKMARKS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.primary)),
        const SizedBox(height: 10),
        Wrap(alignment: WrapAlignment.center, spacing: 14, runSpacing: 10, children: [
          for (final bm in Store.bookmarks.take(8))
            Tooltip(
              message: '${bm['t']}',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => tabs.openUrl('${bm['u']}', newTab: false),
                child: letterAvatar('${bm['t']}', cs, r: 22),
              ),
            ),
        ]),
      ],
    ]);
  }
}

class _AgentBanner extends StatelessWidget {
  const _AgentBanner();
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Agent.st,
      builder: (_, __) {
        final s = Agent.st;
        if (!s.banner || (!s.running && s.answer == null)) return const SizedBox.shrink();
        return Material(
          elevation: 6,
          color: cs.surface,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: s.running
                ? Row(children: [
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 12),
                    Expanded(child: Text(s.log.isEmpty ? 'Macha is thinking...' : s.log.last, maxLines: 2, overflow: TextOverflow.ellipsis)),
                    TextButton(onPressed: () => s.cancel = true, child: const Text('Stop')),
                  ])
                : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.auto_awesome, color: cs.primary, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s.answer!, maxLines: 8, overflow: TextOverflow.ellipsis)),
                    IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.volume_up_outlined), onPressed: () => Voice.speak(s.answer!)),
                    IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.close), onPressed: () { s.answer = null; s.ping(); }),
                  ]),
          ),
        );
      },
    );
  }
}

class _SplitBar extends StatelessWidget {
  final BTab s;
  const _SplitBar(this.s);
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 40,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(color: cs.surface.withOpacity(.85), borderRadius: BorderRadius.circular(20), border: Border.all(color: cs.tertiary, width: 1.5)),
      child: Row(children: [
        Expanded(
          child: InkWell(
            onTap: () => showSpotlight(context, newTab: false, target: s),
            child: Text(s.isHome ? 'Split view' : hostOf(s.url), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        IconButton(visualDensity: VisualDensity.compact, tooltip: 'Swap panes', icon: const Icon(Icons.swap_vert), onPressed: tabs.swapSplit),
        IconButton(visualDensity: VisualDensity.compact, tooltip: 'Close split view', icon: const Icon(Icons.close), onPressed: tabs.closeSplit),
      ]),
    );
  }
}
