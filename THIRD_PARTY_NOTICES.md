# Dependency notices

The app displays dependency licenses under **About → Open-source licenses**. Flutter generates notices for Dart dependencies in the APK. The locked dependency graph is in [pubspec.lock](pubspec.lock).

| Dependency | License |
|---|---|
| Flutter SDK and Flutter Localizations | BSD-3-Clause |
| GetX 4.7.3 | MIT |
| GetStorage 2.1.1 | MIT |
| Xiph RNNoise v0.1.1 and the included model source | BSD-3-Clause |

[RNNoise license and copyright notices](android/app/src/main/cpp/vendor/rnnoise/COPYING) · [GetX license](https://pub.dev/packages/get/license) · [GetStorage license](https://pub.dev/packages/get_storage/license)

HearClear's repository inspired the app concept. This application contains independently written Flutter and Kotlin code and the separately licensed dependency above.

The vendored RNNoise source changes two unreachable activation-error branches from null-pointer writes to neutral values. The bundled model weights are unchanged.
