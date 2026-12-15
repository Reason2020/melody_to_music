import 'package:audio_engine/audio_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/di/injection.dart';
import 'features/settings/application/settings_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerAudioLicenses();
  configureDependencies();
  // Settings decide the first screen (welcome tour or Learn), so they are
  // loaded before the app starts. A storage error falls back to defaults.
  await getIt<SettingsCubit>().load();
  runApp(const MelodyToMusicApp());
}
