// Renders the native launch images and app icons from [LogoPainter], so they
// always match the logo drawn in the app. Not part of the normal test run.
//
//   cd apps/melody_to_music
//   ../../.fvm/flutter_sdk/bin/flutter test tool/render_brand_assets_test.dart
//
// Writes PNGs into ios/, macos/ and android/ (see the paths below). iOS app
// icons are written without an alpha channel, as the App Store requires.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:melody_to_music/shared/widgets/app_logo.dart';

/// Android density buckets and their scale factors.
const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

void main() {
  testWidgets('render brand assets', (tester) async {
    await tester.runAsync(() async {
      // iOS launch image: the badge, 120 pt, transparent around it.
      for (final (scale, suffix) in [(1, ''), (2, '@2x'), (3, '@3x')]) {
        await _write(
          'ios/Runner/Assets.xcassets/LaunchImage.imageset/'
          'LaunchImage$suffix.png',
          120 * scale,
          const LogoPainter(),
        );
      }

      // iOS app icons: full-bleed square (iOS rounds the corners), no alpha.
      final contents = jsonDecode(
        File('ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json')
            .readAsStringSync(),
      ) as Map<String, Object?>;
      final iosIcons = contents['images']! as List<Object?>;
      for (final entry in iosIcons.cast<Map<String, Object?>>()) {
        final points = double.parse((entry['size']! as String).split('x')[0]);
        final scale = int.parse(
          (entry['scale']! as String).replaceAll('x', ''),
        );
        await _write(
          'ios/Runner/Assets.xcassets/AppIcon.appiconset/${entry['filename']}',
          (points * scale).round(),
          // Smaller artwork: iOS masks the corners.
          const LogoPainter(
            background: LogoBackground.fullBleed,
            artworkScale: 0.82,
          ),
          opaque: true,
        );
      }

      // macOS app icons: the badge with the usual margin around it.
      for (final px in [16, 32, 64, 128, 256, 512, 1024]) {
        await _write(
          'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_$px.png',
          px,
          const LogoPainter(),
          margin: 0.1,
        );
      }

      const res = 'android/app/src/main/res';
      for (final MapEntry(key: bucket, value: d) in _densities.entries) {
        // Legacy launcher icon (Android 7 and older launchers).
        await _write(
          '$res/mipmap-$bucket/ic_launcher.png',
          (48 * d).round(),
          const LogoPainter(),
          margin: 0.08,
        );
        // Adaptive icon foreground (108 dp; artwork inside the 66 dp safe
        // zone). The background is a gradient drawable.
        await _write(
          '$res/drawable-$bucket/ic_launcher_foreground.png',
          (108 * d).round(),
          const LogoPainter(
            background: LogoBackground.none,
            artworkScale: 0.58,
          ),
        );
        // Launch screen before Android 12: the badge, 128 dp.
        await _write(
          '$res/drawable-$bucket/splash_logo.png',
          (128 * d).round(),
          const LogoPainter(),
        );
        // Android 12+ splash icon: 288 dp canvas, masked to a 192 dp circle;
        // a 128 dp badge fits inside it.
        await _write(
          '$res/drawable-$bucket/splash_icon.png',
          (288 * d).round(),
          const LogoPainter(),
          margin: (288 - 128) / 2 / 288,
        );
      }
    });
  });
}

/// Paints [painter] into a [px]×[px] PNG at [path]. [margin] is the share of
/// each side left empty. With [opaque], the PNG has no alpha channel.
Future<void> _write(
  String path,
  int px,
  CustomPainter painter, {
  double margin = 0,
  bool opaque = false,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final inset = px * margin;
  canvas.translate(inset, inset);
  painter.paint(canvas, Size.square(px - 2 * inset));
  final image = await recorder.endRecording().toImage(px, px);
  final rgba = (await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  ))!.buffer.asUint8List();
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(_encodePng(rgba, px, px, opaque: opaque));
}

/// Minimal PNG encoder (8-bit RGBA, or RGB when [opaque]).
Uint8List _encodePng(Uint8List rgba, int w, int h, {required bool opaque}) {
  final channels = opaque ? 3 : 4;
  final raw = BytesBuilder();
  for (var y = 0; y < h; y++) {
    raw.addByte(0); // filter: none
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      raw.add(rgba.sublist(i, i + channels));
    }
  }
  final out = BytesBuilder()
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final typed = [...ascii.encode(type), ...data];
    out
      ..add(_u32(data.length))
      ..add(typed)
      ..add(_u32(_crc32(typed)));
  }

  chunk('IHDR', [
    ..._u32(w),
    ..._u32(h),
    8, // bit depth
    if (opaque) 2 else 6, // colour type: RGB or RGBA
    0, 0, 0, // compression, filter, interlace
  ]);
  chunk('IDAT', ZLibCodec(level: 9).encode(raw.takeBytes()));
  chunk('IEND', const []);
  return out.takeBytes();
}

List<int> _u32(int v) => [v >> 24 & 255, v >> 16 & 255, v >> 8 & 255, v & 255];

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = c & 1 != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 255] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}
