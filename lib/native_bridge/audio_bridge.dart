import 'package:flutter/services.dart';

import '../features/listening/models/listening_settings.dart';

enum SessionState {
  idle,
  starting,
  listening,
  muted,
  paused,
  callPaused,
  callWaiting,
}

class AudioDevice {
  AudioDevice.from(Map<String, Object?> raw)
    : id = raw['id'] is int ? raw['id'] as int : -1,
      name = raw['name']?.toString() ?? '',
      type = raw['type']?.toString() ?? 'other',
      rates = (raw['rates'] as List? ?? []).whereType<int>().toList();

  final int id;
  final String name, type;
  final List<int> rates;
  String get preference => '$type:$name';
}

class AudioStatus {
  AudioStatus.from(Object? value) : this._(stringMap(value));
  AudioStatus._(Map<String, Object?> raw)
    : state = enumValue(SessionState.values, raw['state'], SessionState.idle),
      error = raw['error'] is String ? raw['error'] as String : null,
      micGranted = raw['micGranted'] == true,
      cellularSupported = raw['cellularSupported'] == true,
      cellularPermission = raw['cellularPermission'] == true,
      cellularMonitoring = raw['cellularMonitoring'] == true,
      batteryExempt = raw['batteryExempt'] == true,
      resumeReady = raw['resumeReady'] == true,
      resumeOutputAvailable = raw['resumeOutputAvailable'] == true,
      resumeOutputName = raw['resumeOutputName'] as String?,
      outputs = (raw['outputs'] as List? ?? [])
          .map(stringMap)
          .map(AudioDevice.from)
          .toList(),
      route = raw['route'] is Map
          ? AudioDevice.from(stringMap(raw['route']))
          : null,
      mic = raw['mic'] is Map ? AudioDevice.from(stringMap(raw['mic'])) : null,
      engine = raw['engine']?.toString(),
      cpuTimeMs = raw['cpuTimeMs'] as int?,
      elapsedMs = raw['elapsedMs'] as int?,
      heapBytes = raw['heapBytes'] as int?,
      stats = stringMap(raw['stats']);

  final SessionState state;
  final bool micGranted;
  final bool cellularSupported, cellularPermission, cellularMonitoring;
  final bool batteryExempt, resumeReady, resumeOutputAvailable;
  final String? resumeOutputName;
  final List<AudioDevice> outputs;
  final AudioDevice? route, mic;
  final String? error, engine;
  final int? cpuTimeMs, elapsedMs, heapBytes;
  final Map<String, Object?> stats;

  double peak(String key) {
    final value = stats[key];
    return value is num && value.isFinite ? value.clamp(0, 1).toDouble() : 0;
  }
}

class AudioBridge {
  static const _methods = MethodChannel('hearclear/control');
  static const _events = EventChannel('hearclear/status');

  Future<T?> call<T>(String method, [Object? arguments]) =>
      _methods.invokeMethod<T>(method, arguments);

  Stream<AudioStatus> get status =>
      _events.receiveBroadcastStream().map(AudioStatus.from);
}
