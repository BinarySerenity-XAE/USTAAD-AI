import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

class PlatformAudioPlayer {
  web.HTMLAudioElement? _audio;
  String? _objectUrl;
  bool isPlaying = false;
  bool isPaused = false;

  Future<void> playWavBytes(
    Uint8List bytes, {
    void Function()? onDone,
  }) async {
    stop();
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: 'audio/wav'),
    );
    final url = web.URL.createObjectURL(blob);
    _objectUrl = url;
    final audio = web.HTMLAudioElement()..src = url;
    _audio = audio;
    audio.onended = ((web.Event _) {
      isPlaying = false;
      isPaused = false;
      onDone?.call();
    }).toJS;
    isPlaying = true;
    isPaused = false;
    await audio.play().toDart;
  }

  void pauseOrResume({void Function()? onStateChanged}) {
    final a = _audio;
    if (a == null) return;
    if (!a.paused) {
      a.pause();
      isPaused = true;
      isPlaying = false;
    } else {
      a.play();
      isPaused = false;
      isPlaying = true;
    }
    onStateChanged?.call();
  }

  void stop() {
    _audio?.pause();
    _audio = null;
    if (_objectUrl != null) {
      web.URL.revokeObjectURL(_objectUrl!);
      _objectUrl = null;
    }
    isPlaying = false;
    isPaused = false;
  }
}
