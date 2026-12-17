import 'package:audio_engine/audio_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/di/injection.dart';
import 'app/licenses.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerAudioLicenses();
  registerFontLicenses();
  configureDependencies();
  runApp(const MelodyToMusicApp());
}
