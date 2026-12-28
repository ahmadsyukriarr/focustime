import 'package:flutter_test/flutter_test.dart';
import 'package:focustime/data/notifier.dart';
import 'package:focustime/models/models.dart';
import 'package:focustime/state/flight_timer.dart';
import 'package:focustime/state/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';

void main() {
  late SharedPreferences prefs;
  late Settings settings;
  late FakeNotifier alerts;
  late FlightTimer timer;
  late List<Session> log;
  var now = DateTime(2026, 12, 26, 20);

  FlightTimer make() =>
      FlightTimer(prefs, settings, alerts, clock: () => now)
        ..onSession = log.add;
  void pass(Duration d) {
    now = now.add(d);
    timer.tick();
  }

  void fly() => timer.takeOff(
    taskId: 't',
    title: 'Lab',
    subject: 'SSW3401',
    from: 'KUL',
    to: 'HKG',
  );

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    settings = Settings(prefs);
    alerts = FakeNotifier();
    log = [];
    now = DateTime(2026, 12, 26, 20);
    timer = make();
  });
  tearDown(() => timer.dispose());

  test('a full flight lands, is logged and waits for a tap', () {
    fly();
    expect(alerts.planned[AlertIds.landing], DateTime(2026, 12, 26, 20, 25));
    pass(const Duration(minutes: 24, seconds: 59));
    expect(timer.phase, Phase.flying);
    pass(const Duration(seconds: 1));
    expect(timer.phase, Phase.landed);
    expect(log.single.minutes, 25);
    expect(log.single.landed, true);
    expect(alerts.buzzes, 1);
    pass(const Duration(hours: 1));
    expect(timer.phase, Phase.landed);
    timer.startLayover();
    expect(timer.left, const Duration(minutes: 5));
    pass(const Duration(minutes: 5));
    expect(timer.phase, Phase.idle);
    expect(log.length, 1);
  });

  test('time on hold is not counted, and its alert is cancelled', () {
    fly();
    pass(const Duration(minutes: 10));
    timer.hold();
    expect(alerts.planned, isEmpty);
    pass(const Duration(hours: 2));
    expect(timer.left, const Duration(minutes: 15));
    timer.resume();
    expect(
      alerts.planned[AlertIds.landing],
      now.add(const Duration(minutes: 15)),
    );
    pass(const Duration(minutes: 15));
    expect(log.single.minutes, 25);
  });

  test('stopping early logs the minutes flown as diverted', () {
    fly();
    pass(const Duration(minutes: 12, seconds: 40));
    timer.divert();
    expect(log.single.minutes, 12);
    expect(log.single.landed, false);
    expect(timer.phase, Phase.idle);
    expect(alerts.planned, isEmpty);
  });

  test('stopping within a minute logs nothing', () {
    fly();
    pass(const Duration(seconds: 50));
    timer.divert();
    expect(log, isEmpty);
  });

  test('it continues after the app was closed', () {
    fly();
    timer.dispose();
    now = now.add(const Duration(minutes: 10));
    timer = make();
    expect(timer.phase, Phase.flying);
    expect(timer.left, const Duration(minutes: 15));
    expect(timer.taskTitle, 'Lab');
    timer.dispose();
    now = now.add(const Duration(hours: 5));
    timer = make()..tick();
    expect(timer.phase, Phase.landed);
    expect(log.single.minutes, 25);
    expect(alerts.buzzes, 0, reason: 'it ended long ago');
  });

  test('automatic layovers also work while the app is closed', () {
    settings.autoBreak = true;
    fly();
    expect(alerts.planned[AlertIds.layoverEnd], DateTime(2026, 12, 26, 20, 30));
    pass(const Duration(minutes: 27));
    expect(timer.phase, Phase.layover);
    expect(timer.left, const Duration(minutes: 3));
    pass(const Duration(hours: 1));
    expect(timer.phase, Phase.idle);
    expect(log.length, 1);
  });

  test('every fourth layover is long', () {
    for (var i = 1; i <= 5; i++) {
      fly();
      pass(const Duration(minutes: 25));
      expect(timer.breakMinutes, i == 4 ? 15 : 5, reason: 'flight $i');
      i.isEven ? timer.skipLayover() : timer.startLayover();
      timer.skipLayover();
    }
  });

  test('changing the settings does not change a flight in the air', () {
    fly();
    settings.focus = 50;
    pass(const Duration(minutes: 25));
    expect(log.single.minutes, 25);
  });
}
