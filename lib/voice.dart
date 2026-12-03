import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'store.dart';
import 'theme.dart';

class Voice {
  static final _tts = FlutterTts();
  static final _stt = SpeechToText();

  static String _clean(String t) => t.replaceAll(RegExp(r'[*_#`>]'), '');

  /// Speaks with a female or male voice (from Settings). Which voices exist depends on the phone's TTS engine.
  static Future<void> speak(String text, {String? gender}) async {
    await _tts.stop();
    final female = (gender ?? Store.voice) == 'female';
    try {
      final vs = (await _tts.getVoices as List?) ?? [];
      final en = vs.map((v) => Map<String, dynamic>.from(v as Map)).where((v) => (v['locale'] ?? '').toString().toLowerCase().startsWith('en')).toList();
      final keys = female ? ['#female', '-sfg', '-tpf', '-tpc', '-iob', '-iog'] : ['#male', '-iol', '-iom', '-tpd', '-rjs'];
      final pick = en.firstWhere((v) => keys.any((k) => v['name'].toString().toLowerCase().contains(k)), orElse: () => <String, dynamic>{});
      if (pick.isNotEmpty) await _tts.setVoice({'name': pick['name'], 'locale': pick['locale']});
    } catch (_) {}
    await _tts.setPitch(female ? 1.15 : 0.8);
    await _tts.setSpeechRate(0.5);
    await _tts.speak(_clean(text));
  }

  static Future<void> stop() => _tts.stop();

  static Future<bool> listen(void Function(String text, bool done) cb) async {
    final ok = await _stt.initialize();
    if (!ok) { toast('Microphone or speech service not available'); return false; }
    _stt.listen(onResult: (r) => cb(r.recognizedWords, r.finalResult));
    return true;
  }

  static Future<void> stopListening() => _stt.stop();
}
