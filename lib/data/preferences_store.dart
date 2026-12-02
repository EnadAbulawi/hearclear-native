import 'package:get_storage/get_storage.dart';

import '../features/listening/models/listening_settings.dart';

class PreferencesStore {
  PreferencesStore(this.box);
  final GetStorage box;
  static const name = 'hearclear';
  static const key = 'preferences';

  Preferences read() => Preferences.from(box.read<Object?>(key));
  Future<void> save(Preferences preferences) =>
      box.write(key, preferences.toMap());
}
