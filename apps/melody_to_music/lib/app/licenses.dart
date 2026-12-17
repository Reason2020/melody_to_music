import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Credit shown on the About & credits screen (ADR 0012).
const String bravuraAttribution =
    'Bravura music font by Steinberg Media Technologies GmbH, licensed under '
    'the SIL Open Font License 1.1 (https://openfontlicense.org). '
    'Included unmodified.';

/// Adds the Bravura music font's licence (SIL OFL 1.1, which must accompany
/// the font) to Flutter's licence registry (ADR 0012).
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Bravura music font'], text);
  });
}
