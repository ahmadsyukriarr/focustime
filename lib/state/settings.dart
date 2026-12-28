import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's settings. They are kept on the phone with shared_preferences.
class Settings extends ChangeNotifier {
  final SharedPreferences _prefs;
  Settings(this._prefs);

  int _int(String key, int fallback) => _prefs.getInt(key) ?? fallback;

  void _set(String key, Object value) {
    if (value is int) _prefs.setInt(key, value);
    if (value is bool) _prefs.setBool(key, value);
    if (value is String) _prefs.setString(key, value);
    notifyListeners();
  }

  // All times are in minutes.
  int get focus => _int('focus', 25);
  set focus(int v) => _set('focus', v);
  int get shortBreak => _int('shortBreak', 5);
  set shortBreak(int v) => _set('shortBreak', v);
  int get longBreak => _int('longBreak', 15);
  set longBreak(int v) => _set('longBreak', v);

  /// The long layover comes after this many flights.
  int get longEvery => _int('longEvery', 4);
  set longEvery(int v) => _set('longEvery', v);
  int get goal => _int('goal', 100);
  set goal(int v) => _set('goal', v);

  bool get autoBreak => _prefs.getBool('autoBreak') ?? false;
  set autoBreak(bool v) => _set('autoBreak', v);
  bool get vibrate => _prefs.getBool('vibrate') ?? true;
  set vibrate(bool v) => _set('vibrate', v);
  bool get nudge => _prefs.getBool('nudge') ?? true;
  set nudge(bool v) => _set('nudge', v);

  /// Time of the daily reminder, in minutes after midnight (8:00 pm).
  int get nudgeAt => _int('nudgeAt', 20 * 60);
  set nudgeAt(int v) => _set('nudgeAt', v);

  String get lang => _prefs.getString('lang') ?? 'en';
  set lang(String v) => _set('lang', v);

  ThemeMode get theme => ThemeMode.values[_int('theme', 0).clamp(0, 2)];
  set theme(ThemeMode v) => _set('theme', v.index);

  /// Position in the accent colour list. Only 0 is free; the rest are Plus.
  int get accent => _int('accent', 0);
  set accent(int v) => _set('accent', v);
}
