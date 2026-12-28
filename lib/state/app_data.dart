import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/cities.dart';
import '../data/notifier.dart';
import '../data/repositories.dart';
import '../l10n.dart';
import '../models/models.dart';
import '../models/stats.dart' as stats;
import 'flight_timer.dart';
import 'settings.dart';

/// Holds the signed-in user's data and keeps it up to date.
///
/// Firestore sends new data through streams. Each time something arrives, the
/// lists below are replaced and notifyListeners() makes the screens rebuild.
class AppData extends ChangeNotifier {
  final AuthRepository auth;
  final DataRepository data;
  final RoomRepository roomRepo;
  final Settings settings;
  final FlightTimer timer;
  final Notifier notifier;
  final DateTime Function() now;

  bool loading = true;
  String? uid;
  Profile? profile;
  List<Task> tasks = [];
  List<Session> sessions = [];
  List<Room> rooms = [];
  Map<String, List<Member>> members = {};

  StreamSubscription? _authSub;
  final List<StreamSubscription> _userSubs = [];
  final Map<String, StreamSubscription> _memberSubs = {};
  final List<Session> _waiting = []; // sessions that ended before login loaded
  bool _sessionsReady = false;
  String _lastStatus = '';

  static const starterSubjects = [
    'Mathematics',
    'Programming',
    'Language',
    'Science',
  ];

  AppData({
    required this.auth,
    required this.data,
    required this.roomRepo,
    required this.settings,
    required this.timer,
    required this.notifier,
    DateTime Function()? clock,
  }) : now = clock ?? DateTime.now {
    timer.onSession = _saveFlight;
    timer.onStatus = shareStatus;
    settings.addListener(_settingsChanged);
    _authSub = auth.userId.listen(_userChanged);
  }

  // ---- Signing in and out ----

  void _userChanged(String? id) {
    if (id == uid && !loading) return;
    _stopListening();
    uid = id;
    loading = id != null;
    notifyListeners();
    if (id == null) {
      notifier.cancelAll();
      timer.reset();
      return;
    }
    _userSubs.addAll([
      data.profile(id).listen((p) {
        if (p == null) return;
        profile = p;
        loading = false;
        shareStatus();
        notifyListeners();
      }, onError: _streamError),
      data.tasks(id).listen((list) {
        tasks = list;
        _planDueAlerts();
        notifyListeners();
      }, onError: _streamError),
      data.sessions(id).listen((list) {
        sessions = list;
        _sessionsReady = true;
        planNudges();
        shareStatus();
        notifyListeners();
      }, onError: _streamError),
      roomRepo.roomsOf(id).listen(_roomsChanged, onError: _streamError),
    ]);
    for (final s in _waiting) {
      data.saveSession(id, s);
    }
    _waiting.clear();
  }

  // Logging out closes the streams with a "permission denied" error. That is
  // expected, so it is only written to the console.
  void _streamError(Object e) => debugPrint('Stream closed: $e');

  void _stopListening() {
    for (final s in [..._userSubs, ..._memberSubs.values]) {
      s.cancel();
    }
    _userSubs.clear();
    _memberSubs.clear();
    profile = null;
    tasks = [];
    sessions = [];
    rooms = [];
    members = {};
    _sessionsReady = false;
    _lastStatus = '';
  }

  // ---- Statistics for the screens ----

  int get minutesToday => stats.minutesOn(sessions, now());
  int get flightsToday => stats.landedOn(sessions, now());
  int get streak => stats.streak(sessions, settings.goal, now());
  int landedFor(Task t) => stats.landedFor(sessions, t.id);

  /// Tasks still to do: overdue and soonest first, no due date last.
  List<Task> get upcoming => tasks.where((t) => !t.done).toList()
    ..sort((a, b) {
      if (a.due == null && b.due == null) {
        return b.priority.index.compareTo(a.priority.index);
      }
      if (a.due == null) return 1;
      if (b.due == null) return -1;
      final byDay = stats.dayOf(a.due!).compareTo(stats.dayOf(b.due!));
      return byDay != 0 ? byDay : b.priority.index.compareTo(a.priority.index);
    });

  bool isLate(Task t) =>
      !t.done &&
      t.due != null &&
      stats.dayOf(t.due!).isBefore(stats.dayOf(now()));

  List<String> get subjects => {
    ...?profile?.subjects,
    ...tasks.map((t) => t.subject),
    ...starterSubjects,
  }.where((s) => s.isNotEmpty).toList();

  City get home => cityOf(profile?.home ?? 'KUL');

  /// Where the next flight for [t] goes (null: a flight without a ticket).
  /// Each open ticket gets its own city. It only depends on the log, so a
  /// ticket keeps showing the same city until a flight lands.
  City cityFor(Task? t) {
    if (t != null && t.done) {
      // A finished task shows the last place it flew to.
      final flown = sessions.where((s) => s.taskId == t.id && s.landed);
      if (flown.isNotEmpty) return cityOf(flown.first.to);
    }
    final fits = fittingCities(
      home,
      settings.focus,
      visited: stats.stamps(sessions),
      last: sessions.isEmpty ? null : sessions.first.to,
    );
    final i = t == null ? 0 : upcoming.indexWhere((x) => x.id == t.id);
    return fits[(i < 0 ? 0 : i) % fits.length];
  }

  // ---- Saving ----

  String newId() =>
      '${now().millisecondsSinceEpoch}-${Random().nextInt(1 << 30)}';

  void saveTask(Task t) => _write(data.saveTask(uid!, t));
  void deleteTask(Task t) => _write(data.deleteTask(uid!, t.id));
  void saveSession(Session s) => _write(data.saveSession(uid!, s));
  void deleteSession(Session s) => _write(data.deleteSession(uid!, s.id));

  void saveProfile(Profile p) {
    profile = p; // show the change at once
    notifyListeners();
    _write(data.saveProfile(p));
    shareStatus();
  }

  void addSubject(String name) {
    final p = profile;
    if (p == null || p.subjects.contains(name)) return;
    saveProfile(p.copyWith(subjects: [...p.subjects, name]));
  }

  /// Not awaited: offline, the phone keeps the change and sends it later.
  void _write(Future<void> f) =>
      unawaited(f.catchError((Object e) => debugPrint('Not saved: $e')));

  void _saveFlight(Session s) {
    if (uid == null) {
      _waiting.add(s);
    } else {
      saveSession(s);
    }
  }

  // ---- Focus Rooms ----

  Member _me() => Member(
    uid: uid!,
    name: profile!.name,
    avatar: profile!.avatar,
    streak: streak,
    weekMinutes: stats.weekMinutes(sessions, now()).fold(0, (a, b) => a + b),
    weekKey: stats.weekKey(now()),
    subject: _inAir ? timer.subject : null,
    city: _inAir ? timer.to : null,
    endsAt: _inAir ? timer.endsAt : null,
  );
  bool get _inAir => timer.phase == Phase.flying && timer.running;

  bool get canAddRoom => rooms.isEmpty || (profile?.plus ?? false);

  Future<Room> createRoom(String name) => roomRepo.create(name, _me());
  Future<void> joinRoom(String code) => roomRepo.join(code, _me());
  Future<void> removeFromRoom(Room r, String who) =>
      roomRepo.remove(r.code, who);
  Future<void> closeRoom(Room r) => roomRepo.close(r);

  void _roomsChanged(List<Room> list) {
    rooms = [...list]..sort((a, b) => a.name.compareTo(b.name));
    final codes = {for (final r in list) r.code};
    _memberSubs.removeWhere((code, sub) {
      if (codes.contains(code)) return false;
      sub.cancel();
      members.remove(code);
      return true;
    });
    for (final code in codes) {
      _memberSubs[code] ??= roomRepo
          .members(code)
          .listen(
            (m) {
              members[code] = m;
              notifyListeners();
            },
            onError: (Object e) {
              // The list can be asked for a moment too early after joining. Forget
              // it here, so that the next change to the rooms tries again.
              _streamError(e);
              _memberSubs.remove(code);
            },
          );
    }
    _lastStatus = '';
    shareStatus();
    notifyListeners();
  }

  /// Tells the user's rooms about a change. Nothing is sent if the other
  /// members would see no difference.
  void shareStatus() {
    if (uid == null || profile == null || !_sessionsReady || rooms.isEmpty) {
      return;
    }
    final me = _me(), status = me.toMap().toString();
    if (status == _lastStatus) return;
    _lastStatus = status;
    for (final r in rooms) {
      _write(roomRepo.updateMe(r.code, me));
    }
  }

  // ---- Reminders ----

  void _settingsChanged() {
    planNudges();
    shareStatus();
    notifyListeners();
  }

  /// Plans the daily reminder for the next 7 days, leaving out today when the
  /// goal is already reached. Opening the app plans the next 7 days again.
  void planNudges() {
    if (uid == null || !_sessionsReady) return;
    final lang = settings.lang;
    for (var i = 0; i < 7; i++) {
      final id = AlertIds.nudge + i;
      final day = stats.addDays(now(), i);
      final at = DateTime(
        day.year,
        day.month,
        day.day,
        settings.nudgeAt ~/ 60,
        settings.nudgeAt % 60,
      );
      final reached = i == 0 && minutesToday >= settings.goal;
      if (!settings.nudge || reached || !at.isAfter(now())) {
        notifier.cancel(id);
      } else {
        notifier.schedule(
          id,
          at,
          tr(lang, 'nNudge'),
          tr(lang, 'nNudgeBody', {'n': '${settings.goal}'}),
          vibrate: settings.vibrate,
        );
      }
    }
  }

  Set<String> _planned = {};

  /// A reminder at 6 pm on the day before a task is due.
  void _planDueAlerts() {
    final lang = settings.lang, plan = <String>{};
    for (final t in tasks) {
      if (t.done || t.due == null) continue;
      final before = stats.addDays(t.due!, -1);
      final at = DateTime(before.year, before.month, before.day, 18);
      if (!at.isAfter(now())) continue;
      plan.add(t.id);
      notifier.schedule(
        AlertIds.due(t.id),
        at,
        tr(lang, 'nDue', {'task': t.title}),
        t.subject,
        vibrate: settings.vibrate,
      );
    }
    for (final id in {
      ..._planned,
      ...tasks.map((t) => t.id),
    }.difference(plan)) {
      notifier.cancel(AlertIds.due(id));
    }
    _planned = plan;
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _stopListening();
    settings.removeListener(_settingsChanged);
    super.dispose();
  }
}
