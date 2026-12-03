# Test report

## Version 1.2.0 · Cellular call handling

Android 12 and newer can observe cellular call state after the user grants Phone permission. The foreground service pauses its microphone and playback on ringing or off-hook. Audio mode and focus changes are additional signals. If Phone permission is denied or monitoring is unavailable, pausing at the first ring is unverified. Calls in WhatsApp and similar apps may not trigger the same signals.

Automatic recovery waits for an idle cellular call state, a normal audio mode, and a matching Starkey hearing-aid route. Ambiguous device labels, a disconnect, and manual stop leave playback paused or stopped. The existing gain and digital limit settings apply.

Local checks passed. The Android Gradle unit test task passed all 13 JUnit tests. Flutter analysis found no issues, and 10 Flutter unit and widget tests passed. The JUnit tests exercise the recovery policy and route identity without Android call hardware.

The OPPO CPH2217 was available over ADB during the source checks, and Android listed only its earpiece, speaker, and telephony output. The following changed-app scenarios were not run on the OPPO and Starkey:

| Hardware scenario | Result |
| --- | --- |
| Incoming call answered | Not run |
| Incoming call rejected | Not run |
| Missed incoming call | Not run |
| Outgoing cellular call | Not run |
| Call and recovery while the screen is locked | Not run |
| Starkey disconnected during the call | Not run |
| Stop pressed before call end | Not run |

## Version 1.1.1

- Flutter analysis passed. Nine Flutter tests and nine Kotlin tests passed.
- Android instrumentation on the OPPO CPH2217 passed the fresh-preferences checks for Arabic and remembered output, live language switching, and rejection of an invalid output route. The README screenshots were captured from the app's rendered view during this test.
- The 1.1.1 release-mode APK installed and cold-launched on the OPPO. Its manifest omits `INTERNET`.
- Each saved language and remember-output choice carries over when updating.
- Audible Starkey playback and sustained screen-locked streaming remain pending on the intended hearing aid.

## Version 1.1.0

Flutter regression coverage checks whether the Resume button stays unavailable until the approved output reconnects, and whether a new session starts only after a tap. Native tests cover address and type matching and reject reuse of an old port ID after an addressless output disconnects. Physical vibration, calls, and active listening with the phone locked require a compatible connected output.

- Flutter analysis passed. Eight Flutter tests and nine Kotlin tests passed.
- The release APK installed over 1.0.0 and cold-launched on the OPPO CPH2217. Its manifest includes `VIBRATE` and omits `INTERNET`.
- Both battery shortcuts opened their Android settings screens on the OPPO. System battery settings were left as found.
- Android exposed no external playback output during this check.

## Version 1.0.0

## Results

| Check | Result |
|---|---|
| Dart formatting and Flutter analysis | Passed, no analyzer issues |
| Dart model and Flutter widget tests | 7 passed |
| Kotlin DSP, routing policy and host benchmark | 7 passed |
| Android quiet PCM bench | Passed on OPPO CPH2217 at 16, 24, 44.1 and 48 kHz |
| RNNoise JNI and model bench | Passed on arm64. 238 aligned results from 240 frame submissions. |
| Debug and release-mode APK generation | Passed |
| APK inspection | Both variants include arm64-v8a, armeabi-v7a and x86_64 RNNoise binaries and no INTERNET permission. The release-mode signature verifies. |
| Flutter Android integration through Android instrumentation | Passed. The real native bridge enumerated routes, rejected an invalid output and stayed idle. |
| Release-mode offline smoke | Passed on the OPPO. Android reported no default network, the app cold-launched, and the home screen rendered. No fatal error appeared in the sampled Logcat. Wi-Fi and data settings were restored. |
| Flutter Android integration through the host runner | Blocked by the OS refusing the Dart VM service socket. Android instrumentation is used instead. |
| Paired Starkey, lock-screen live session, calls and audible fallback | Hardware validation pending |

The quiet PCM bench verified the actual built-in microphone, checked that Android had not silenced it, and submitted only digital zeros to playback. It did not check audible playback or the Starkey ASHA link. ColorOS rejected ADB runtime-permission changes, so microphone access was granted through the Android app permission screen.

The verified release-mode APK was left installed on the OPPO, with microphone access set to **Allow only while using the app**. The phone was not left recording or playing audio.

## Commands used

```powershell
flutter doctor -v
flutter pub get --offline
dart format .
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug
flutter build apk --release
flutter build apk --debug --target integration_test/android_smoke_test.dart --dart-define=INTEGRATION_TEST_SHOULD_REPORT_RESULTS_TO_NATIVE=true
```

The shell's inherited JDK path was invalid. The Gradle test command ran from `android` using the Android Studio JDK Flutter selected.

```powershell
& 'C:/Program Files/Android/Android Studio2/jbr/bin/java.exe' -classpath gradle/wrapper/gradle-wrapper.jar org.gradle.wrapper.GradleWrapperMain --offline --console=plain :app:testDebugUnitTest :app:assembleDebugAndroidTest
```

The ADB commands below use the Android SDK platform tools. Install the debug app and instrument APK before running instrumentation. For the Flutter integration suite, install the APK built with the integration target, then rebuild or restore the normal debug APK for delivery.

```powershell
adb devices -l
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb install -r build/app/outputs/apk/androidTest/debug/app-debug-androidTest.apk
adb shell am instrument -w -r com.example.sound_assist.test/com.example.sound_assist.audio.AudioBenchRunner
adb shell am instrument -w -r -e suite flutter com.example.sound_assist.test/com.example.sound_assist.audio.AudioBenchRunner
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell svc wifi disable
adb shell svc data disable
adb shell dumpsys connectivity
adb shell am start -W -n com.example.sound_assist/.MainActivity
adb shell svc data enable
adb shell svc wifi enable
```

The app builds with its current Flutter Gradle configuration. SDK metadata and Gradle deprecation warnings remain, and Flutter Doctor reports some unaccepted Android SDK licenses. No private signing keys are included.

An initial release build with `--no-pub` used a stale debug plugin registrant and failed to compile. The normal `flutter build apk --release` command regenerated release plugin registration and passed.
