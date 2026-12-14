import 'package:flutter/foundation.dart';

import 'piano_samples.dart';

/// Adds the piano sample credit (required by CC BY 3.0) to Flutter's licence
/// registry, so it appears on the app's licences page.
void registerAudioLicenses() {
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks([
        'Salamander Grand Piano',
      ], PianoSamples.attribution),
    ),
  );
}
