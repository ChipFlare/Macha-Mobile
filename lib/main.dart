import 'package:flutter/material.dart';
import 'home.dart';
import 'onboarding.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.init();
  runApp(const MachaApp());
}

class MachaApp extends StatelessWidget {
  const MachaApp({super.key});
  ThemeData _t(Brightness b) => ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: pal.seed, brightness: b));
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Store.rev,
        builder: (_, __, ___) => MaterialApp(
          title: 'Macha',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: messengerKey,
          themeMode: ThemeMode.values[Store.themeMode],
          theme: _t(Brightness.light),
          darkTheme: _t(Brightness.dark),
          home: Store.onboarded ? const BrowserShell() : const OnboardingPage(),
        ),
      );
}
