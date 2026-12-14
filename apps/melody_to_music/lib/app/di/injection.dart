import 'package:get_it/get_it.dart';

/// The app-wide service locator.
///
/// Only composition-root code (this folder and route builders) should read from
/// it. Widgets and Cubits receive their dependencies through constructors.
final GetIt getIt = GetIt.instance;

/// Registers app dependencies. Grows as features add repositories and services.
void configureDependencies() {
  // Intentionally empty in M0. The audio engine (M2) and repositories (M4)
  // register here.
}
