import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('Android mantém identidade, API 36 e versão do pubspec', () {
    final gradle = read('android/app/build.gradle.kts');
    expect(gradle, contains('applicationId = "com.srtriste.meu_oficio"'));
    expect(gradle, contains('compileSdk = 36'));
    expect(gradle, contains('targetSdk = 36'));
    expect(gradle, contains('versionCode = flutter.versionCode'));
    expect(gradle, contains('versionName = flutter.versionName'));
    final manifest = read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, isNot(contains('MANAGE_EXTERNAL_STORAGE')));
    expect(manifest, isNot(contains('READ_CONTACTS')));
    expect(
      File('android/gradle/wrapper/gradle-wrapper.jar').lengthSync(),
      greaterThan(10000),
    );
  });

  test('release exige chave local e nunca usa a assinatura debug', () {
    final gradle = read('android/app/build.gradle.kts');
    expect(gradle, contains('releaseSigningReady'));
    expect(gradle, contains('GradleException'));
    expect(gradle, contains('signingConfigs.getByName("upload")'));
    expect(gradle, isNot(contains('signingConfigs.getByName("debug")')));
    final example = read('android/key.properties.example');
    expect(example, contains('storePassword=\n'));
    expect(example, contains('keyPassword=\n'));
    expect(read('.gitignore'), contains('**/android/key.properties'));
  });

  test('scripts separam APK debug e AAB release e verificam resultado', () {
    final debug = read('scripts/validar_android.bat');
    expect(debug, isNot(contains('flutter create')));
    expect(debug, contains('--enforce-lockfile'));
    final release = read('scripts/gerar_aab.ps1');
    expect(release, contains("'appbundle', '--release'"));
    expect(release, contains('jarsigner'));
    expect(release, contains('BundleConfig.pb'));
    expect(release, contains('Get-FileHash'));
    expect(release, contains('exit 1'));
    expect(release, contains(r'Remove-Item -LiteralPath $bundle'));
  });
}
