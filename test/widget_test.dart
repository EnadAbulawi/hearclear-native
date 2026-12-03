import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:sound_assist/data/preferences_store.dart';
import 'package:sound_assist/features/listening/controllers/listening_controller.dart';
import 'package:sound_assist/features/listening/models/listening_settings.dart';
import 'package:sound_assist/main.dart';
import 'package:sound_assist/native_bridge/audio_bridge.dart';

class MemoryStore extends PreferencesStore {
  MemoryStore() : super(GetStorage('test-hearclear'));

  Preferences _values = Preferences.from({
    'arabic': false,
    'rememberOutput': false,
  });

  @override
  Preferences read() => _values;

  @override
  Future<void> save(Preferences preferences) async {
    _values = preferences;
  }
}

class TestBridge extends AudioBridge {
  final changes = StreamController<AudioStatus>.broadcast();
  final commands = <String>[];
  bool allow = true;
  bool hasOutput = true;

  Map<String, Object?> snapshot([String state = 'idle']) => {
    'state': state,
    'outputs': [
      if (hasOutput) {'id': 71, 'name': 'Bench headphones', 'type': 'wired'},
    ],
  };

  @override
  Stream<AudioStatus> get status => changes.stream;

  @override
  Future<T?> call<T>(String method, [Object? arguments]) async {
    commands.add(method);
    final result = switch (method) {
      'permission' => allow,
      'snapshot' || 'stop' => snapshot(),
      'start' => snapshot('listening'),
      'mute' => snapshot(arguments == true ? 'muted' : 'listening'),
      'resume' => snapshot('listening'),
      _ => null,
    };
    return result as T?;
  }
}

Future<(ListeningController, TestBridge)> mounted(WidgetTester tester) async {
  Get.testMode = true;
  final bridge = TestBridge();
  final controller = ListeningController(bridge, MemoryStore());
  await tester.pumpWidget(HearClearApp(controller: controller));
  await tester.pumpAndSettle();
  addTearDown(() async {
    Get.reset();
    await bridge.changes.close();
  });
  return (controller, bridge);
}

void main() {
  testWidgets('shows call pause and keeps stop available', (tester) async {
    final (_, bridge) = await mounted(tester);
    bridge.changes.add(
      AudioStatus.from({
        ...bridge.snapshot('callPaused'),
        'resumeOutputName': 'Starkey',
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Listening paused during the call'), findsOneWidget);
    expect(find.text('Resume listening'), findsNothing);
    await tester.tap(find.text('Stop listening'));
    await tester.pumpAndSettle();
    expect(find.text('Ready to listen'), findsOneWidget);
    expect(bridge.commands, contains('stop'));
  });

  testWidgets('reconnection enables manual resume without starting by itself', (
    tester,
  ) async {
    final (_, bridge) = await mounted(tester);
    bridge.hasOutput = false;
    bridge.changes.add(
      AudioStatus.from({
        ...bridge.snapshot('paused'),
        'error': 'outputDisconnected',
        'resumeOutputName': 'Bench headphones',
      }),
    );
    await tester.pumpAndSettle();
    final resume = find.ancestor(
      of: find.text('Resume listening'),
      matching: find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    expect(tester.widget<FilledButton>(resume).onPressed, isNull);
    bridge.hasOutput = true;
    bridge.changes.add(
      AudioStatus.from({
        ...bridge.snapshot('paused'),
        'resumeReady': true,
        'resumeOutputAvailable': true,
        'resumeOutputName': 'Bench headphones',
      }),
    );
    await tester.pumpAndSettle();
    expect(bridge.commands, isNot(contains('resume')));
    await tester.tap(find.text('Resume listening'));
    await tester.pumpAndSettle();
    expect(
      bridge.commands.where((command) => command == 'resume'),
      hasLength(1),
    );
    expect(find.text('Listening'), findsOneWidget);
  });

  testWidgets('select output, request mic, start, mute and stop', (
    tester,
  ) async {
    final (_, bridge) = await mounted(tester);
    await tester.tap(find.text('Choose output'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bench headphones'));
    await tester.tap(find.byIcon(Icons.hearing_rounded).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();
    expect(find.text('Listening'), findsOneWidget);
    await tester.tap(find.text('Mute now'));
    await tester.pumpAndSettle();
    expect(find.text('Output muted'), findsOneWidget);
    await tester.tap(find.text('Stop listening'));
    await tester.pumpAndSettle();
    expect(find.text('Ready to listen'), findsOneWidget);
    expect(
      bridge.commands,
      containsAllInOrder(['permission', 'start', 'mute', 'stop']),
    );
  });

  testWidgets('permission denial and output removal keep microphone stopped', (
    tester,
  ) async {
    final (controller, bridge) = await mounted(tester);
    controller.selected.value = 71;
    bridge.allow = false;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start listening'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Allow microphone access'), findsOneWidget);
    expect(bridge.commands, isNot(contains('start')));
    bridge.hasOutput = false;
    bridge.changes.add(AudioStatus.from(bridge.snapshot()));
    await tester.pumpAndSettle();
    expect(controller.selected.value, isNull);
    expect(find.text('Choose output'), findsOneWidget);
  });

  testWidgets('RTL and dark theme fit a narrow screen with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final (controller, _) = await mounted(tester);
    controller.setPreferences({
      'arabic': true,
      'theme': 'dark',
      'largeText': true,
    });
    await tester.pumpAndSettle();
    final context = tester.element(find.text('جاهز للاستماع'));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(MediaQuery.textScalerOf(context).scale(16), 20);
    expect(
      tester
          .getSize(find.byWidgetPredicate((widget) => widget is FilledButton))
          .height,
      greaterThanOrEqualTo(48),
    );
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 250));
  });
}
