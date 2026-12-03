import 'package:flutter/material.dart';
import 'store.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();
void toast(String m) => messengerKey.currentState
  ?..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

class Palette {
  final String name;
  final Color seed;
  final List<Color> light, dark;
  const Palette(this.name, this.seed, this.light, this.dark);
}

const palettes = [
  Palette('Matcha', Color(0xFF7DB22E), [Color(0xFFD6F5B8), Color(0xFFF9FAE6), Color(0xFFFFE4F1)], [Color(0xFF1B2A12), Color(0xFF10170B), Color(0xFF241B26)]),
  Palette('Sakura', Color(0xFFE8618C), [Color(0xFFFFD6E8), Color(0xFFFFF7FA), Color(0xFFE6DDFF)], [Color(0xFF301626), Color(0xFF1A0F16), Color(0xFF1E1A34)]),
  Palette('Ocean', Color(0xFF2F80ED), [Color(0xFFBFE0FF), Color(0xFFEAF6FF), Color(0xFFE3D9FF)], [Color(0xFF0E2038), Color(0xFF0B1522), Color(0xFF1C1A3C)]),
  Palette('Sunset', Color(0xFFF2994A), [Color(0xFFFFD9A8), Color(0xFFFFF1E0), Color(0xFFFFC9E0)], [Color(0xFF3A1D10), Color(0xFF22130C), Color(0xFF34162A)]),
  Palette('Lavender', Color(0xFF8B6CE0), [Color(0xFFDCD0FF), Color(0xFFF6F1FF), Color(0xFFFFD6F0)], [Color(0xFF261C44), Color(0xFF151024), Color(0xFF2E1832)]),
];

Palette get pal => palettes[Store.paletteId.clamp(0, palettes.length - 1)];

LinearGradient bgGradient(BuildContext c) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: Theme.of(c).brightness == Brightness.dark ? pal.dark : pal.light);

String toUrl(String input) {
  final s = input.trim();
  if (s.isEmpty) return 'https://www.google.com';
  final looksLikeUrl = !s.contains(' ') && (s.contains('.') || s.startsWith('http'));
  if (!looksLikeUrl) return 'https://www.google.com/search?q=${Uri.encodeComponent(s)}';
  return s.startsWith('http') ? s : 'https://$s';
}

String hostOf(String? u) => u == null ? '' : (Uri.tryParse(u)?.host.replaceFirst('www.', '') ?? u);

Widget letterAvatar(String s, ColorScheme cs, {double r = 16}) => CircleAvatar(
    radius: r,
    backgroundColor: cs.primaryContainer,
    child: Text(s.isEmpty ? '?' : s[0].toUpperCase(), style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w700, fontSize: r * .9)));

class Favicon extends StatelessWidget {
  final String? url, title;
  final ColorScheme cs;
  final double size;
  const Favicon(this.url, this.title, this.cs, {super.key, this.size = 24});
  @override
  Widget build(BuildContext context) {
    final h = hostOf(url);
    if (h.isEmpty) return letterAvatar(title ?? '', cs, r: size / 2);
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * .25),
      child: Image.network('https://www.google.com/s2/favicons?domain=$h&sz=128', width: size, height: size,
          errorBuilder: (_, __, ___) => letterAvatar(title ?? '', cs, r: size / 2)),
    );
  }
}

/// The Macha pixel-cup logo, drawn in code so it stays crisp at any size.
class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 96});
  @override
  Widget build(BuildContext context) => SizedBox(width: size, height: size, child: CustomPaint(painter: _LogoPainter()));
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 32;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(9 * u)), Paint()..color = const Color(0xFFF9FAE6));
    void r(double x, double y, double w, double h, int c) =>
        canvas.drawRect(Rect.fromLTWH(x * u, y * u, w * u, h * u), Paint()..color = Color(c)..isAntiAlias = false);
    const g = 0xFF7DB22E, l = 0xFF8CBF3C, d = 0xFF4F7F1B;
    r(12, 4, 2, 5, g); r(15, 3, 2, 7, g); r(18, 5, 2, 4, g);
    r(8, 14, 14, 8, l); r(10, 22, 10, 2, g); r(8, 14, 1.5, 8, d);
    r(22, 15, 3, 1.5, d); r(24, 15, 1.5, 4, d); r(22, 18, 3, 1.5, d); r(11, 25, 8, 1.5, d);
  }
  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}
