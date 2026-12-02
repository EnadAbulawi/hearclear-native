import 'package:flutter/material.dart';

enum ListeningMode { fast, balanced, clarity }

enum EnvironmentPreset {
  home,
  conversation,
  restaurant,
  street,
  television,
  meeting,
  custom,
}

enum AudioParameter {
  level(.15, 0, 1),
  gainLimit(1, .15, 1),
  noise(.30, 0, 1),
  speech(.35, 0, 1),
  bass(0, -9, 6),
  mid(0, -9, 6),
  treble(0, -9, 6),
  bandwidth(1, .5, 2),
  threshold(-22, -36, -8),
  ratio(2, 1, 4),
  attack(12, 4, 50),
  release(180, 60, 400),
  ai(.25, 0, 1);

  const AudioParameter(this.initial, this.min, this.max);
  final double initial;
  final double min;
  final double max;

  double read(Object? value) => value is num && value.isFinite
      ? value.clamp(min, max).toDouble()
      : initial;
}

Map<String, Object?> stringMap(Object? raw) => raw is Map
    ? {
        for (final entry in raw.entries)
          if (entry.key is String) entry.key as String: entry.value,
      }
    : {};

T enumValue<T extends Enum>(List<T> values, Object? key, T fallback) =>
    values.firstWhere((value) => value.name == key, orElse: () => fallback);

class AudioSettings {
  AudioSettings.from(Object? raw) : this._(stringMap(raw));

  AudioSettings._(Map<String, Object?> data)
    : mode = enumValue(
        ListeningMode.values,
        data['mode'],
        ListeningMode.balanced,
      ),
      preset = enumValue(
        EnvironmentPreset.values,
        data['preset'],
        EnvironmentPreset.home,
      ),
      values = Map.unmodifiable({
        for (final parameter in AudioParameter.values)
          parameter: parameter.read(data[parameter.name]),
      }),
      automaticGain = data['automaticGain'] == true,
      lowPass = data['lowPass'] != false;

  final ListeningMode mode;
  final EnvironmentPreset preset;
  final Map<AudioParameter, double> values;
  final bool automaticGain;
  final bool lowPass;

  double operator [](AudioParameter parameter) => values[parameter]!;
  AudioSettings change(Map<String, Object?> values) =>
      AudioSettings.from({...toMap(), ...values});

  AudioSettings withMode(ListeningMode mode) {
    final (noise, speech, ratio, ai) = switch (mode) {
      ListeningMode.fast => (0.0, 0.0, 1.0, 0.0),
      ListeningMode.balanced => (.30, .35, 2.0, .25),
      ListeningMode.clarity => (.60, .70, 2.7, .60),
    };
    return change({
      'mode': mode.name,
      'noise': noise,
      'speech': speech,
      'ratio': ratio,
      'ai': ai,
    });
  }

  AudioSettings withPreset(EnvironmentPreset preset) {
    final (noise, speech, bass, mid, treble) = switch (preset) {
      EnvironmentPreset.home => (.30, .35, 0.0, 0.0, 0.0),
      EnvironmentPreset.conversation => (.30, .65, -2.0, 1.0, 0.0),
      EnvironmentPreset.restaurant => (.70, .65, -4.0, 1.0, -1.0),
      EnvironmentPreset.street => (.55, .45, -5.0, 0.0, 0.0),
      EnvironmentPreset.television => (.10, .30, -1.0, 0.0, -1.0),
      EnvironmentPreset.meeting => (.45, .55, -2.0, 1.0, 0.0),
      EnvironmentPreset.custom => (
        this[AudioParameter.noise],
        this[AudioParameter.speech],
        this[AudioParameter.bass],
        this[AudioParameter.mid],
        this[AudioParameter.treble],
      ),
    };
    return change({
      'preset': preset.name,
      'noise': noise,
      'speech': speech,
      'bass': bass,
      'mid': mid,
      'treble': treble,
    });
  }

  Map<String, Object?> toMap() => {
    'mode': mode.name,
    'preset': preset.name,
    'automaticGain': automaticGain,
    'lowPass': lowPass,
    for (final entry in values.entries) entry.key.name: entry.value,
  };
}

class HearingProfile {
  HearingProfile({required this.name, required this.audio, this.output});
  factory HearingProfile.from(Map<String, Object?> raw) => HearingProfile(
    name: (raw['name'] is String ? raw['name'] as String : '').trim(),
    audio: AudioSettings.from(raw['audio']),
    output: raw['output'] is String ? raw['output'] as String : null,
  );

  final String name;
  final AudioSettings audio;
  final String? output;

  Map<String, Object?> toMap() => {
    'name': name,
    'audio': audio.toMap(),
    'output': output,
  };
}

class Preferences {
  factory Preferences.from(Object? raw) {
    var data = stringMap(raw);
    if (data['schema'] != null && data['schema'] != 1) data = {};
    return Preferences._(data);
  }

  Preferences._(Map<String, Object?> raw)
    : audio = AudioSettings.from(raw['audio']),
      arabic = raw['arabic'] != false,
      background = raw['background'] != false,
      rememberOutput = raw['rememberOutput'] != false,
      preferredOutput = raw['preferredOutput'] is String
          ? raw['preferredOutput'] as String
          : null,
      largeText = raw['largeText'] == true,
      theme = enumValue(ThemeMode.values, raw['theme'], ThemeMode.system),
      profiles = List.unmodifiable(
        raw['profiles'] is List
            ? (raw['profiles'] as List)
                  .take(20)
                  .map(stringMap)
                  .map(HearingProfile.from)
                  .where(
                    (profile) =>
                        profile.name.isNotEmpty && profile.name.length <= 40,
                  )
            : <HearingProfile>[],
      );

  final AudioSettings audio;
  final bool arabic, background, largeText;
  final bool rememberOutput;
  final String? preferredOutput;
  final ThemeMode theme;
  final List<HearingProfile> profiles;

  Preferences change(Map<String, Object?> values) =>
      Preferences.from({...toMap(), ...values});

  Map<String, Object?> toMap() => {
    'schema': 1,
    'audio': audio.toMap(),
    'arabic': arabic,
    'background': background,
    'rememberOutput': rememberOutput,
    'preferredOutput': preferredOutput,
    'largeText': largeText,
    'theme': theme.name,
    'profiles': profiles.map((profile) => profile.toMap()).toList(),
  };
}
