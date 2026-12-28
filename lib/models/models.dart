/// Plain data classes. Each one knows how to turn itself into a map for
/// Firestore (toMap) and how to rebuild itself from one (fromMap).
library;

DateTime _date(dynamic v) =>
    v is int ? DateTime.fromMillisecondsSinceEpoch(v) : DateTime.now();

enum Priority { economy, business, first }

/// A task. In the app it is shown as a plane ticket.
class Task {
  final String id;
  final String title;
  final String subject;
  final DateTime? due;
  final Priority priority;
  final int estimate; // how many flights (focus sessions) it should take
  final bool done;
  final DateTime createdAt;

  const Task({
    required this.id,
    required this.title,
    required this.subject,
    this.due,
    this.priority = Priority.business,
    this.estimate = 2,
    this.done = false,
    required this.createdAt,
  });

  Task copyWith({bool? done}) => Task(
    id: id,
    title: title,
    subject: subject,
    due: due,
    priority: priority,
    estimate: estimate,
    done: done ?? this.done,
    createdAt: createdAt,
  );

  Map<String, dynamic> toMap() => {
    'title': title,
    'subject': subject,
    'due': due?.millisecondsSinceEpoch,
    'priority': priority.index,
    'estimate': estimate,
    'done': done,
    'createdAt': createdAt.millisecondsSinceEpoch,
  };

  factory Task.fromMap(String id, Map<String, dynamic> m) => Task(
    id: id,
    title: m['title'] ?? '',
    subject: m['subject'] ?? '',
    due: m['due'] == null ? null : _date(m['due']),
    priority: Priority.values[((m['priority'] ?? 1) as int).clamp(0, 2)],
    estimate: m['estimate'] ?? 1,
    done: m['done'] ?? false,
    createdAt: _date(m['createdAt']),
  );
}

/// One focus session. [landed] is true when it ran to the end, and false when
/// it was stopped early (shown as "Diverted"). Its minutes count either way.
class Session {
  final String id;
  final String? taskId;
  final String taskTitle;
  final String subject;
  final DateTime start;
  final int minutes;
  final bool landed;
  final String from;
  final String to;
  final String note;

  const Session({
    required this.id,
    this.taskId,
    required this.taskTitle,
    required this.subject,
    required this.start,
    required this.minutes,
    required this.landed,
    required this.from,
    required this.to,
    this.note = '',
  });

  Session withNote(String note) => Session(
    id: id,
    taskId: taskId,
    taskTitle: taskTitle,
    subject: subject,
    start: start,
    minutes: minutes,
    landed: landed,
    from: from,
    to: to,
    note: note,
  );

  Map<String, dynamic> toMap() => {
    'taskId': taskId,
    'taskTitle': taskTitle,
    'subject': subject,
    'start': start.millisecondsSinceEpoch,
    'minutes': minutes,
    'landed': landed,
    'from': from,
    'to': to,
    'note': note,
  };

  factory Session.fromMap(String id, Map<String, dynamic> m) => Session(
    id: id,
    taskId: m['taskId'],
    taskTitle: m['taskTitle'] ?? '',
    subject: m['subject'] ?? '',
    start: _date(m['start']),
    minutes: m['minutes'] ?? 0,
    landed: m['landed'] ?? false,
    from: m['from'] ?? 'KUL',
    to: m['to'] ?? 'SIN',
    note: m['note'] ?? '',
  );
}

/// Choices from the avatar builder. The numbers are positions in the colour
/// lists in widgets/avatar.dart.
class Avatar {
  final String style;
  final int hair;
  final int skin;
  final int shirt;
  const Avatar({
    this.style = 'short',
    this.hair = 1,
    this.skin = 2,
    this.shirt = 0,
  });

  Avatar copyWith({String? style, int? hair, int? skin, int? shirt}) => Avatar(
    style: style ?? this.style,
    hair: hair ?? this.hair,
    skin: skin ?? this.skin,
    shirt: shirt ?? this.shirt,
  );

  Map<String, dynamic> toMap() => {
    'style': style,
    'hair': hair,
    'skin': skin,
    'shirt': shirt,
  };

  factory Avatar.fromMap(Map<String, dynamic>? m) => m == null
      ? const Avatar()
      : Avatar(
          style: m['style'] ?? 'short',
          hair: m['hair'] ?? 1,
          skin: m['skin'] ?? 2,
          shirt: m['shirt'] ?? 0,
        );
}

class Profile {
  final String uid;
  final String name;
  final String email;
  final Avatar avatar;
  final String home; // airport code of the home city
  final List<String> subjects;
  final bool plus; // mock upgrade, no payment involved

  const Profile({
    required this.uid,
    required this.name,
    required this.email,
    this.avatar = const Avatar(),
    this.home = 'KUL',
    this.subjects = const [],
    this.plus = false,
  });

  Profile copyWith({
    Avatar? avatar,
    String? home,
    List<String>? subjects,
    bool? plus,
  }) => Profile(
    uid: uid,
    name: name,
    email: email,
    avatar: avatar ?? this.avatar,
    home: home ?? this.home,
    subjects: subjects ?? this.subjects,
    plus: plus ?? this.plus,
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'avatar': avatar.toMap(),
    'home': home,
    'subjects': subjects,
    'plus': plus,
  };

  factory Profile.fromMap(String uid, Map<String, dynamic> m) => Profile(
    uid: uid,
    name: m['name'] ?? '',
    email: m['email'] ?? '',
    avatar: Avatar.fromMap((m['avatar'] as Map?)?.cast<String, dynamic>()),
    home: m['home'] ?? 'KUL',
    subjects: List<String>.from(m['subjects'] ?? const []),
    plus: m['plus'] ?? false,
  );
}

/// A Focus Room. Its document id is the 6-character join code.
class Room {
  static const maxMembers = 20;
  final String code;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  const Room({
    required this.code,
    required this.name,
    required this.ownerId,
    required this.memberIds,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'ownerId': ownerId,
    'memberIds': memberIds,
  };

  factory Room.fromMap(String code, Map<String, dynamic> m) => Room(
    code: code,
    name: m['name'] ?? '',
    ownerId: m['ownerId'] ?? '',
    memberIds: List<String>.from(m['memberIds'] ?? const []),
  );
}

/// What the other people in a room can see about one member.
class Member {
  final String uid;
  final String name;
  final Avatar avatar;
  final int streak;
  final int weekMinutes;
  final String weekKey; // which week weekMinutes belongs to
  final String? subject; // set while the member is focusing
  final String? city;
  final DateTime? endsAt;

  const Member({
    required this.uid,
    required this.name,
    required this.avatar,
    this.streak = 0,
    this.weekMinutes = 0,
    this.weekKey = '',
    this.subject,
    this.city,
    this.endsAt,
  });

  bool isFlying(DateTime now) => endsAt != null && endsAt!.isAfter(now);

  /// Minutes from an older week do not count on this week's leaderboard.
  int minutesIn(String week) => week == weekKey ? weekMinutes : 0;

  Map<String, dynamic> toMap() => {
    'name': name,
    'avatar': avatar.toMap(),
    'streak': streak,
    'weekMinutes': weekMinutes,
    'weekKey': weekKey,
    'subject': subject,
    'city': city,
    'endsAt': endsAt?.millisecondsSinceEpoch,
  };

  factory Member.fromMap(String uid, Map<String, dynamic> m) => Member(
    uid: uid,
    name: m['name'] ?? '',
    avatar: Avatar.fromMap((m['avatar'] as Map?)?.cast<String, dynamic>()),
    streak: m['streak'] ?? 0,
    weekMinutes: m['weekMinutes'] ?? 0,
    weekKey: m['weekKey'] ?? '',
    subject: m['subject'],
    city: m['city'],
    endsAt: m['endsAt'] == null ? null : _date(m['endsAt']),
  );
}
