import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// The game master's voice, in French, using the phone's own speech engine.
///
/// When the phone cannot speak, [say] simply waits a moment so the game
/// keeps the same rhythm.
class NarratorVoice {
  NarratorVoice({required this.enabled});

  /// Off when a human reads the lines.
  final bool enabled;

  FlutterTts? _tts;
  bool _ready = false;
  int _token = 0;

  Future<void> _init() async {
    if (_ready || !enabled) return;
    _ready = true;
    try {
      final tts = FlutterTts();
      await tts.setLanguage('fr-FR');
      await tts.setSpeechRate(0.45);
      await tts.setPitch(0.9);
      await tts.awaitSpeakCompletion(true);
      _tts = tts;
    } catch (error) {
      debugPrint('Narrator voice unavailable: $error');
    }
  }

  /// Speaks [line] and completes when it has been said. A new line cuts
  /// the previous one.
  Future<void> say(String line) async {
    final token = ++_token;
    if (!enabled) return;
    await _init();
    final tts = _tts;
    if (tts == null) {
      await Future<void>.delayed(Duration(milliseconds: 60 * line.length));
      return;
    }
    try {
      await tts.stop();
      if (token != _token) return;
      await tts.speak(line).timeout(const Duration(seconds: 20));
    } catch (_) {
      // A voice that fails must never block the game.
    }
  }

  Future<void> stop() async {
    _token++;
    try {
      await _tts?.stop();
    } catch (_) {}
  }
}
