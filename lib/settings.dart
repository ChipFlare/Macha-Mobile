import 'package:flutter/material.dart';
import 'adblock.dart';
import 'ai_service.dart';
import 'store.dart';
import 'theme.dart';
import 'voice.dart';

class PalettePicker extends StatelessWidget {
  const PalettePicker({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(valueListenable: Store.rev, builder: (_, __, ___) => Wrap(spacing: 14, runSpacing: 10, children: [
        for (var i = 0; i < palettes.length; i++)
          GestureDetector(
            onTap: () => Store.paletteId = i,
            child: Column(children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 52, height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [palettes[i].seed, palettes[i].light[0]]),
                  border: Border.all(color: Store.paletteId == i ? Theme.of(context).colorScheme.onSurface : Colors.transparent, width: 3),
                ),
                child: Store.paletteId == i ? const Icon(Icons.check, color: Colors.white) : null,
              ),
              const SizedBox(height: 4),
              Text(palettes[i].name, style: const TextStyle(fontSize: 11)),
            ]),
          ),
      ]));
}

class ModePicker extends StatelessWidget {
  const ModePicker({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(valueListenable: Store.rev, builder: (_, __, ___) => SegmentedButton<int>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 0, icon: Icon(Icons.brightness_auto), label: Text('Auto')),
          ButtonSegment(value: 1, icon: Icon(Icons.light_mode), label: Text('Light')),
          ButtonSegment(value: 2, icon: Icon(Icons.dark_mode), label: Text('Dark')),
        ],
        selected: {Store.themeMode},
        onSelectionChanged: (s) => Store.themeMode = s.first,
      ));
}

class VoicePicker extends StatefulWidget {
  const VoicePicker({super.key});
  @override
  State<VoicePicker> createState() => _VoicePickerState();
}

class _VoicePickerState extends State<VoicePicker> {
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget card(String g, IconData i, String label) {
      final sel = Store.voice == g;
      return Expanded(
        child: GestureDetector(
          onTap: () { setState(() => Store.voice = g); Voice.speak("Hi, I'm Macha. Ready to browse?", gender: g); },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 18),
            decoration: BoxDecoration(
              color: sel ? cs.primaryContainer : cs.surface.withOpacity(.6),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: sel ? cs.primary : Colors.transparent, width: 2),
            ),
            child: Column(children: [
              Icon(i, size: 40, color: cs.primary),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
              const Text('Tap to hear', style: TextStyle(fontSize: 11)),
            ]),
          ),
        ),
      );
    }
    return Row(children: [card('female', Icons.face_3, 'Female'), const SizedBox(width: 12), card('male', Icons.face_6, 'Male')]);
  }
}

/// Provider picker + model + API key.
class ProviderForm extends StatefulWidget {
  final String buttonLabel;
  final VoidCallback onDone;
  const ProviderForm({super.key, required this.buttonLabel, required this.onDone});
  @override
  State<ProviderForm> createState() => _ProviderFormState();
}

class _ProviderFormState extends State<ProviderForm> {
  AiProvider p = Store.provider;
  final model = TextEditingController();
  final key = TextEditingController();
  bool hide = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    model.text = Store.model(p);
    key.text = await Store.key(p) ?? '';
    if (mounted) setState(() {});
  }
  Future<void> _save() async {
    Store.provider = p;
    final m = model.text.trim();
    await Store.setModel(p, m.isEmpty ? p.defaultModel : m);
    await Store.setKey(p, key.text.trim());
    widget.onDone();
  }
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        SegmentedButton<AiProvider>(
          segments: [for (final v in AiProvider.values) ButtonSegment(value: v, label: Text(v.shortLabel))],
          selected: {p},
          onSelectionChanged: (s) { p = s.first; _load(); },
        ),
        const SizedBox(height: 14),
        TextField(controller: model, decoration: InputDecoration(labelText: 'Model', helperText: 'Default: ${p.defaultModel}', border: const OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(
          controller: key, obscureText: hide, autocorrect: false,
          decoration: InputDecoration(
            labelText: '${p.label} API key', helperText: 'Stored encrypted on this device only.', border: const OutlineInputBorder(),
            suffixIcon: IconButton(icon: Icon(hide ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => hide = !hide)),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(width: double.infinity, child: FilledButton(style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)), onPressed: _save, child: Text(widget.buttonLabel))),
      ]);
}

class MemoryPage extends StatefulWidget {
  const MemoryPage({super.key});
  @override
  State<MemoryPage> createState() => _MemoryPageState();
}

class _MemoryPageState extends State<MemoryPage> {
  Future<void> _add() async {
    final c = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add a memory'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'I prefer short answers')),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, c.text), child: const Text('Save'))],
      ),
    );
    if (v != null) setState(() => Store.addMemory(v));
  }
  @override
  Widget build(BuildContext context) {
    final m = Store.memories;
    return Scaffold(
      appBar: AppBar(title: const Text('AI memory'), actions: [IconButton(icon: const Icon(Icons.add), tooltip: 'Add', onPressed: _add)]),
      body: m.isEmpty
          ? const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('Nothing yet. Macha remembers lasting facts and preferences you share while chatting, and you can add your own here.', textAlign: TextAlign.center)))
          : ListView(children: [for (final f in m) ListTile(leading: const Icon(Icons.psychology_alt_outlined), title: Text(f), trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => setState(() => Store.removeMemory(f))))]),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Widget _h(String t) => Padding(padding: const EdgeInsets.fromLTRB(0, 24, 0, 10), child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)));
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 40), children: [
          _h('Your name'),
          TextFormField(initialValue: Store.userName, onChanged: (v) => Store.userName = v, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'What should Macha call you?')),
          _h('Look and feel'),
          const PalettePicker(),
          const SizedBox(height: 14),
          const ModePicker(),
          _h('AI voice'),
          const VoicePicker(),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Read answers aloud'), value: Store.autoSpeak, onChanged: (v) => setState(() => Store.autoSpeak = v)),
          _h('AI model'),
          ProviderForm(buttonLabel: 'Save', onDone: () => toast('Saved')),
          _h('Browsing'),
          ValueListenableBuilder<int>(
            valueListenable: Adblock.total,
            builder: (_, n, __) => SwitchListTile(contentPadding: EdgeInsets.zero, secondary: const Icon(Icons.shield_outlined), title: const Text('Ad blocker'), subtitle: Text('$n ads and trackers blocked'), value: Store.adblock, onChanged: (v) => setState(() => Store.adblock = v)),
          ),
          _h('Memory and data'),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.psychology_alt_outlined), title: const Text('AI memory'), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MemoryPage()))),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.chat_bubble_outline), title: const Text('Clear AI chat history'), onTap: () { Store.clearChat(); toast('Chat cleared'); }),
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.history_toggle_off), title: const Text('Clear browsing history'), onTap: () { Store.clearHistory(); toast('History cleared'); }),
        ]),
      );
}
