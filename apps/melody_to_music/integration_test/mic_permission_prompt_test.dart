// M11 device check helper (iOS simulator or phone): asking for the
// microphone must show the system prompt. If permission_handler was built
// without microphone support, request() returns at once without a prompt.
// Run: fvm flutter test integration_test/mic_permission_prompt_test.dart -d <device>
import 'dart:io';

import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('requesting the microphone shows the system prompt', (_) async {
    final input = RecordAudioInput();
    final before = await input.permission();
    // ignore: avoid_print — device-check output read by the developer.
    print('MIC_STATUS_BEFORE=${before.name}');
    if (before == MicPermission.granted) {
      return; // already allowed: nothing to show
    }
    final answered = await Future.any([
      input.requestPermission().then((p) => 'answered:${p.name}'),
      Future<String>.delayed(const Duration(seconds: 6), () => 'prompt-open'),
    ]);
    // ignore: avoid_print — device-check output read by the developer.
    print('MIC_REQUEST=$answered');
    expect(
      answered,
      'prompt-open',
      reason:
          'request() returned without a prompt on ${Platform.operatingSystem}',
    );
  }, skip: !(Platform.isIOS || Platform.isAndroid));
}
