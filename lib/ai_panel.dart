import 'package:flutter/material.dart';
import 'agent.dart';
import 'ai_service.dart';
import 'settings.dart';
import 'store.dart';
import 'theme.dart';
import 'voice.dart';

void showAiPanel(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const AiPanel(),
    );

class AiPanel extends StatefulWidget {
  const AiPanel({super.key});
  @override
  State<AiPanel> createState() => _AiPanelState();
}

class _AiPanelState extends State<AiPanel> {
  final _q = TextEditingController();
  final _sc = ScrollController();
  bool _listening = false;

  void _scroll() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_sc.hasClients) _sc.animateTo(_sc.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  Future<void> _send([String? t]) async {
    final text = (t ?? _q.text).trim();
    if (text.isEmpty || Agent.st.running) return;
    _q.clear();
    final f = Agent.run(text);
    setState(() {});
    _scroll();
    final a = await f;
    if (!mounted) return;
    setState(() {});
    _scroll();
    if (Store.autoSpeak) Voice.speak(a);
  }

  Future<void> _mic() async {
    if (_listening) { await Voice.stopListening(); setState(() => _listening = false); return; }
    final ok = await Voice.listen((t, done) {
      if (!mounted) return;
      setState(() { _q.text = t; if (done) _listening = false; });
      if (done) _send();
    });
    if (ok) setState(() => _listening = true);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final p = Store.provider;
    final chat = Store.chat;
    const chips = ['Summarize this page', 'Key points', 'Explain simply', 'What can you do?'];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * .8,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
            child: Row(children: [
              Icon(Icons.auto_awesome, color: cs.primary),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsPage())); if (mounted) setState(() {}); },
                  child: Text('Macha AI  ${p.shortLabel}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
              IconButton(tooltip: 'Voice: ${Store.voice}', icon: Icon(Store.voice == 'female' ? Icons.face_3 : Icons.face_6), onPressed: () => setState(() => Store.voice = Store.voice == 'female' ? 'male' : 'female')),
              IconButton(tooltip: 'Read answers aloud', icon: Icon(Store.autoSpeak ? Icons.volume_up : Icons.volume_off), onPressed: () { setState(() => Store.autoSpeak = !Store.autoSpeak); if (!Store.autoSpeak) Voice.stop(); }),
              IconButton(tooltip: 'Memory', icon: const Icon(Icons.psychology_alt_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MemoryPage()))),
              IconButton(tooltip: 'Clear chat', icon: const Icon(Icons.delete_outline), onPressed: () => setState(Store.clearChat)),
            ]),
          ),
          Expanded(
            child: chat.isEmpty
                ? Center(child: Padding(padding: const EdgeInsets.all(28), child: Text('${Store.userName.isEmpty ? 'Hi' : 'Hi ${Store.userName}'}! Ask me anything, or tell me what to do in the browser: "find cheap flights to Colombo" or "open the BBC and read me the top story".', textAlign: TextAlign.center)))
                : ListView.builder(
                    controller: _sc,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: chat.length,
                    itemBuilder: (_, i) {
                      final m = chat[i], me = m['r'] == 'user';
                      return Align(
                        alignment: me ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .8),
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                          decoration: BoxDecoration(color: me ? cs.primaryContainer : cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(18)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                            SelectableText('${m['t']}', style: const TextStyle(height: 1.4)),
                            if (!me) InkWell(onTap: () => Voice.speak('${m['t']}'), child: Padding(padding: const EdgeInsets.only(top: 6), child: Icon(Icons.volume_up_outlined, size: 18, color: cs.primary))),
                          ]),
                        ),
                      );
                    },
                  ),
          ),
          ListenableBuilder(
            listenable: Agent.st,
            builder: (_, __) => Agent.st.running
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Row(children: [
                      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(Agent.st.log.isEmpty ? 'Thinking...' : Agent.st.log.last, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      TextButton(onPressed: () => Agent.st.cancel = true, child: const Text('Stop')),
                    ]),
                  )
                : const SizedBox.shrink(),
          ),
          SizedBox(
            height: 42,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [for (final c in chips) Padding(padding: const EdgeInsets.only(right: 8), child: ActionChip(label: Text(c), onPressed: () => _send(c)))]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            child: TextField(
              controller: _q,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: 'Ask or tell Macha what to do',
                filled: true,
                fillColor: cs.surfaceContainerHighest,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(26), borderSide: BorderSide.none),
                prefixIcon: IconButton(icon: Icon(_listening ? Icons.mic : Icons.mic_none, color: _listening ? cs.error : null), tooltip: 'Speak', onPressed: _mic),
                suffixIcon: IconButton(icon: Icon(Icons.arrow_upward, color: cs.primary), tooltip: 'Send', onPressed: _send),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
