import 'package:audio_engine/audio_engine.dart';

/// Turns key presses into sounding notes: one voice per held key, released
/// when the key is let go. Shared by every keyboard that just needs to sound.
final class KeySounder {
  KeySounder(this._audio);

  final AudioEngine _audio;
  final Map<int, VoiceId> _voices = {};

  void down(int midi) {
    if (!_audio.isReady) return;
    final previous = _voices.remove(midi);
    if (previous != null) _audio.noteOff(previous);
    _voices[midi] = _audio.noteOn(midi);
  }

  void up(int midi) {
    final voice = _voices.remove(midi);
    if (voice != null) _audio.noteOff(voice);
  }

  void releaseAll() {
    _voices.values.forEach(_audio.noteOff);
    _voices.clear();
  }
}
