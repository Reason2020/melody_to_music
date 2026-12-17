// The Bravura font's OFL licence must ship with the font and be listed on the
// licences page (ADR 0012).
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:melody_to_music/app/licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the Bravura OFL licence is registered', () async {
    registerFontLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    final bravura = entries.where(
      (e) => e.packages.contains('Bravura music font'),
    );
    expect(bravura, hasLength(1));
    final text = bravura.single.paragraphs.map((p) => p.text).join('\n');
    expect(text, contains('SIL OPEN FONT LICENSE Version 1.1'));
    expect(text, contains('Reserved Font Name "Bravura"'));
  });
}
