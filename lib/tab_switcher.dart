import 'package:flutter/material.dart';
import 'archive.dart';
import 'tabs.dart';
import 'theme.dart';

class TabSwitcher extends StatefulWidget {
  const TabSwitcher({super.key});
  @override
  State<TabSwitcher> createState() => _TabSwitcherState();
}

class _TabSwitcherState extends State<TabSwitcher> {
  late final PageController _pc = PageController(initialPage: tabs.index, viewportFraction: .7);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: bgGradient(context)),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: tabs,
            builder: (_, __) => Column(children: [
              Padding(padding: const EdgeInsets.all(16), child: Text('${tabs.list.length} ${tabs.list.length == 1 ? 'tab' : 'tabs'}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              Expanded(
                child: PageView.builder(
                  controller: _pc,
                  itemCount: tabs.list.length,
                  onPageChanged: (i) => tabs.index = i,
                  itemBuilder: (_, i) {
                    final t = tabs.list[i];
                    return AnimatedBuilder(
                      animation: _pc,
                      builder: (_, child) {
                        final page = _pc.hasClients && _pc.position.haveDimensions ? _pc.page! : tabs.index.toDouble();
                        final s = (1 - (page - i).abs() * .12).clamp(.8, 1.0);
                        return Transform.scale(scale: s, child: child);
                      },
                      child: GestureDetector(
                        onTap: () { tabs.select(i); Navigator.pop(context); },
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
                          decoration: BoxDecoration(
                            color: cs.surface,
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(color: i == tabs.index ? cs.primary : (t == tabs.split ? cs.tertiary : cs.outlineVariant), width: (i == tabs.index || t == tabs.split) ? 2.5 : 1),
                            boxShadow: const [BoxShadow(blurRadius: 16, color: Colors.black26, offset: Offset(0, 6))],
                          ),
                          child: Column(children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 10, 4, 0),
                              child: Row(children: [
                                Favicon(t.url, t.isHome ? 'Macha' : t.title, cs, size: 24),
                                const SizedBox(width: 8),
                                Expanded(child: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
                                IconButton(icon: Icon(tabs.list[i] == tabs.split ? Icons.splitscreen : Icons.splitscreen_outlined), tooltip: 'Open in split view', onPressed: () { if (i == tabs.index) { toast('Pick another tab to split with'); } else { tabs.setSplit(i); Navigator.pop(context); } }),
                                IconButton(icon: const Icon(Icons.close), tooltip: 'Close tab', onPressed: () => tabs.close(i)),
                              ]),
                            ),
                            Expanded(
                              child: Center(
                                child: t.isHome
                                    ? const Logo(size: 90)
                                    : Padding(
                                        padding: const EdgeInsets.all(20),
                                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                                          Favicon(t.url, t.title, cs, size: 72),
                                          const SizedBox(height: 14),
                                          Text(hostOf(t.url), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                                          const SizedBox(height: 6),
                                          Text(t.url ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                                        ]),
                                      ),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  IconButton.filledTonal(icon: const Icon(Icons.inventory_2_outlined), tooltip: 'Archive', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ArchivePage()))),
                  FilledButton.tonal(onPressed: () { tabs.newBlank(); Navigator.pop(context); }, child: const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Icon(Icons.add))),
                  IconButton.filled(icon: const Icon(Icons.check), tooltip: 'Done', onPressed: () => Navigator.pop(context)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
