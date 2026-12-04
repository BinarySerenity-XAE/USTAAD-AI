import 'dart:typed_data';

class PlatformAudioPlayer {
  bool isPlaying = false;
  bool isPaused = false;

  Future<void> playWavBytes(
    Uint8List bytes, {
    void Function()? onDone,
  }) async {
    onDone?.call();
  }

  void pauseOrResume({void Function()? onStateChanged}) {
    onStateChanged?.call();
  }

  void stop() {
    isPlaying = false;
    isPaused = false;
  }
}
