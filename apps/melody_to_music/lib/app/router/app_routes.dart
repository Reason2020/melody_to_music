/// Route paths, kept in one place so features never hard-code strings.
abstract final class AppRoutes {
  static const String learn = '/learn';
  static String lesson(String id) => '/learn/lesson/$id';
  static const String playground = '/playground';
  static const String progress = '/progress';
  static const String keyboard = '/playground/keyboard';
  static const String intervals = '/playground/intervals';
  static const String scales = '/playground/scales';
  static const String chords = '/playground/chords';
  static const String progressions = '/playground/progressions';
  static const String rhythm = '/playground/rhythm';
  static const String audioLab = '/playground/audio-lab';
  static const String about = '/about';
}
