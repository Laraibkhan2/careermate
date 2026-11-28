import 'package:shared_preferences/shared_preferences.dart';

/// Small settings kept on the phone (not in Firestore).
class AppPrefs {
  AppPrefs._();

  static final _prefs = SharedPreferencesAsync();

  static const _onboardingSeen = 'onboardingSeen';
  static const _pushEnabled = 'pushEnabled';

  static Future<bool> onboardingSeen() async =>
      await _safeGet(_onboardingSeen) ?? false;

  static Future<void> setOnboardingSeen() => _safeSet(_onboardingSeen, true);

  static Future<bool> pushEnabled() async => await _safeGet(_pushEnabled) ?? true;

  static Future<void> setPushEnabled(bool value) => _safeSet(_pushEnabled, value);

  /// Ticked items of an interview checklist, per application.
  static Future<List<String>> checklist(String applicationId) async {
    try {
      return await _prefs.getStringList('checklist_$applicationId') ?? const [];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> setChecklist(String applicationId, List<String> done) async {
    try {
      await _prefs.setStringList('checklist_$applicationId', done);
    } catch (_) {}
  }

  static Future<bool?> _safeGet(String key) async {
    try {
      return await _prefs.getBool(key);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _safeSet(String key, bool value) async {
    try {
      await _prefs.setBool(key, value);
    } catch (_) {
      // A setting that is not saved must never crash the app.
    }
  }
}
