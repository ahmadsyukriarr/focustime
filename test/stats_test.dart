import 'package:flutter_test/flutter_test.dart';
import 'package:focustime/data/cities.dart';
import 'package:focustime/l10n.dart';
import 'package:focustime/models/models.dart';
import 'package:focustime/models/stats.dart';

var _n = 0;
Session s(
  DateTime start,
  int minutes, {
  bool landed = true,
  String subject = 'SSW3401',
  String to = 'HKG',
  String title = 'Lab report',
  String note = '',
}) => Session(
  id: '${_n++}',
  taskId: 't1',
  taskTitle: title,
  subject: subject,
  start: start,
  minutes: minutes,
  landed: landed,
  from: 'KUL',
  to: to,
  note: note,
);

void main() {
  final sat = DateTime(2026, 12, 26, 21);
  DateTime day(int d) => DateTime(2026, 12, d, 20);

  test('minutes and flights today; diverted minutes count, diverted flights do not', () {
    final log = [s(day(26), 25), s(day(26), 10, landed: false), s(day(25), 50)];
    expect(minutesOn(log, sat), 35);
    expect(landedOn(log, sat), 1);
    expect(landedFor(log, 't1'), 2);
  });

  test('the week runs from Monday to Sunday', () {
    final log = [
      s(day(20), 99),
      s(day(21), 50),
      s(day(26), 25),
      s(day(27), 30),
    ];
    expect(weekMinutes(log, sat), [50, 0, 0, 0, 0, 25, 30]);
    expect(weekKey(sat), '2026-12-21');
    expect(weekKey(DateTime(2027, 1, 1)), '2026-12-28');
  });

  test('streak: today adds but does not break it', () {
    final log = [
      s(day(23), 100),
      s(day(24), 60),
      s(day(24), 40),
      s(day(25), 100),
    ];
    expect(streak(log, 100, sat), 3);
    expect(streak([...log, s(day(26), 100)], 100, sat), 4);
    expect(
      streak([s(day(24), 100)], 100, sat),
      0,
      reason: 'yesterday was missed',
    );
    expect(streak([], 100, sat), 0);
  });

  test('time by subject covers this week only, largest first', () {
    final log = [
      s(day(21), 25),
      s(day(22), 50, subject: 'CCS3302'),
      s(day(19), 500),
    ];
    expect(
      [for (final e in minutesBySubject(log, sat)) '${e.key} ${e.value}'],
      ['CCS3302 50', 'SSW3401 25'],
    );
  });

  test('only finished flights earn a stamp', () {
    expect(stamps([s(day(26), 25), s(day(26), 9, landed: false, to: 'NRT')]), {
      'HKG',
    });
  });

  test('CSV escapes quotes and formulas', () {
    final csv = toCsv([
      s(day(26), 25, title: 'Read "Clean Code"', note: '=1+1'),
    ]);
    expect(csv, contains('"Read ""Clean Code"""'));
    expect(csv, contains('"\'=1+1"'));
    expect(csv.split('\r\n').length, 2);
  });

  test('longer focus flies farther, and the last city is not repeated', () {
    final kul = homeCities.first;
    double far(int m) => distanceKm(kul, fittingCities(kul, m).first);
    expect(distanceKm(kul, cityOf('HKG')), closeTo(2540, 25));
    expect(far(5), lessThan(far(25)));
    expect(far(25), lessThan(far(60)));
    expect(far(60), lessThan(far(120)));
    expect(fittingCities(kul, 25).first.code, 'HKG');
    expect(fittingCities(kul, 25, last: 'HKG').first.code, isNot('HKG'));
    final seen = fittingCities(kul, 25, visited: {'HKG'}).first;
    expect(seen.code, isNot('HKG'), reason: 'prefers a city without a stamp');
    for (final h in homeCities) {
      for (var m = 1; m <= 120; m++) {
        final all = {for (final d in destinations) d.code};
        final fits = fittingCities(h, m, visited: all, last: 'SIN');
        expect(fits.length, 4);
        expect(fits.first.code, isNot('SIN'));
      }
    }
  });

  test('models survive a round trip through the database format', () {
    final t = Task(
      id: 'x',
      title: 'A',
      subject: 'B',
      due: DateTime(2027),
      priority: Priority.first,
      estimate: 3,
      createdAt: sat,
    );
    final t2 = Task.fromMap('x', t.toMap());
    expect(t2.toMap(), t.toMap());
    final a = s(day(26), 25, note: 'n');
    expect(Session.fromMap(a.id, a.toMap()).toMap(), a.toMap());
    const p = Profile(
      uid: 'u',
      name: 'N',
      email: 'e',
      avatar: Avatar(style: 'scarf', hair: 0),
      subjects: ['X'],
      plus: true,
    );
    expect(Profile.fromMap('u', p.toMap()).toMap(), p.toMap());
  });

  test('texts: values are filled in, in both languages', () {
    expect(tr('en', 'landedIn', {'city': 'Tokyo'}), 'Landed in Tokyo');
    expect(tr('ms', 'landedIn', {'city': 'Tokyo'}), 'Mendarat di Tokyo');
  });
}
