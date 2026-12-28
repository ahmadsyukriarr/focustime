import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/notifier.dart';
import '../l10n.dart';
import '../models/models.dart';
import 'settings.dart';

/// idle -> flying -> landed -> layover -> idle
enum Phase { idle, flying, landed, layover }

/// The Pomodoro timer.
///
/// The key idea: it never counts seconds. It stores the clock time at which the
/// session ends, and the time left is simply "end minus now". So the timer
/// stays correct when the phone locks, the app is in the background, or Android
/// closes the app. The state is also saved, so reopening the app continues it.
class FlightTimer extends ChangeNotifier {
  final SharedPreferences _prefs;
  final Settings settings;
  final Notifier notifier;

  /// The clock. Tests replace it so that they can jump ahead in time.
  final DateTime Function() now;

  /// Called when a session should go into the log.
  void Function(Session session)? onSession;

  /// Called when a flight starts, stops or is put on hold (for Focus Rooms).
  void Function()? onStatus;

  Phase phase = Phase.idle;
  String? taskId;
  String taskTitle = '';
  String subject = '';
  String from = 'KUL';
  String to = 'SIN';
  int planned = 25; // minutes
  DateTime? startedAt;
  DateTime? endsAt; // null while on hold
  Duration held = Duration.zero; // time left, kept while on hold
  int cycle = 0; // flights since the last long layover

  Timer? _ticker;

  FlightTimer(
    this._prefs,
    this.settings,
    this.notifier, {
    DateTime Function()? clock,
  }) : now = clock ?? DateTime.now {
    _restore();
    if (running) _startTicker();
  }

  bool get active => phase != Phase.idle;
  bool get onHold =>
      (phase == Phase.flying || phase == Phase.layover) && endsAt == null;
  bool get running => endsAt != null;

  Duration get total => Duration(minutes: planned);
  Duration get left {
    if (endsAt == null) return held;
    final d = endsAt!.difference(now());
    return d.isNegative ? Duration.zero : d;
  }

  /// How much of the flight is behind you, from 0 to 1.
  double get progress => total.inMilliseconds == 0
      ? 0
      : (1 - left.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);

  bool get nextIsLong => cycle >= settings.longEvery;
  int get breakMinutes => nextIsLong ? settings.longBreak : settings.shortBreak;

  String _t(String key, [Map<String, String> args = const {}]) =>
      tr(settings.lang, key, args);

  // ---- What the buttons do ----

  void takeOff({
    String? taskId,
    required String title,
    required String subject,
    required String from,
    required String to,
  }) {
    this.taskId = taskId;
    taskTitle = title;
    this.subject = subject;
    this.from = from;
    this.to = to;
    planned = settings.focus;
    startedAt = now();
    _run(Phase.flying, startedAt!, planned);
  }

  void hold() {
    if (!running || phase == Phase.landed) return;
    held = left;
    endsAt = null;
    _cancelAlerts();
    _changed(status: true);
  }

  void resume() {
    if (!onHold) return;
    endsAt = now().add(held);
    _scheduleAlerts();
    _changed(status: true);
  }

  /// Stop early. The minutes flown so far still count.
  void divert() {
    if (phase != Phase.flying) return;
    final minutes = (total - left).inMinutes;
    // Under a minute is treated as a mistake and is not logged.
    if (minutes >= 1) _log(minutes, landed: false);
    _toIdle();
  }

  void startLayover() {
    if (phase != Phase.landed) return;
    _beginLayover(now());
  }

  void skipLayover() {
    if (phase != Phase.landed && phase != Phase.layover) return;
    if (nextIsLong) cycle = 0;
    _toIdle();
  }

  /// Forget everything, for example when the user logs out.
  void reset() {
    cycle = 0;
    _toIdle();
  }

  // ---- What happens as time passes ----

  /// Runs four times a second while the timer is on, and once when the app
  /// comes back to the front. It loops because, with automatic breaks, both the
  /// flight and the layover may have ended while the app was closed.
  void tick() {
    while (running && !now().isBefore(endsAt!)) {
      final ended = endsAt!;
      final fresh = now().difference(ended) < const Duration(seconds: 3);
      if (fresh && settings.vibrate) notifier.buzz();
      if (phase == Phase.flying) {
        cycle++;
        _log(planned, landed: true);
        if (settings.autoBreak) {
          _beginLayover(ended);
        } else {
          phase = Phase.landed;
          endsAt = null;
          held = Duration.zero;
          _changed(status: true);
        }
      } else {
        if (nextIsLong) cycle = 0;
        _toIdle();
      }
    }
    notifyListeners();
  }

  void _beginLayover(DateTime start) {
    planned = breakMinutes;
    _run(Phase.layover, start, planned);
  }

  void _run(Phase next, DateTime start, int minutes) {
    phase = next;
    endsAt = start.add(Duration(minutes: minutes));
    held = Duration.zero;
    _scheduleAlerts();
    _startTicker();
    _changed(status: true);
  }

  void _toIdle() {
    phase = Phase.idle;
    endsAt = null;
    held = Duration.zero;
    _cancelAlerts();
    _changed(status: true);
  }

  void _log(int minutes, {required bool landed}) {
    onSession?.call(
      Session(
        id: '${startedAt!.millisecondsSinceEpoch}-${Random().nextInt(1 << 20)}',
        taskId: taskId,
        taskTitle: taskTitle,
        subject: subject,
        start: startedAt!,
        minutes: minutes,
        landed: landed,
        from: from,
        to: to,
      ),
    );
  }

  // ---- Alerts ----

  void _scheduleAlerts() {
    final end = endsAt!, buzz = settings.vibrate;
    if (phase == Phase.flying) {
      final city = cityName(to);
      notifier.schedule(
        AlertIds.landing,
        end,
        _t('nLanded', {'city': city}),
        _t('nLandedBody'),
        vibrate: buzz,
      );
      notifier.showCountdown(
        AlertIds.countdown,
        end,
        _t('nFlying', {'city': city}),
        taskTitle,
      );
      // With automatic breaks nobody taps in between, so the alert for the end
      // of the layover has to be planned now as well.
      if (settings.autoBreak) {
        final long = cycle + 1 >= settings.longEvery;
        final rest = long ? settings.longBreak : settings.shortBreak;
        notifier.schedule(
          AlertIds.layoverEnd,
          end.add(Duration(minutes: rest)),
          _t('nBreakOver'),
          _t('nBreakOverBody'),
          vibrate: buzz,
        );
      }
    } else {
      notifier.schedule(
        AlertIds.layoverEnd,
        end,
        _t('nBreakOver'),
        _t('nBreakOverBody'),
        vibrate: buzz,
      );
      notifier.showCountdown(
        AlertIds.countdown,
        end,
        _t('layover'),
        _t('nLayoverBody'),
      );
    }
  }

  void _cancelAlerts() {
    notifier.cancel(AlertIds.landing);
    notifier.cancel(AlertIds.countdown);
    notifier.cancel(AlertIds.layoverEnd);
  }

  // ---- Saving and restoring ----

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (running) {
        tick();
      } else {
        _ticker?.cancel();
      }
    });
  }

  void _changed({bool status = false}) {
    if (running) _startTicker();
    _prefs.setString(
      'timer',
      jsonEncode({
        'phase': phase.index,
        'taskId': taskId,
        'title': taskTitle,
        'subject': subject,
        'from': from,
        'to': to,
        'planned': planned,
        'startedAt': startedAt?.millisecondsSinceEpoch,
        'endsAt': endsAt?.millisecondsSinceEpoch,
        'held': held.inMilliseconds,
        'cycle': cycle,
      }),
    );
    if (status) onStatus?.call();
    notifyListeners();
  }

  void _restore() {
    final text = _prefs.getString('timer');
    if (text == null) return;
    final m = jsonDecode(text) as Map<String, dynamic>;
    DateTime? time(String k) =>
        m[k] == null ? null : DateTime.fromMillisecondsSinceEpoch(m[k]);
    phase = Phase.values[m['phase']];
    taskId = m['taskId'];
    taskTitle = m['title'];
    subject = m['subject'];
    from = m['from'];
    to = m['to'];
    planned = m['planned'];
    startedAt = time('startedAt');
    endsAt = time('endsAt');
    held = Duration(milliseconds: m['held']);
    cycle = m['cycle'];
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
