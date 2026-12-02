import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_storage/get_storage.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sound_assist/data/preferences_store.dart';
import 'package:sound_assist/features/listening/controllers/listening_controller.dart';
import 'package:sound_assist/features/listening/models/listening_settings.dart';
import 'package:sound_assist/main.dart';
import 'package:sound_assist/native_bridge/audio_bridge.dart';

class FreshPreferencesStore extends PreferencesStore {
  FreshPreferencesStore() : super(GetStorage('hearclear-integration'));

  Preferences _preferences = Preferences.from(null);

  @override
  Preferences read() => _preferences;

  @override
  Future<void> save(Preferences preferences) async {
    _preferences = preferences;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Arabic defaults, language switching and real Android routing', (
    tester,
  ) async {
    final boundary = GlobalKey();
    final bridge = AudioBridge();
    final controller = ListeningController(bridge, FreshPreferencesStore());
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: HearClearApp(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.preferences.value.arabic, isTrue);
    expect(controller.preferences.value.rememberOutput, isTrue);
    expect(find.text('جاهز للاستماع'), findsOneWidget);
    await capture(boundary, 'home-ar');

    final status = AudioStatus.from(await bridge.call<Object>('snapshot'));
    expect(status.state, SessionState.idle);
    expect(status.engine, 'AudioRecord / AudioTrack');
    expect(status.route, isNull);
    expect(status.mic, isNull);
    await expectLater(
      bridge.call<Object>('start', {'id': -1}),
      throwsA(
        isA<PlatformException>().having((e) => e.code, 'code', 'noOutput'),
      ),
    );
    expect(
      status.outputs.map((device) => device.type),
      everyElement(isIn(['hearingAid', 'ble', 'a2dp', 'wired', 'usb'])),
    );
    await tester.tap(find.text('اختر المخرج'));
    await tester.pumpAndSettle();
    expect(find.text('المخارج المتاحة'), findsOneWidget);
    expect(find.text('المسارات النشطة'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    final remember = find.widgetWithText(SwitchListTile, 'تذكّر المخرج المفضل');
    await tester.ensureVisible(remember);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(remember).value, isTrue);
    await capture(boundary, 'settings-ar');

    controller.setPreferences({'arabic': false, 'theme': 'dark'});
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.equalizer_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Equalizer'), findsWidgets);
    await capture(boundary, 'equalizer-en');

    final stopped = AudioStatus.from(await bridge.call<Object>('stop'));
    expect(stopped.state, SessionState.idle);
    expect(tester.takeException(), isNull);
  });
}

Future<void> capture(GlobalKey key, String name) async {
  const directory = String.fromEnvironment('HEARCLEAR_SCREENSHOT_DIR');
  if (directory.isEmpty) return;
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 2);
  try {
    final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    await File('$directory/$name.png').writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  } finally {
    image.dispose();
  }
}
