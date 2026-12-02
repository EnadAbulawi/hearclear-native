import 'package:flutter_test/flutter_test.dart';
import 'package:sound_assist/features/listening/models/listening_settings.dart';
import 'package:sound_assist/native_bridge/audio_bridge.dart';

void main() {
  test('new settings default to Arabic and remembering the output', () {
    final initial = Preferences.from(null);
    expect(initial.arabic, isTrue);
    expect(initial.rememberOutput, isTrue);
    expect(initial.preferredOutput, isNull);
    final existing = Preferences.from({
      'schema': 1,
      'arabic': false,
      'rememberOutput': false,
    });
    expect(existing.arabic, isFalse);
    expect(existing.rememberOutput, isFalse);
  });

  test('parameter parsing clamps unsafe and malformed data', () {
    final audio = AudioSettings.from({
      'level': 999,
      'mid': -999,
      'ratio': 0,
      'threshold': double.infinity,
      'attack': double.nan,
      'noise': '1',
      'mode': 'unknown',
    });
    expect(audio[AudioParameter.level], 1);
    expect(audio[AudioParameter.mid], -9);
    expect(audio[AudioParameter.ratio], 1);
    expect(audio[AudioParameter.threshold], -22);
    expect(audio[AudioParameter.attack], 12);
    expect(audio[AudioParameter.noise], .30);
    expect(audio.mode, ListeningMode.balanced);
  });

  test('all presets and modes preserve volume and serialize', () {
    final initial = AudioSettings.from({'level': .2, 'threshold': -24});
    for (final mode in ListeningMode.values) {
      for (final preset in EnvironmentPreset.values) {
        final changed = initial.withMode(mode).withPreset(preset);
        final restored = AudioSettings.from(changed.toMap());
        expect(restored.mode, mode);
        expect(restored.preset, preset);
        expect(restored[AudioParameter.level], .2);
        expect(restored[AudioParameter.threshold], -24);
      }
    }
  });

  test('settings migrate unversioned records and reject unknown versions', () {
    final old = Preferences.from({
      'arabic': true,
      'audio': {'level': .4},
    });
    expect(old.toMap()['schema'], 1);
    expect(Preferences.from(old.toMap()).audio[AudioParameter.level], .4);
    expect(
      Preferences.from({
        'schema': 20,
        'audio': {'level': 1},
      }).audio[AudioParameter.level],
      .15,
    );
  });

  test('invalid profiles are dropped and native levels are bounded', () {
    final preferences = Preferences.from({
      'profiles': [
        null,
        {'name': ' '},
        {
          'name': ' Desk ',
          'audio': {'level': -.2},
        },
      ],
    });
    expect(preferences.profiles.single.name, 'Desk');
    expect(preferences.profiles.single.audio[AudioParameter.level], 0);
    final status = AudioStatus.from({
      'state': 'notAState',
      'stats': {'inputPeak': 5, 'outputPeak': double.nan},
    });
    expect(status.state, SessionState.idle);
    expect(status.peak('inputPeak'), 1);
    expect(status.peak('outputPeak'), 0);
  });
}
