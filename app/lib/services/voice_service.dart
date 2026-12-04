import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart';

import 'voice_audio_stub.dart'
    if (dart.library.js_interop) 'voice_audio_web.dart';

class VoiceService {
  final String Function() baseUrlProvider;
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  final PlatformAudioPlayer _webPlayer = PlatformAudioPlayer();

  VoiceService({required this.baseUrlProvider});

  bool _sttInitialized = false;
  bool _isSpeaking = false;
  bool _isPaused = false;
  bool _usingBackendAudio = false;
  String _lastText = '';
  bool _lastIsUrdu = false;

  bool get isSpeaking => _isSpeaking;
  bool get isPaused => _isPaused;

  String get _ttsEndpoint => '${baseUrlProvider()}/api/tts';

  Future<bool> _tryGeminiBackendTts(
    String text, {
    VoidCallback? onStateChanged,
  }) async {
    if (!kIsWeb) return false;
    try {
      final res = await http
          .post(
            Uri.parse(_ttsEndpoint),
            headers: {'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode({'text': text}),
          )
          .timeout(const Duration(seconds: 15));
      final ct = (res.headers['content-type'] ?? '').toLowerCase();
      if (res.statusCode == 200 && ct.contains('audio/wav') && res.bodyBytes.length > 100) {
        _usingBackendAudio = true;
        _isSpeaking = true;
        _isPaused = false;
        onStateChanged?.call();
        await _webPlayer.playWavBytes(
          res.bodyBytes,
          onDone: () {
            _isSpeaking = false;
            _isPaused = false;
            onStateChanged?.call();
          },
        );
        return true;
      }
    } catch (_) {}
    return false;
  }

  Future<void> _configureFemaleTts({required bool isUrdu}) async {
    try {
      await _tts.setLanguage(isUrdu ? 'ur-PK' : 'en-US');
      await _tts.setPitch(1.12);
      await _tts.setSpeechRate(kIsWeb ? 0.92 : 0.46);
      await _tts.setVolume(1.0);
    } catch (_) {}
  }

  Future<void> play(
    String text, {
    required bool isUrdu,
    VoidCallback? onStateChanged,
  }) async {
    await stop();
    _lastText = text;
    _lastIsUrdu = isUrdu;

    // 1. Prefer Gemini 3.8 Flash-Lite TTS (natural soft feminine Urdu & English!)
    final playedLive = await _tryGeminiBackendTts(text, onStateChanged: onStateChanged);
    if (playedLive) return;

    // 2. Fallback to device TTS
    _usingBackendAudio = false;
    try {
      _tts.setCompletionHandler(() {
        _isSpeaking = false;
        _isPaused = false;
        onStateChanged?.call();
      });
      await _configureFemaleTts(isUrdu: isUrdu);
      _isSpeaking = true;
      _isPaused = false;
      onStateChanged?.call();
      await _tts.speak(text);
    } catch (_) {
      _isSpeaking = false;
      _isPaused = false;
      onStateChanged?.call();
    }
  }

  Future<void> pauseOrResume({VoidCallback? onStateChanged}) async {
    if (_usingBackendAudio) {
      _webPlayer.pauseOrResume(onStateChanged: () {
        _isSpeaking = _webPlayer.isPlaying;
        _isPaused = _webPlayer.isPaused;
        onStateChanged?.call();
      });
      return;
    }
    try {
      if (_isSpeaking && !_isPaused) {
        await _tts.pause();
        _isPaused = true;
        onStateChanged?.call();
      } else if (_isPaused && _lastText.isNotEmpty) {
        await play(_lastText, isUrdu: _lastIsUrdu, onStateChanged: onStateChanged);
      }
    } catch (_) {
      await stop(onStateChanged: onStateChanged);
    }
  }

  Future<void> stop({VoidCallback? onStateChanged}) async {
    _webPlayer.stop();
    try {
      await _tts.stop();
    } catch (_) {}
    _isSpeaking = false;
    _isPaused = false;
    onStateChanged?.call();
  }

  Future<bool> startListening({
    required bool isUrdu,
    required void Function(String recognized) onResult,
  }) async {
    try {
      if (!_sttInitialized) {
        _sttInitialized = await _stt.initialize();
      }
      if (!_sttInitialized) return false;
      await _stt.listen(
        listenOptions: SpeechListenOptions(localeId: isUrdu ? 'ur_PK' : 'en_US'),
        onResult: (result) {
          onResult(result.recognizedWords);
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
