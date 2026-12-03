import 'dart:async';

import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../data/preferences_store.dart';
import '../../../native_bridge/audio_bridge.dart';
import '../models/listening_settings.dart';

class ListeningController extends GetxController {
  ListeningController(this.bridge, this.store) : preferences = store.read().obs;

  final AudioBridge bridge;
  final PreferencesStore store;
  final Rx<Preferences> preferences;
  final status = AudioStatus.from(null).obs;
  final selected = RxnInt();
  final busy = false.obs;
  final bypass = false.obs;
  final error = RxnString();
  final cpu = RxnDouble();
  StreamSubscription<AudioStatus>? _subscription;
  Timer? _saveTimer;
  bool _disposed = false;

  AudioSettings get audio => preferences.value.audio;

  @override
  void onInit() {
    super.onInit();
    _subscription = bridge.status.listen(
      _accept,
      onError: (Object failure) {
        if (!_disposed) error.value = 'bridge';
      },
    );
    unawaited(_command<Object>('snapshot', null, true));
    unawaited(_command('background', preferences.value.background));
  }

  void _accept(AudioStatus value) {
    if (_disposed) return;
    final previous = status.value;
    final duration = (value.elapsedMs ?? 0) - (previous.elapsedMs ?? 0);
    if (previous.elapsedMs != null &&
        duration >= 200 &&
        previous.cpuTimeMs != null &&
        value.cpuTimeMs != null) {
      cpu.value = ((value.cpuTimeMs! - previous.cpuTimeMs!) / duration * 100)
          .clamp(0, 3200)
          .toDouble();
    }
    status.value = value;
    if (value.route case final route?) selected.value = route.id;
    if (!value.outputs.any((device) => device.id == selected.value)) {
      selected.value = null;
    }
    if (value.state == SessionState.idle && selected.value == null) {
      _restoreOutput(value.outputs);
    }
  }

  void chooseOutput(int? id) {
    final output = status.value.outputs.firstWhereOrNull(
      (device) => device.id == id,
    );
    selected.value = output?.id;
    if (preferences.value.rememberOutput) {
      setPreferences({'preferredOutput': output?.preference});
    }
  }

  void rememberOutput(bool remember) {
    final output = status.value.outputs.firstWhereOrNull(
      (device) => device.id == selected.value,
    );
    setPreferences({
      'rememberOutput': remember,
      'preferredOutput': remember ? output?.preference : null,
    });
  }

  void _restoreOutput(List<AudioDevice> available) {
    final settings = preferences.value;
    if (!settings.rememberOutput || settings.preferredOutput == null) return;
    final matches = available.where(
      (device) => device.preference == settings.preferredOutput,
    );
    if (matches.length == 1) selected.value = matches.single.id;
  }

  Future<T?> _command<T>(
    String command, [
    Object? argument,
    bool update = false,
  ]) async {
    try {
      final value = await bridge.call<T>(command, argument);
      if (update && value != null) _accept(AudioStatus.from(value));
      return value;
    } on PlatformException catch (exception) {
      if (!_disposed) error.value = exception.code;
    } on MissingPluginException {
      if (!_disposed) error.value = 'bridge';
    }
    return null;
  }

  Future<void> start() async {
    if (busy.value || status.value.state != SessionState.idle) return;
    final output = selected.value;
    if (output == null) {
      error.value = 'noOutput';
      return;
    }
    error.value = null;
    busy.value = true;
    try {
      if (!status.value.micGranted &&
          await _command<bool>('permission') != true) {
        error.value ??= 'micDenied';
        return;
      }
      await _command<Object>('start', {
        'id': output,
        'audio': _audioPayload,
        'arabic': preferences.value.arabic,
      }, true);
    } finally {
      busy.value = false;
    }
  }

  Future<void> stop() async {
    error.value = null;
    await _command<Object>('stop', null, true);
  }

  Future<void> mute() async {
    await _command<Object>(
      'mute',
      status.value.state != SessionState.muted,
      true,
    );
  }

  Future<void> resume() async {
    if (!status.value.resumeReady || busy.value) return;
    error.value = null;
    busy.value = true;
    try {
      await _command<Object>('resume', null, true);
    } finally {
      busy.value = false;
    }
  }

  Future<void> batterySettings() async => _command('batterySettings');
  Future<void> requestCallPermission() async => _command('callPermission');

  Map<String, Object?> get _audioPayload => {
    ...audio.toMap(),
    'bypass': bypass.value,
  };

  void compare(bool value) {
    bypass.value = value;
    unawaited(_command('configure', _audioPayload));
  }

  void tune(Map<String, Object?> change) => setAudio(audio.change(change));

  void setAudio(AudioSettings value) {
    setPreferences({'audio': value.toMap()});
    unawaited(_command('configure', _audioPayload));
  }

  void setPreferences(Map<String, Object?> values) {
    _updatePreferences(preferences.value.change(values));
  }

  void _updatePreferences(Preferences value) {
    final backgroundChanged = value.background != preferences.value.background;
    preferences.value = value;
    if (backgroundChanged) unawaited(_command('background', value.background));
    _saveTimer?.cancel();
    _saveTimer = Timer(
      const Duration(milliseconds: 220),
      () => unawaited(_save()),
    );
  }

  Future<void> _save() async {
    try {
      await store.save(preferences.value);
    } catch (_) {
      if (!_disposed) error.value = 'storage';
    }
  }

  void saveProfile(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty || name.length > 40) return;
    String? output;
    for (final device in status.value.outputs) {
      if (device.id == selected.value) output = device.preference;
    }
    final profile = HearingProfile(name: name, audio: audio, output: output);
    final all = preferences.value.profiles.where(
      (existing) => existing.name != name,
    );
    setPreferences({
      'profiles': [profile.toMap(), ...all.take(19).map((p) => p.toMap())],
    });
  }

  void loadProfile(HearingProfile profile) {
    final matches = status.value.outputs.where(
      (device) => device.preference == profile.output,
    );
    if (status.value.state == SessionState.idle && matches.length == 1) {
      chooseOutput(matches.single.id);
    }
    setAudio(profile.audio);
  }

  void deleteProfile(HearingProfile profile) => setPreferences({
    'profiles': preferences.value.profiles
        .where((item) => item != profile)
        .map((p) => p.toMap())
        .toList(),
  });

  Future<void> reset() async {
    await stop();
    selected.value = null;
    bypass.value = false;
    _updatePreferences(Preferences.from(null));
  }

  Future<void> appSettings() async => _command('appSettings');
  Future<void> notificationPermission() async => _command('notifications');
  Future<bool> export() async => await _command<bool>('export') == true;

  @override
  void onClose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    if (_saveTimer?.isActive ?? false) {
      _saveTimer?.cancel();
      unawaited(_save());
    }
    super.onClose();
  }
}
