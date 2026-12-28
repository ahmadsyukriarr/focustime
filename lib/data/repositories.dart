import '../models/models.dart';

/// What the app needs from sign-in and storage, without saying how it is done.
/// The real versions are in firebase_repositories.dart. The tests use simple
/// in-memory versions instead, so they run without the internet.
class AppException implements Exception {
  /// A key in l10n.dart, so that the message is shown in the user's language.
  final String key;
  const AppException(this.key);
}

abstract class AuthRepository {
  /// The signed-in user's id, or null when signed out.
  Stream<String?> get userId;
  Future<void> register(String name, String email, String password);
  Future<void> logIn(String email, String password);
  Future<void> logOut();
  Future<void> resetPassword(String email);
}

abstract class DataRepository {
  Stream<Profile?> profile(String uid);
  Future<void> saveProfile(Profile profile);

  Stream<List<Task>> tasks(String uid);
  Future<void> saveTask(String uid, Task task);
  Future<void> deleteTask(String uid, String taskId);

  Stream<List<Session>> sessions(String uid);
  Future<void> saveSession(String uid, Session session);
  Future<void> deleteSession(String uid, String sessionId);
}

abstract class RoomRepository {
  Stream<List<Room>> roomsOf(String uid);
  Stream<List<Member>> members(String code);
  Future<Room> create(String name, Member me);
  Future<void> join(String code, Member me);
  Future<void> updateMe(String code, Member me);

  /// Used both for leaving a room and for removing someone else as the owner.
  Future<void> remove(String code, String uid);
  Future<void> close(Room room);
}
