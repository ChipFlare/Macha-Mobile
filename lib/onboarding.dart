import 'package:flutter/material.dart';
import 'home.dart';
import 'settings.dart';
import 'store.dart';
import 'theme.dart';
import 'voice.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _c = PageController();
  int _i = 0;
  static const _n = 5;

  void _next() => _c.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
  void _finish() {
    Store.onboarded = true;
    Voice.stop();
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const BrowserShell()));
  }

  Widget _title(String t, String s) => Column(children: [
        Text(t, textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(s, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.4)),
        const SizedBox(height: 22),
      ]);

  Widget _page(Widget child) => Center(child: SingleChildScrollView(padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12), child: child));

  Widget _feature(IconData i, String t, String s) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(children: [
        CircleAvatar(radius: 24, backgroundColor: cs.primaryContainer, child: Icon(i, color: cs.onPrimaryContainer)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)), Text(s)])),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(gradient: bgGradient(context)),
        child: SafeArea(
          child: Column(children: [
            Align(alignment: Alignment.centerRight, child: TextButton(onPressed: _finish, child: Opacity(opacity: _i == _n - 1 ? 0 : 1, child: const Text('Skip')))),
            Expanded(
              child: PageView(controller: _c, onPageChanged: (i) => setState(() => _i = i), children: [
                _page(Column(mainAxisSize: MainAxisSize.min, children: [
                  TweenAnimationBuilder<double>(tween: Tween(begin: .6, end: 1), duration: const Duration(milliseconds: 900), curve: Curves.elasticOut, builder: (_, v, c) => Transform.scale(scale: v, child: c), child: const Logo(size: 150)),
                  const SizedBox(height: 30),
                  _title('Welcome to Macha', 'A calm, fast browser with an AI that can actually browse for you.'),
                ])),
                _page(Column(mainAxisSize: MainAxisSize.min, children: [
                  _title('Make it yours', 'Pick a name, a colour mood and a look. You can change all of this later.'),
                  TextField(onChanged: (v) => Store.userName = v, textCapitalization: TextCapitalization.words, decoration: InputDecoration(hintText: 'What should we call you?', filled: true, fillColor: cs.surface.withOpacity(.7), prefixIcon: const Icon(Icons.person_outline), border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none))),
                  const SizedBox(height: 22),
                  const PalettePicker(),
                  const SizedBox(height: 22),
                  const ModePicker(),
                ])),
                _page(Column(mainAxisSize: MainAxisSize.min, children: [
                  _title('A browser with a brain', 'Everything below works with the AI you choose next.'),
                  _feature(Icons.travel_explore, 'Browse for Me', 'Say what you want and Macha opens, clicks and scrolls.'),
                  _feature(Icons.psychology_alt_outlined, 'Memory', 'Remembers your preferences and past chats.'),
                  _feature(Icons.record_voice_over_outlined, 'Voice', 'Talk to it and hear answers in a female or male voice.'),
                  _feature(Icons.tab, 'Tabs, Spotlight and Archive', 'Fast tab switcher, smart search and full history.'),
                ])),
                _page(Column(mainAxisSize: MainAxisSize.min, children: [
                  _title('Pick your AI', 'Use Gemini, GPT or Claude with your own API key. Stored encrypted on your phone.'),
                  ProviderForm(buttonLabel: 'Save and continue', onDone: _next),
                  TextButton(onPressed: _next, child: const Text('Set up later')),
                ])),
                _page(Column(mainAxisSize: MainAxisSize.min, children: [
                  _title('Choose a voice', 'Tap a card to hear it.'),
                  const VoicePicker(),
                  const SizedBox(height: 28),
                  SizedBox(width: double.infinity, child: FilledButton.icon(style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)), onPressed: _finish, icon: const Icon(Icons.local_cafe), label: const Text('Start browsing'))),
                ])),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var k = 0; k < _n; k++)
                  AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.all(4), width: k == _i ? 24 : 8, height: 8, decoration: BoxDecoration(color: k == _i ? cs.primary : cs.onSurface.withOpacity(.25), borderRadius: BorderRadius.circular(4))),
                if (_i < 2) ...[const SizedBox(width: 20), FilledButton(onPressed: _next, child: const Text('Next'))],
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
