import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focustime/app.dart';
import 'package:focustime/data/repositories.dart';
import 'package:focustime/models/models.dart';
import 'package:focustime/screens/avatar_screen.dart';
import 'package:focustime/screens/log_screen.dart';
import 'package:focustime/screens/plus_screen.dart';
import 'package:focustime/screens/settings_screen.dart';
import 'package:focustime/state/app_data.dart';
import 'package:focustime/state/flight_timer.dart';
import 'package:focustime/state/settings.dart';
import 'package:focustime/widgets/flight_map.dart';
import 'package:focustime/widgets/ticket.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

/// Walks through the whole app with in-memory data. To also save a picture of
/// every screen:  flutter test test/app_test.dart --dart-define=SHOTS=folder
const shots = String.fromEnvironment('SHOTS');

DateTime clock = DateTime(2026, 12, 26, 20, 30);
DateTime d(int day, [int h = 20, int m = 0]) => DateTime(2026, 12, day, h, m);

class World {
  final FakeAuth auth;
  final FakeData data;
  final FakeRooms rooms;
  final alerts = FakeNotifier();
  late final Settings settings;
  late final FlightTimer timer;
  late final AppData app;
  World({String? user = 'me', FakeData? data, FakeRooms? rooms})
    : auth = FakeAuth(user),
      data = data ?? FakeData(),
      rooms = rooms ?? FakeRooms();
}

Task task(
  String id,
  String title,
  String subject, {
  int? due,
  int est = 2,
  bool done = false,
}) => Task(
  id: id,
  title: title,
  subject: subject,
  due: due == null ? null : DateTime(2026, 12, due),
  estimate: est,
  done: done,
  createdAt: d(20),
);

int _id = 0;
Session flight(
  DateTime start,
  String to, {
  String id = 'a',
  String title = 'Lab report',
  String subject = 'SSW3401',
  int min = 25,
  bool landed = true,
}) => Session(
  id: 's${_id++}',
  taskId: id,
  taskTitle: title,
  subject: subject,
  start: start,
  minutes: min,
  landed: landed,
  from: 'KUL',
  to: to,
);

World busy() => World(
  data: FakeData(
    profile: const Profile(
      uid: 'me',
      name: 'Arif',
      email: 'arif@example.com',
      avatar: Avatar(style: 'side', hair: 1, skin: 3, shirt: 1),
      subjects: ['SSW3401', 'CCS3302', 'LPC2107'],
    ),
    tasks: [
      task('a', 'Lab report', 'SSW3401', due: 28, est: 4),
      task('b', 'Revise graphs', 'CCS3302', due: 29, est: 3),
      task(
        'c',
        'Chapter 8 vocabulary and listening practice',
        'LPC2107',
        due: 25,
      ),
      task('e', 'Read paper', 'SSW3401', done: true),
    ],
    sessions: [
      flight(d(26, 19, 30), 'TPE'),
      flight(d(26, 18), 'BKK'),
      for (final (day, city) in const [
        (25, 'DPS'),
        (24, 'DEL'),
        (23, 'SIN'),
        (22, 'NRT'),
      ])
        for (var i = 0; i < 4; i++)
          flight(
            d(day, 15 + i),
            city,
            id: 'b',
            title: 'Revise graphs',
            subject: i.isEven ? 'CCS3302' : 'LPC2107',
          ),
      flight(
        d(23, 21),
        'HKG',
        id: 'c',
        title: 'Chapter 8 vocabulary',
        subject: 'LPC2107',
        min: 10,
        landed: false,
      ),
    ]..sort((a, b) => b.start.compareTo(a.start)),
  ),
  rooms: FakeRooms(
    rooms: [
      const Room(
        code: 'K7M2QP',
        name: 'SSW3401 Study Group',
        ownerId: 'me',
        memberIds: ['me', 'x', 'y', 'z', 'w'],
      ),
    ],
    members: {
      'K7M2QP': [
        Member(
          uid: 'x',
          name: 'Aina',
          avatar: const Avatar(style: 'scarf', hair: 0),
          streak: 3,
          weekMinutes: 480,
          weekKey: '2026-12-21',
          subject: 'SSW3401',
          city: 'HKG',
          endsAt: clock.add(const Duration(minutes: 12)),
        ),
        Member(
          uid: 'y',
          name: 'Daniel',
          avatar: const Avatar(skin: 1, hair: 2, shirt: 2),
          streak: 6,
          weekMinutes: 610,
          weekKey: '2026-12-21',
          subject: 'CCS3302',
          city: 'NRT',
          endsAt: clock.add(const Duration(minutes: 38)),
        ),
        Member(
          uid: 'z',
          name: 'Mei Ling',
          avatar: const Avatar(style: 'bob', skin: 0, shirt: 4),
          streak: 1,
          weekMinutes: 325,
          weekKey: '2026-12-21',
          subject: 'LPC2107',
          city: 'BKK',
          endsAt: clock.add(const Duration(minutes: 4)),
        ),
        const Member(
          uid: 'w',
          name: 'Farid',
          avatar: Avatar(style: 'round', skin: 4, shirt: 3),
          weekMinutes: 900,
          weekKey: '2026-12-14',
        ),
      ],
    },
  ),
);

Future<void> loadFonts() async {
  final loader = FontLoader('AlbertSans');
  for (final w in ['Regular', 'Medium', 'SemiBold']) {
    loader.addFont(rootBundle.load('assets/fonts/AlbertSans-$w.ttf'));
  }
  await loader.load();
  final icons = File(
    '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    await (FontLoader(
          'MaterialIcons',
        )..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
        .load();
  }
}

final _shotKey = GlobalKey();

extension on WidgetTester {
  Future<void> start(
    World w, {
    String lang = 'en',
    bool dark = true,
    double text = 1,
    Size size = const Size(390, 844),
  }) async {
    clock = d(26, 20, 30);
    view.physicalSize = size * 2;
    view.devicePixelRatio = 2;
    view.padding = const FakeViewPadding(top: 56);
    platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(view.reset);
    addTearDown(platformDispatcher.clearTextScaleFactorTestValue);
    SharedPreferences.setMockInitialValues({
      'lang': lang,
      'theme': dark ? 2 : 1,
    });
    final prefs = await SharedPreferences.getInstance();
    w.settings = Settings(prefs);
    w.timer = FlightTimer(prefs, w.settings, w.alerts, clock: () => clock);
    w.app = AppData(
      auth: w.auth,
      data: w.data,
      roomRepo: w.rooms,
      settings: w.settings,
      timer: w.timer,
      notifier: w.alerts,
      clock: () => clock,
    );
    await runAsync(WorldMap.load);
    await pumpWidget(
      RepaintBoundary(
        key: _shotKey,
        child: FocusTimeApp(settings: w.settings, timer: w.timer, data: w.app),
      ),
    );
    await settle();
  }

  /// Pumps for a while. pumpAndSettle cannot be used, as the timer never rests.
  Future<void> settle([int ms = 1200]) async {
    for (var i = 0; i < 6; i++) {
      await pump(Duration(milliseconds: ms ~/ 6));
    }
  }

  Future<void> skip(World w, Duration t) async {
    clock = clock.add(t);
    w.timer.tick();
    await settle(3000);
  }

  Future<void> tapOn(Finder f) async {
    // Long pages only build what is on the screen, so scroll down to find it.
    for (var i = 0; i < 8 && f.evaluate().isEmpty; i++) {
      await drag(find.byType(Scrollable).first, const Offset(0, -250));
      await settle(300);
    }
    await ensureVisible(f);
    await settle(300);
    await tap(f);
    await settle();
  }

  Future<void> shot(String name) async {
    if (shots.isEmpty) return;
    await runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await settle(200);
    await runAsync(() async {
      final image =
          await (_shotKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$shots/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  /// Ends running timers so that the test can finish cleanly.
  Future<void> finish(World w) async {
    w.timer.reset();
    await pumpWidget(const SizedBox());
    w.app.dispose();
    w.timer.dispose();
    await pump(const Duration(seconds: 5));
  }
}

void main() {
  setUpAll(loadFonts);

  for (final dark in [true, false]) {
    final v = dark ? 'dark' : 'light';
    testWidgets('every screen, $v', (t) async {
      final w = busy();
      await t.start(w, dark: dark);
      await t.shot('$v-01-home');
      expect(find.text('4 days'), findsOneWidget);
      expect(find.text('50'), findsOneWidget);

      await t.tapOn(find.text('Tickets'));
      expect(find.textContaining('Delayed'), findsOneWidget);
      await t.shot('$v-02-tickets');
      await t.tapOn(find.text('New ticket'));
      await t.shot('$v-03-new-ticket');
      Navigator.of(t.element(find.text('New ticket'))).pop();
      await t.settle();

      await t.tapOn(find.text('Home'));
      await t.tapOn(find.text('Lab report'));
      await t.shot('$v-04-boarding');
      expect(find.text('2 of 4, 25 min'), findsNothing);
      await t.tapOn(find.text('Take off'));
      await t.settle(3000);
      expect(w.timer.phase, Phase.flying);
      await t.skip(w, const Duration(minutes: 13, seconds: 40));
      await t.shot('$v-05-flight-map');
      await t.drag(find.byType(PageView), const Offset(-300, 0));
      await t.settle();
      await t.shot('$v-06-flight-window');
      await t.skip(w, const Duration(minutes: 12));
      expect(w.timer.phase, Phase.landed);
      await t.shot('$v-07-landed');
      expect(w.data.log.value.first.minutes, 25);
      await t.tapOn(find.text('Start 5 min layover'));
      await t.shot('$v-08-layover');
      await t.tapOn(find.text('Skip layover'));

      await t.tapOn(find.text('Passport'));
      await t.shot('$v-09-passport');
      await t.tapOn(find.text('Flight log'));
      expect(find.byType(LogScreen), findsOneWidget);
      await t.shot('$v-10-log');
      await t.tapOn(find.text('Export CSV'));
      expect(
        find.byType(PlusScreen),
        findsOneWidget,
        reason: 'CSV belongs to Plus',
      );
      await t.shot('$v-11-plus');
      await t.tapOn(find.text('Try First class'));
      expect(w.data.person.value!.plus, true);
      Navigator.of(t.element(find.byType(LogScreen))).pop();
      await t.settle(5000);

      clock = d(26, 20, 30);
      await t.tapOn(find.text('Departures'));
      await t.shot('$v-12-room');
      expect(
        find.text('0 min'),
        findsOneWidget,
        reason: "last week's minutes do not count",
      );

      await t.tapOn(find.text('Home'));
      await t.tapOn(find.byTooltip('Settings'));
      expect(find.byType(SettingsScreen), findsOneWidget);
      await t.shot('$v-13-settings');
      await t.scrollUntilVisible(
        find.text('Avatar'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(SettingsScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.settle();
      await t.shot('$v-14-settings-2');
      await t.tapOn(find.text('Avatar'));
      expect(find.byType(AvatarScreen), findsOneWidget);
      await t.shot('$v-15-avatar');
      await t.finish(w);
    });
  }

  testWidgets('log in checks the form and explains a wrong password', (
    t,
  ) async {
    final w = World(user: null);
    await t.start(w);
    await t.shot('dark-00-login');
    await t.tapOn(find.text('Check in'));
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(w.auth.calls, isEmpty);
    await t.enterText(find.byType(TextFormField).at(0), ' aina@example.com ');
    await t.enterText(find.byType(TextFormField).at(1), 'secret123');
    w.auth.fail = const AppException('errLogin');
    await t.tapOn(find.text('Check in'));
    expect(find.textContaining('email or password is wrong'), findsOneWidget);
    w.auth.fail = null;
    await t.settle(6000);
    await t.tapOn(find.text('Check in'));
    expect(w.auth.calls.last, 'login aina@example.com');
    expect(find.text('No tickets yet'), findsOneWidget);
    await t.shot('dark-16-home-empty');
    await t.tapOn(find.text('Departures'));
    await t.shot('dark-17-room-empty');
    await t.finish(w);
  });

  testWidgets('register needs a name and 8 characters', (t) async {
    final w = World(user: null);
    await t.start(w, dark: false);
    await t.tapOn(find.text('Create an account'));
    await t.enterText(find.byType(TextFormField).at(1), 'aina@example.com');
    await t.enterText(find.byType(TextFormField).at(2), 'short');
    await t.tapOn(find.text('Check in'));
    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Use at least 8 characters'), findsOneWidget);
    await t.shot('light-00-register');
    await t.enterText(find.byType(TextFormField).at(0), 'Aina');
    await t.enterText(find.byType(TextFormField).at(2), 'longenough');
    await t.tapOn(find.text('Check in'));
    expect(w.auth.calls, ['register Aina aina@example.com']);
    await t.finish(w);
  });

  testWidgets('create, edit, finish and delete a task', (t) async {
    final w = World();
    await t.start(w);
    await t.tapOn(find.text('Tickets'));
    await t.tapOn(find.text('New ticket'));
    await t.tapOn(find.text('Issue ticket'));
    expect(find.text('Say what the task is'), findsOneWidget);
    expect(find.text('Choose a subject'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'Quiz 3');
    await t.tapOn(find.text('Add subject'));
    await t.enterText(find.byType(TextFormField).last, 'SSW3401');
    await t.tapOn(find.text('Save'));
    await t.tapOn(find.text('First'));
    await t.tapOn(find.text('Issue ticket'));
    expect(w.data.taskList.value.single.subject, 'SSW3401');
    expect(w.data.taskList.value.single.priority, Priority.first);
    expect(w.data.person.value!.subjects, ['SSW3401']);

    await t.tapOn(find.byType(SmallTicket));
    await t.enterText(find.byType(TextFormField), 'Quiz 4');
    await t.tapOn(find.text('Save'));
    expect(w.data.taskList.value.single.title, 'Quiz 4');
    await t.tapOn(find.byType(SmallTicket));
    await t.tapOn(find.text('Mark as done'));
    expect(w.data.taskList.value.single.done, true);
    expect(find.byType(SmallTicket), findsNothing);
    await t.tapOn(find.text('All'));
    await t.tapOn(find.byType(SmallTicket));
    await t.tapOn(find.byTooltip('Delete'));
    await t.tapOn(find.text('Delete'));
    expect(w.data.taskList.value, isEmpty);
    await t.finish(w);
  });

  testWidgets('stop a flight early, then add a note and delete it', (t) async {
    final w = busy();
    await t.start(w);
    final before = w.data.log.value.length;
    await t.tapOn(find.text('Board next flight'));
    await t.tapOn(find.text('Take off'));
    await t.settle(3000);
    await t.skip(w, const Duration(minutes: 7));
    expect(w.rooms.updates.last.subject, 'LPC2107');
    await t.tapOn(find.text('Hold'));
    expect(w.rooms.updates.last.endsAt, null);
    await t.tapOn(find.text('Resume'));
    await t.tapOn(find.text('Divert'));
    expect(find.textContaining('The 7 min so far'), findsOneWidget);
    await t.tapOn(find.widgetWithText(TextButton, 'Stop'));
    expect(w.data.log.value.length, before + 1);
    expect(w.data.log.value.first.landed, false);
    await t.tapOn(find.text('Passport'));
    await t.tapOn(find.text('Flight log'));
    await t.tapOn(find.text('7 min'));
    await t.tapOn(find.text('Note'));
    await t.enterText(find.byType(TextFormField), 'Half of page 2');
    await t.tapOn(find.text('Save'));
    expect(find.text('Half of page 2'), findsOneWidget);
    await t.tapOn(find.text('7 min'));
    await t.tapOn(find.text('Delete'));
    await t.tapOn(find.text('Delete'));
    expect(w.data.log.value.length, before);
    await t.finish(w);
  });

  testWidgets('rooms: a wrong code is explained, a second room needs Plus', (
    t,
  ) async {
    final w = World();
    await t.start(w);
    await t.tapOn(find.text('Departures'));
    await t.tapOn(find.text('Join with a code'));
    await t.enterText(find.byType(TextFormField), 'abc');
    await t.tapOn(find.text('Join'));
    expect(find.text('The code has 6 characters'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'abcdef');
    await t.tapOn(find.text('Join'));
    expect(find.textContaining('No room has this code'), findsOneWidget);
    await t.settle(6000);
    await t.tapOn(find.text('Open a room'));
    await t.enterText(find.byType(TextFormField), 'Night owls');
    await t.tapOn(find.text('Open'));
    expect(find.text('Night owls'), findsOneWidget);
    await t.tapOn(find.byTooltip('More options'));
    await t.tapOn(find.text('Open a room'));
    expect(find.byType(PlusScreen), findsOneWidget);
    await t.finish(w);
  });

  testWidgets('the owner can remove a member and close the room', (t) async {
    final w = busy();
    await t.start(w);
    await t.tapOn(find.text('Departures'));
    await t.tapOn(find.text('Farid'));
    await t.tapOn(find.text('Remove'));
    expect(w.rooms.rooms.value.single.memberIds, ['me', 'x', 'y', 'z']);
    expect(find.text('Farid'), findsNothing);
    await t.tapOn(find.byTooltip('More options'));
    await t.tapOn(find.text('Close room'));
    await t.tapOn(find.widgetWithText(TextButton, 'Close room'));
    expect(w.rooms.rooms.value, isEmpty);
    await t.finish(w);
  });

  testWidgets('reminders follow the goal, due dates and log out', (t) async {
    final w = busy();
    clock = d(26, 12);
    await t.start(w);
    // 20:30 on the clock, so today's 20:00 reminder has passed: 6 days left.
    expect(w.alerts.planned.keys.where((id) => id >= 40 && id < 47).length, 6);
    expect(w.alerts.titles.values, contains('Due tomorrow: Revise graphs'));
    await w.auth.logOut();
    await t.settle();
    expect(w.alerts.planned, isEmpty);
    expect(find.text('Check in'), findsOneWidget);
    await t.finish(w);
  });

  // Longer words and larger text must not break the layout. Flutter reports an
  // error if anything overflows, which makes these tests fail.
  for (final (name, lang, text, size) in const [
    ('Bahasa Melayu', 'ms', 1.0, Size(390, 844)),
    ('small phone', 'en', 1.0, Size(360, 640)),
    ('large text', 'ms', 1.35, Size(390, 844)),
  ]) {
    testWidgets('layout holds: $name', (t) async {
      final w = busy();
      await t.start(w, lang: lang, text: text, size: size, dark: false);
      final k = name.replaceAll(' ', '-');
      await t.shot('x-$k-home');
      for (final (i, tab) in ['tickets', 'fly', 'passport', 'room'].indexed) {
        await t.tap(
          find
              .byType(InkWell)
              .at(find.byType(InkWell).evaluate().length - 4 + i),
        );
        await t.settle();
        await t.shot('x-$k-$tab');
      }
      await t.tap(
        find.byType(InkWell).at(find.byType(InkWell).evaluate().length - 3),
      );
      await t.settle();
      w.timer.takeOff(
        title: 'Long task name that keeps going and going',
        subject: 'SSW3401',
        from: 'KUL',
        to: 'LHR',
      );
      await t.settle();
      await t.shot('x-$k-flight');
      await t.skip(w, const Duration(minutes: 26));
      await t.shot('x-$k-landed');
      w.timer.startLayover();
      await t.settle();
      await t.shot('x-$k-layover');
      await t.finish(w);
    });
  }
}
