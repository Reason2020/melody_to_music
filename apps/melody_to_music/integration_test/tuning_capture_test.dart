// Captures the engine's real output for a few notes and writes raw float32
// mono files, so tools/audio_assets/measure_output_pitch.py can check that the
// tuning corrections are applied with the right sign and size.
// Run: fvm flutter test integration_test/tuning_capture_test.dart -d macos
import 'dart:io';
import 'dart:typed_data';

import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const notesToCheck = [48, 60, 69, 70, 71, 84, 96, 105, 108];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture notes for pitch measurement', (tester) async {
    final engine = SoloudAudioEngine();
    await engine.initialize();
    final soloud = SoLoud.instance;
    final dir = await Directory.systemTemp.createTemp('m2m_tuning');
    for (final midi in notesToCheck) {
      final samples = BytesBuilder();
      final sub = soloud.startMixerOutputStream().listen((chunk) {
        final data = ByteData.sublistView(chunk);
        final mono = ByteData(chunk.lengthInBytes ~/ 2);
        for (var i = 0, o = 0; i + 8 <= data.lengthInBytes; i += 8, o += 4) {
          final v =
              (data.getFloat32(i, Endian.little) +
                  data.getFloat32(i + 4, Endian.little)) /
              2;
          mono.setFloat32(o, v, Endian.little);
        }
        samples.add(mono.buffer.asUint8List());
      });
      engine.playNotes([midi], duration: const Duration(milliseconds: 1800));
      await Future<void>.delayed(const Duration(milliseconds: 2000));
      soloud.stopMixerOutputStream();
      await sub.cancel();
      File('${dir.path}/$midi.f32').writeAsBytesSync(samples.takeBytes());
    }
    // ignore: avoid_print
    print('CAPTURE_DIR=${dir.path}');
    await engine.dispose();
  });
}
