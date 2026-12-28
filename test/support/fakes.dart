import 'dart:async';

import 'package:focustime/data/notifier.dart';
import 'package:focustime/data/repositories.dart';
import 'package:focustime/models/models.dart';

/// Simple in-memory stand-ins for Firebase and the phone's alerts.

/// A value that can be listened to, and that gives new listeners its latest.
class Live<T> {
  T value;
  final _c = StreamController<T>.broadcast();
  Live(this.value);
  void set(T v) => _c.add(value = v);
  Stream<T> get stream async* {
    yield value;
    yield* _c.stream;
  }
}

class FakeAuth implements AuthRepository {
  final user = Live<String?>(null);
  final calls = <String>[];
  AppException? fail;

  FakeAuth([String? signedIn]) {
    user.value = signedIn;
  }

  Future<void> _do(String call, String? uid) async {
    calls.add(call);
    if (fail != null) throw fail!;
    if (uid != null) user.set(uid);
  }

  @override
  Stream<String?> get userId => user.stream;
  @override
  Future<void> register(String name, String email, String password) =>
      _do('register $name $email', 'me');
  @override
  Future<void> logIn(String email, String password) =>
      _do('login $email', 'me');
  @override
  Future<void> logOut() async => user.set(null);
  @override
  Future<void> resetPassword(String email) => _do('reset $email', null);
}

class FakeData implements DataRepository {
  final Live<Profile?> person;
  final Live<List<Task>> taskList;
  final Live<List<Session>> log;
  FakeData({
    Profile? profile,
    List<Task> tasks = const [],
    List<Session> sessions = const [],
  }) : person = Live(
         profile ??
             const Profile(uid: 'me', name: 'Aina', email: 'aina@example.com'),
       ),
       taskList = Live(tasks),
       log = Live(sessions);

  @override
  Stream<Profile?> profile(String uid) => person.stream;
  @override
  Future<void> saveProfile(Profile p) async => person.set(p);
  @override
  Stream<List<Task>> tasks(String uid) => taskList.stream;
  @override
  Future<void> saveTask(String uid, Task t) async {
    final list = [...taskList.value];
    final i = list.indexWhere((x) => x.id == t.id);
    i < 0 ? list.add(t) : list[i] = t;
    taskList.set(list);
  }

  @override
  Future<void> deleteTask(String uid, String id) async =>
      taskList.set([...taskList.value.where((t) => t.id != id)]);
  @override
  Stream<List<Session>> sessions(String uid) => log.stream;
  @override
  Future<void> saveSession(String uid, Session s) async {
    final list = [...log.value.where((x) => x.id != s.id), s]
      ..sort((a, b) => b.start.compareTo(a.start));
    log.set(list);
  }

  @override
  Future<void> deleteSession(String uid, String id) async =>
      log.set([...log.value.where((s) => s.id != id)]);
}

class FakeRooms implements RoomRepository {
  final Live<List<Room>> rooms;
  final Map<String, Live<List<Member>>> people;
  final updates = <Member>[];
  FakeRooms({
    List<Room> rooms = const [],
    Map<String, List<Member>> members = const {},
  }) : rooms = Live(rooms),
       people = {for (final e in members.entries) e.key: Live(e.value)};

  Live<List<Member>> _m(String code) =>
      people.putIfAbsent(code, () => Live([]));

  @override
  Stream<List<Room>> roomsOf(String uid) => rooms.stream;
  @override
  Stream<List<Member>> members(String code) => _m(code).stream;
  @override
  Future<Room> create(String name, Member me) async {
    final r = Room(
      code: 'NEWR22',
      name: name,
      ownerId: me.uid,
      memberIds: [me.uid],
    );
    _m(r.code).set([me]);
    rooms.set([...rooms.value, r]);
    return r;
  }

  @override
  Future<void> join(String code, Member me) async =>
      throw const AppException('errNoRoom');
  @override
  Future<void> updateMe(String code, Member me) async {
    updates.add(me);
    _m(code).set([..._m(code).value.where((m) => m.uid != me.uid), me]);
  }

  @override
  Future<void> remove(String code, String uid) async {
    rooms.set([
      for (final r in rooms.value)
        Room(
          code: r.code,
          name: r.name,
          ownerId: r.ownerId,
          memberIds: [...r.memberIds.where((m) => m != uid)],
        ),
    ]);
  }

  @override
  Future<void> close(Room room) async =>
      rooms.set([...rooms.value.where((r) => r.code != room.code)]);
}

class FakeNotifier implements Notifier {
  final planned = <int, DateTime>{};
  final titles = <int, String>{};
  int buzzes = 0;
  @override
  Future<bool> askPermission() async => true;
  @override
  Future<void> schedule(
    int id,
    DateTime at,
    String title,
    String body, {
    required bool vibrate,
  }) async {
    planned[id] = at;
    titles[id] = title;
  }

  @override
  Future<void> showCountdown(
    int id,
    DateTime endsAt,
    String title,
    String body,
  ) async => planned[id] = endsAt;
  @override
  Future<void> cancel(int id) async => planned.remove(id);
  @override
  Future<void> cancelAll() async => planned.clear();
  @override
  Future<void> buzz() async => buzzes++;
}
