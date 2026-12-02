# HearClear Native

![HearClear Native — offline listening for Android, illustrated with a phone, a hearing aid, and a sound wave](docs/social/hearclear-native-cover.png)

[العربية](#arabic) · [English](#english) · [Screenshots / صور التطبيق](#screenshots)

<a id="arabic"></a>

## العربية

**HearClear Native** تطبيق أندرويد يساعد ضعاف السمع على الاستماع إلى الكلام القريب. يوضع الهاتف قرب المتحدث أو التلفاز، فيلتقط صوت البيئة من ميكروفون الهاتف ويعالجه محليًا ثم يبثّه إلى سماعة طبية أو سماعة رأس يختارها المستخدم. يعمل دون إنترنت أو حساب، ولا يحفظ تسجيلات الميكروفون.

### كيف يعمل؟

يتحقق التطبيق من مخرج الصوت الفعلي قبل السماح بالبث. يلتقط **AudioRecord** الصوت، ويعالجه محرك **Kotlin** عبر مرشحات، وموازن، وضغط ديناميكي، ومحدد رقمي للذروة. يتوفر تخفيف الضوضاء محليًا عبر **RNNoise** عند 48 كيلوهرتز. يعيد **AudioTrack** تشغيل الإشارة على المخرج المحدد. تتبادل واجهة **Flutter** أوامر التحكم وحالة الجلسة مع المحرك.

### الميزات

- العربية من اليمين لليسار افتراضيًا، مع الإنجليزية، والوضعين الفاتح والداكن، وخيار تكبير النص.
- أوضاع **سريع** و**متوازن** و**وضوح محسّن**، وموازن وتخفيف للضوضاء وملفات استماع محلية.
- تذكّر المخرج المفضل افتراضيًا. يبدأ الاستماع بعد ضغط المستخدم على زر البدء.
- كتم فوري، وإيقاف التقاط الصوت عند الانقطاع، واهتزاز قصير عند فصل المخرج المختار، واستئناف بضغطة بعد التحقق من المخرج.
- خدمة ميكروفون أمامية للاستماع مع قفل الشاشة، وإجراءات من الإشعار، واختصارات لإعدادات البطارية.
- تشخيص للمسارات ومعدل العينات وأداء المحرك، وتصدير محلي بصيغة JSON.

### التشغيل

1. ثبّت نسخة اختبار APK على **أندرويد 10 أو أحدث**.
2. اربط السماعة من أندرويد، ثم اخترها من تبويب **الأجهزة**.
3. خفّض مستوى الصوت أولًا، واضغط **ابدأ الاستماع** واسمح بالميكروفون.
4. أبقِ الهاتف قريبًا من مصدر الكلام. إذا انقطع الاتصال، أعد ربط المخرج واضغط **استأنف الاستماع** عند ظهور الزر.

إذا أوقف الهاتف الاستماع عند قفل الشاشة، راجع **الإعدادات ← الاستماع مع قفل الشاشة** و**تحسين البطارية في أندرويد**. على OPPO يوجد اختصار إضافي إلى معلومات التطبيق، ومنه يمكن مراجعة **استخدام البطارية** والنشاط في الخلفية.

فُحص على هاتف OPPO CPH2217 بنظام Android 13. بث الصوت المسموع إلى Starkey، والتأخير الصوتي، والاستمرار أثناء قفل الشاشة تحتاج تحققًا على السماعة الفعلية. محدد الذروة يعمل على الإشارة الرقمية. قبل الاستخدام اليومي، يلزم التحقق من الخرج الصوتي مع مختص سمع.

<a id="english"></a>

## English

**HearClear Native** is an Android listening aid for nearby speech. Place the phone near a conversation partner or television. The app captures sound through the phone microphone, processes it locally, and streams it to a selected hearing aid or headphones. It works offline, requires no account, and does not save microphone recordings.

### How it works

The app verifies Android's actual output route before enabling playback. **AudioRecord** captures audio. A **Kotlin** engine applies filtering, EQ, compression, and a final digital peak limit. **RNNoise** offers optional on-device noise suppression at 48 kHz. **AudioTrack** plays the result on the approved output. **Flutter** sends controls to the native engine and receives session status and metering.

### Features

- Arabic RTL by default, with English, light and dark themes, and larger text.
- Fast, Balanced and Enhanced Clarity modes, adjustable EQ and noise suppression, and local listening profiles.
- Remember the preferred output by default. Starting a session requires a tap.
- Immediate mute, capture pause after interruptions, a short vibration on output disconnect, and one-tap resume when the approved route is available.
- A foreground microphone service for screen-locked listening, notification actions, and shortcuts to Android and OPPO battery settings.
- Route, sample-rate and engine diagnostics with local JSON export.

### Getting started

1. Install a test APK on **Android 10 or newer**.
2. Pair the device in Android and select it in **Devices**.
3. Start at a low volume. Tap **Start listening** and grant microphone access.
4. Place the phone near the speaker. After a disconnect, reconnect the output and tap **Resume listening** when available.

If listening stops with the screen locked, check **Settings → Listen with screen locked** and **Android battery optimization**. OPPO users can also open app details from the app and review battery usage and background activity.

The app was bench-tested on an OPPO CPH2217 running Android 13. Audible Starkey streaming, acoustic latency and sustained screen-locked streaming need paired-device validation. Have the acoustic output measured with the intended hearing aid and reviewed by a qualified hearing-care professional before daily use.

<a id="screenshots"></a>

## صور التطبيق · Screenshots

| الاستماع بالعربية · Arabic listening | الإعدادات بالعربية · Arabic settings | English equalizer · الموازن بالإنجليزية |
| --- | --- | --- |
| <img src="docs/screenshots/home-ar.png" width="245" alt="Arabic light-theme listening screen"> | <img src="docs/screenshots/settings-ar.png" width="245" alt="Arabic settings with Remember preferred output enabled"> | <img src="docs/screenshots/equalizer-en.png" width="245" alt="English equalizer in the dark theme"> |

## التقنيات · Tech stack

| المجال · Area | اللغات والأدوات · Languages and libraries |
| --- | --- |
| الواجهة وإدارة الحالة · UI and state | Dart, Flutter, Material 3, GetX |
| اللغات والإعدادات المحلية · Localization and preferences | Flutter Localizations, GetStorage |
| التسجيل والتشغيل ومسار الصوت · Capture, playback and routing | Kotlin, Android SDK, AudioRecord, AudioTrack |
| تخفيف الضوضاء المحلي · On-device denoising | C, JNI, Xiph RNNoise v0.1.1 |
| البناء والاختبار · Build and test | Gradle, Android NDK, CMake, Flutter Test, Android Instrumentation, JUnit |

<details>
<summary>البناء من المصدر · Build from source</summary>

Requires Flutter 3.47.2 with Dart 3.13.2, Android SDK 36, NDK 28.2.13676358 and CMake 3.22.1. A development setup also needs a JDK compatible with the included Gradle wrapper.

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

The local release-mode APK uses the debug signing key for handset testing.

</details>

[البنية · Architecture](ARCHITECTURE.md) · [الاختبارات · Tests](TEST_REPORT.md) · [توافق الأجهزة · Hardware](HARDWARE_COMPATIBILITY.md) · [القيود · Limitations](KNOWN_LIMITATIONS.md) · [إشعارات التراخيص · Dependency notices](THIRD_PARTY_NOTICES.md)

Concept inspired by [HearClear by TR4IS](https://github.com/tr4is/HearClear). The Android and Flutter implementation was written independently.
