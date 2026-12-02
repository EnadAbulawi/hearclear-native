import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'app/theme.dart';
import 'data/preferences_store.dart';
import 'features/listening/controllers/listening_controller.dart';
import 'features/listening/views/device_view.dart';
import 'features/listening/views/home_view.dart';
import 'features/listening/views/safety_action.dart';
import 'features/listening/views/settings_view.dart';
import 'features/listening/views/tuning_views.dart';
import 'l10n/strings.dart';
import 'native_bridge/audio_bridge.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init(PreferencesStore.name);
  registerDenoiserLicense();
  runApp(
    HearClearApp(
      controller: ListeningController(
        AudioBridge(),
        PreferencesStore(GetStorage(PreferencesStore.name)),
      ),
    ),
  );
}

class HearClearApp extends StatefulWidget {
  const HearClearApp({super.key, required this.controller});
  final ListeningController controller;

  @override
  State<HearClearApp> createState() => _HearClearAppState();
}

class _HearClearAppState extends State<HearClearApp> {
  @override
  void initState() {
    super.initState();
    Get.put(widget.controller, permanent: true);
  }

  @override
  void dispose() {
    Get.delete<ListeningController>(force: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final preferences = widget.controller.preferences.value;
    return MaterialApp(
      title: 'HearClear Native',
      debugShowCheckedModeBanner: false,
      locale: Locale(preferences.arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: HearingTheme.light,
      darkTheme: HearingTheme.dark,
      themeMode: preferences.theme,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        if (preferences.largeText && media.textScaler.scale(16) < 20) {
          return MediaQuery(
            data: media.copyWith(textScaler: const TextScaler.linear(1.25)),
            child: child!,
          );
        }
        return child!;
      },
      home: const ListeningShell(),
    );
  });
}

class ListeningShell extends StatefulWidget {
  const ListeningShell({super.key});

  @override
  State<ListeningShell> createState() => _ListeningShellState();
}

class _ListeningShellState extends State<ListeningShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final titles = [
      label(context, 'Listen', 'استماع'),
      label(context, 'Equalizer', 'الموازن'),
      label(context, 'Devices', 'الأجهزة'),
      label(context, 'Settings', 'الإعدادات'),
    ];
    return Scaffold(
      appBar: AppBar(
        title: _index == 0
            ? const Text('HearClear Native')
            : Text(titles[_index]),
        actions: [
          if (_index != 0) const SafetyAction(),
          if (_index == 0)
            IconButton(
              icon: const Icon(Icons.info_outline_rounded),
              tooltip: label(
                context,
                'Safety and privacy',
                'السلامة والخصوصية',
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AboutView()),
              ),
            ),
        ],
      ),
      body: switch (_index) {
        0 => HomeView(devices: () => setState(() => _index = 2)),
        1 => const EqualizerView(),
        2 => const DeviceView(),
        _ => const SettingsView(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.hearing_rounded),
            label: titles[0],
          ),
          NavigationDestination(
            icon: const Icon(Icons.equalizer_rounded),
            label: titles[1],
          ),
          NavigationDestination(
            icon: const Icon(Icons.headphones_rounded),
            label: titles[2],
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            label: titles[3],
          ),
        ],
      ),
    );
  }
}
