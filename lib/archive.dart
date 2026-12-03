import 'package:flutter/material.dart';
import 'downloads.dart';
import 'store.dart';
import 'tabs.dart';
import 'theme.dart';

class ArchivePage extends StatefulWidget {
  final int initialTab;
  const ArchivePage({super.key, this.initialTab = 0});
  @override
  State<ArchivePage> createState() => _ArchivePageState();
}

class _ArchivePageState extends State<ArchivePage> {
  String _q = '';

  String _day(int ts) {
    final d = DateTime.fromMillisecondsSinceEpoch(ts), n = DateTime.now();
    final diff = DateTime(n.year, n.month, n.day).difference(DateTime(d.year, d.month, d.day)).inDays;
    return diff == 0 ? 'TODAY' : diff == 1 ? 'YESTERDAY' : '${d.day}/${d.month}/${d.year}';
  }

  Widget _history(ColorScheme cs) {
    final items = Store.history.where((h) => _q.isEmpty || '${h['t']}'.toLowerCase().contains(_q) || '${h['u']}'.contains(_q)).toList();
    final rows = <Object>[];
    String? last;
    for (final h in items) {
      final d = _day(h['ts']);
      if (d != last) { rows.add(d); last = d; }
      rows.add(h);
    }
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
        child: TextField(onChanged: (v) => setState(() => _q = v.toLowerCase()), decoration: InputDecoration(hintText: 'Search', prefixIcon: const Icon(Icons.search), filled: true, fillColor: cs.surfaceContainerHighest, isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none))),
      ),
      Expanded(
        child: rows.isEmpty
            ? const Center(child: Text('No history yet.'))
            : ListView.builder(
                itemCount: rows.length,
                itemBuilder: (_, i) {
                  final r = rows[i];
                  if (r is String) return Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4), child: Text(r, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.primary)));
                  final h = r as Map<String, dynamic>;
                  return Dismissible(
                    key: ValueKey('${h['u']}${h['ts']}'),
                    onDismissed: (_) => setState(() => Store.removeHistory(h['u'])),
                    background: Container(color: cs.errorContainer),
                    child: ListTile(
                      dense: true,
                      leading: letterAvatar('${h['t']}', cs, r: 14),
                      title: Text('${h['t']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${h['u']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () { tabs.openUrl('${h['u']}', newTab: false); Navigator.popUntil(context, (r) => r.isFirst); },
                    ),
                  );
                },
              ),
      ),
    ]);
  }

  Widget _bookmarks(ColorScheme cs) {
    final items = Store.bookmarks;
    if (items.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No bookmarks yet.\nOpen a page and tap the star in the menu.', textAlign: TextAlign.center)));
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (_, i) {
        final b = items[i];
        return Dismissible(
          key: ValueKey('bm${b['u']}'),
          onDismissed: (_) => setState(() => Store.removeBookmark(b['u'])),
          background: Container(color: cs.errorContainer),
          child: ListTile(
            leading: letterAvatar('${b['t']}', cs, r: 18),
            title: Text('${b['t']}', maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${b['u']}', maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: IconButton(icon: const Icon(Icons.bookmark_remove_outlined), tooltip: 'Remove', onPressed: () => setState(() => Store.removeBookmark(b['u']))),
            onTap: () { tabs.openUrl('${b['u']}', newTab: false); Navigator.popUntil(context, (r) => r.isFirst); },
          ),
        );
      },
    );
  }

  Widget _downloads(ColorScheme cs) => ListenableBuilder(
        listenable: Downloads.i,
        builder: (_, __) {
          final l = Downloads.i.items;
          if (l.isEmpty) return const Center(child: Text('No downloads yet.'));
          return ListView(children: [
            for (final d in l)
              ListTile(
                leading: Icon(d.status == 'failed' ? Icons.error_outline : Icons.insert_drive_file_outlined, color: d.status == 'failed' ? cs.error : cs.primary),
                title: Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: d.status == 'downloading'
                    ? Padding(padding: const EdgeInsets.only(top: 6), child: LinearProgressIndicator(value: d.total > 0 ? d.received / d.total : null))
                    : Text(d.status == 'done' ? 'Tap to open' : 'Failed'),
                trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => Downloads.i.remove(d)),
                onTap: d.status == 'done' ? () => Downloads.i.open(d) : null,
              ),
          ]);
        },
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 3,
      initialIndex: widget.initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Archive'),
          actions: [IconButton(icon: const Icon(Icons.delete_sweep_outlined), tooltip: 'Clear history', onPressed: () => setState(Store.clearHistory))],
          bottom: const TabBar(tabs: [Tab(icon: Icon(Icons.history)), Tab(icon: Icon(Icons.download_outlined)), Tab(icon: Icon(Icons.bookmark_border))]),
        ),
        body: TabBarView(children: [_history(cs), _downloads(cs), _bookmarks(cs)]),
      ),
    );
  }
}
