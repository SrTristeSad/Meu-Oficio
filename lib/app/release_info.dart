import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Keep this synchronized with pubspec.yaml (checked by release tests).
const appVersion = '0.5.0-rc.1+6';

void registerSupplementalLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(
      'assets/licenses/third_party_extra.txt',
    );
    yield LicenseEntryWithLineBreaks(const [
      'archive',
      'image',
      'quiver',
      'DiceBear / Open Peeps',
    ], text);
  });
}
