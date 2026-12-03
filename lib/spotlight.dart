import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'agent.dart';
import 'store.dart';
import 'tabs.dart';
import 'theme.dart';
import 'voice.dart';

/// Spotlight-style search: suggestions, open tabs, history, "Browse for Me".
Future<void> showSpotlight(BuildContext context, {bool newTab = true, BTab? target}) => showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, __, ___) => _Spotlight(newTab: newTab, target: target),
      transitionBuilder: (_, a, __, child) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6 * a.value, sigmaY: 6 * a.value),
        child: FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, .06), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOut)), child: child)),
      ),
    );

class _Spotlight extends StatefulWidget {
  final bool newTab;
  final BTab? target;
  const _Spotlight({required this.newTab, this.target});
  @override
  State<_Spotlight> createState() => _SpotlightState();
}

class _SpotlightState extends State<_Spotlight> {
  final _c = TextEditingController();
  Timer? _t;
  List<String> _sugg = [];
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    if (widget.target == null && !widget.newTab && tabs.cur.url != null) {
      _c.text = tabs.cur.url!;
      _c.selection = TextSelection(baseOffset: 0, extentOffset: _c.text.length);
    }
  }

  void _onChanged(String q) {
    setState(() {});
    _t?.cancel();
    if (q.trim().isEmpty) { setState(() => _sugg = []); return; }
    _t = Timer(const Duration(milliseconds: 200), () async {
      try {
        final r = await http.get(Uri.parse('https://suggestqueries.google.com/complete/search?client=firefox&q=${Uri.encodeComponent(q)}')).timeout(const Duration(seconds: 3));
        final s = List<String>.from(jsonDecode(utf8.decode(r.bodyBytes))[1]).take(5).toList();
        if (mounted && _c.text == q) setState(() => _sugg = s);
      } catch (_) {}
    });
  }

  void _go(String input) {
    if (input.trim().isEmpty) return;
    Navigator.pop(context);
    if (widget.target != null) {
      tabs.load(widget.target!, toUrl(input));
    } else {
      tabs.openUrl(toUrl(input), newTab: widget.newTab);
    }
  }

  void _browseForMe(String q) {
    Navigator.pop(context);
    Agent.run(q, banner: true).then((a) { if (Store.autoSpeak) Voice.speak(a); });
  }

  Future<void> _mic() async {
    if (_listening) { await Voice.stopListening(); setState(() => _listening = false); return; }
    final ok = await Voice.listen((t, done) {
      if (!mounted) return;
      _c.text = t;
      _onChanged(t);
      if (done) { setState(() => _listening = false); _go(t); }
    });
    if (ok) setState(() => _listening = true);
  }

  Widget _row(IconData i, String title, {String? sub, VoidCallback? onTap, bool browse = false}) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: Row(children: [
          Icon(i, size: 20, color: cs.onSurfaceVariant),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15)),
            if (sub != null) Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ])),
          if (browse) FilledButton.tonal(style: FilledButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 10)), onPressed: () => _browseForMe(title), child: const Text('Browse for Me', style: TextStyle(fontSize: 12))),
        ]),
      ),
    );
  }

  Widget _label(String t) => Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 2), child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final q = _c.text.trim().toLowerCase();
    final hist = Store.history;
    final openTabs = [for (var i = 0; i < tabs.list.length; i++) if (!tabs.list[i].isHome && (q.isEmpty || tabs.list[i].title.toLowerCase().contains(q) || (tabs.list[i].url ?? '').contains(q))) i];
    final histMatch = hist.where((h) => q.isEmpty || '${h['t']}'.toLowerCase().contains(q) || '${h['u']}'.contains(q)).take(q.isEmpty ? 5 : 3).toList();
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(10, 60, 10, MediaQuery.of(context).viewInsets.bottom + 10),
        child: Material(
          color: cs.surface,
          elevation: 8,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: ListView(shrinkWrap: true, reverse: false, children: [
                if (openTabs.isNotEmpty) _label('OPEN TABS'),
                for (final i in openTabs.take(4)) _row(Icons.tab, tabs.list[i].title, sub: hostOf(tabs.list[i].url), onTap: () { tabs.select(i); Navigator.pop(context); }),
                if (histMatch.isNotEmpty) _label(q.isEmpty ? 'RECENT' : 'HISTORY'),
                for (final h in histMatch) _row(Icons.history, '${h['t']}', sub: hostOf(h['u']), onTap: () => _go('${h['u']}')),
                if (q.isNotEmpty) _label('SUGGESTIONS'),
                if (q.isNotEmpty) _row(Icons.search, _c.text.trim(), onTap: () => _go(_c.text), browse: true),
                for (final s in _sugg.where((s) => s.toLowerCase() != q)) _row(Icons.search, s, onTap: () => _go(s), browse: true),
                const SizedBox(height: 4),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: TextField(
                controller: _c,
                autofocus: true,
                textInputAction: TextInputAction.go,
                onChanged: _onChanged,
                onSubmitted: _go,
                decoration: InputDecoration(
                  hintText: 'Search, type a URL or ask AI',
                  filled: true,
                  fillColor: cs.surfaceContainerHighest,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: Icon(_listening ? Icons.mic : Icons.mic_none, color: _listening ? cs.error : null), tooltip: 'Voice', onPressed: _mic),
                    if (_c.text.isNotEmpty) IconButton(icon: const Icon(Icons.cancel), onPressed: () { _c.clear(); _onChanged(''); }),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
