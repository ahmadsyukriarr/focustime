import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/models.dart';
import 'repositories.dart';

class FirebaseAuthRepository implements AuthRepository {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  @override
  Stream<String?> get userId => _auth.authStateChanges().map((u) => u?.uid);

  /// Turns Firebase's error codes into messages a person can act on.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AppException(switch (e.code) {
        'email-already-in-use' => 'errEmailUsed',
        'invalid-email' => 'errEmail',
        'weak-password' => 'errPassword',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' ||
        'user-disabled' => 'errLogin',
        'too-many-requests' => 'errTooMany',
        'network-request-failed' => 'errNetwork',
        _ => 'errUnknown',
      });
    }
  }

  @override
  Future<void> register(String name, String email, String password) =>
      _guard(() async {
        final result = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        final uid = result.user!.uid;
        await result.user!.updateDisplayName(name);
        await _db
            .doc('users/$uid')
            .set(Profile(uid: uid, name: name, email: email).toMap());
      });

  @override
  Future<void> logIn(String email, String password) => _guard(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  @override
  Future<void> logOut() => _auth.signOut();

  @override
  Future<void> resetPassword(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));
}

/// Each user's own data lives under users/{uid}. Firestore keeps a copy on the
/// phone, so reading and writing also works offline. That is why the writes
/// below are not awaited by the screens: offline, they finish on the phone at
/// once and reach the server later.
class FirebaseDataRepository implements DataRepository {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Stream<Profile?> profile(String uid) => _user(uid).snapshots().map((d) {
    if (d.exists) return Profile.fromMap(uid, d.data()!);
    // No profile yet (sign-up was interrupted): start from the account.
    if (d.metadata.isFromCache) return null;
    final u = _auth.currentUser;
    return Profile(uid: uid, name: u?.displayName ?? '', email: u?.email ?? '');
  });

  @override
  Future<void> saveProfile(Profile p) =>
      _user(p.uid).set(p.toMap(), SetOptions(merge: true));

  @override
  Stream<List<Task>> tasks(String uid) =>
      _user(uid)
          .collection('tasks')
          .orderBy('createdAt')
          .snapshots()
          .map((q) => [for (final d in q.docs) Task.fromMap(d.id, d.data())]);

  @override
  Future<void> saveTask(String uid, Task t) =>
      _user(uid).collection('tasks').doc(t.id).set(t.toMap());

  @override
  Future<void> deleteTask(String uid, String id) =>
      _user(uid).collection('tasks').doc(id).delete();

  @override
  Stream<List<Session>> sessions(String uid) => _user(uid)
      .collection('sessions')
      .orderBy('start', descending: true)
      .snapshots()
      .map((q) => [for (final d in q.docs) Session.fromMap(d.id, d.data())]);

  @override
  Future<void> saveSession(String uid, Session s) =>
      _user(uid).collection('sessions').doc(s.id).set(s.toMap());

  @override
  Future<void> deleteSession(String uid, String id) =>
      _user(uid).collection('sessions').doc(id).delete();
}

/// Focus Rooms: rooms/{code}, with one document per member below it.
class FirebaseRoomRepository implements RoomRepository {
  final _db = FirebaseFirestore.instance;

  // No 0/O or 1/I, because they are easy to mix up when typing a code.
  static const _letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  DocumentReference<Map<String, dynamic>> _room(String code) =>
      _db.collection('rooms').doc(code);
  DocumentReference<Map<String, dynamic>> _member(String code, String uid) =>
      _room(code).collection('members').doc(uid);

  @override
  Stream<List<Room>> roomsOf(String uid) => _db
      .collection('rooms')
      .where('memberIds', arrayContains: uid)
      .snapshots()
      .map((q) => [for (final d in q.docs) Room.fromMap(d.id, d.data())]);

  @override
  Stream<List<Member>> members(String code) =>
      _room(code)
          .collection('members')
          .snapshots()
          .map((q) => [for (final d in q.docs) Member.fromMap(d.id, d.data())]);

  Future<T> _online<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AppException('errNetwork');
    } on FirebaseException catch (e) {
      throw AppException(e.code == 'unavailable' ? 'errNetwork' : 'errUnknown');
    }
  }

  @override
  Future<Room> create(String name, Member me) => _online(() async {
    final random = Random.secure();
    while (true) {
      final code = List.generate(
        6,
        (_) => _letters[random.nextInt(_letters.length)],
      ).join();
      final room = Room(
        code: code,
        name: name,
        ownerId: me.uid,
        memberIds: [me.uid],
      );
      final made = await _db.runTransaction((tx) async {
        if ((await tx.get(_room(code))).exists) return false;
        tx.set(_room(code), room.toMap());
        return true;
      });
      if (!made) continue; // the code was taken: try another one
      await _member(code, me.uid).set(me.toMap());
      return room;
    }
  });

  @override
  Future<void> join(String code, Member me) => _online(() async {
    // A transaction, so two people cannot both take the last place. It hands
    // back what went wrong, because an error thrown inside a transaction does
    // not come out the same way on every platform.
    final problem = await _db.runTransaction<String?>((tx) async {
      final doc = await tx.get(_room(code));
      if (!doc.exists) return 'errNoRoom';
      final room = Room.fromMap(code, doc.data()!);
      if (room.memberIds.contains(me.uid)) return null;
      if (room.memberIds.length >= Room.maxMembers) return 'errRoomFull';
      tx.update(_room(code), {
        'memberIds': [...room.memberIds, me.uid],
      });
      return null;
    });
    if (problem != null) throw AppException(problem);
    await _member(code, me.uid).set(me.toMap());
  });

  @override
  Future<void> updateMe(String code, Member me) =>
      _member(code, me.uid).set(me.toMap());

  @override
  Future<void> remove(String code, String uid) => _online(() async {
    await _member(code, uid).delete();
    await _room(code).update({
      'memberIds': FieldValue.arrayRemove([uid]),
    });
  });

  @override
  Future<void> close(Room room) => _online(() async {
    final members = await _room(room.code).collection('members').get();
    final batch = _db.batch();
    for (final m in members.docs) {
      batch.delete(m.reference);
    }
    batch.delete(_room(room.code));
    await batch.commit();
  });
}
