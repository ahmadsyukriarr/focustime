/// All the statistics are worked out from the session log by the small
/// functions below. They do not touch the screen or the database, which makes
/// them easy to test (see test/stats_test.dart).
library;

import 'models.dart';

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Monday of the week that [d] is in.
DateTime weekStart(DateTime d) => addDays(d, 1 - d.weekday);

/// A label such as "2026-12-21" that identifies a week by its Monday.
String weekKey(DateTime d) => weekStart(d).toIso8601String().substring(0, 10);

int minutesOn(List<Session> all, DateTime day) => all
    .where((s) => dayOf(s.start) == dayOf(day))
    .fold(0, (sum, s) => sum + s.minutes);

int landedOn(List<Session> all, DateTime day) =>
    all.where((s) => s.landed && dayOf(s.start) == dayOf(day)).length;

/// Focus minutes for Monday to Sunday of the week that [now] is in.
List<int> weekMinutes(List<Session> all, DateTime now) => [
  for (var i = 0; i < 7; i++) minutesOn(all, addDays(weekStart(now), i)),
];

/// This week's minutes for each subject, largest first.
List<MapEntry<String, int>> minutesBySubject(List<Session> all, DateTime now) {
  final start = weekStart(now), end = addDays(start, 7);
  final totals = <String, int>{};
  for (final s in all) {
    if (s.start.isBefore(start) || !s.start.isBefore(end)) continue;
    totals[s.subject] = (totals[s.subject] ?? 0) + s.minutes;
  }
  totals.removeWhere((_, minutes) => minutes == 0);
  return totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

/// How many days in a row the daily goal was reached. Today only adds to the
/// streak: it does not break it while there is still time to reach the goal.
int streak(List<Session> all, int goal, DateTime now) {
  final perDay = <DateTime, int>{};
  for (final s in all) {
    perDay[dayOf(s.start)] = (perDay[dayOf(s.start)] ?? 0) + s.minutes;
  }
  bool reached(DateTime d) => (perDay[dayOf(d)] ?? 0) >= goal;
  var day = reached(now) ? dayOf(now) : addDays(now, -1);
  var count = 0;
  while (reached(day)) {
    count++;
    day = addDays(day, -1);
  }
  return count;
}

/// Completed flights for one task.
int landedFor(List<Session> all, String taskId) =>
    all.where((s) => s.landed && s.taskId == taskId).length;

/// Cities reached by finishing a flight. Diverted flights earn no stamp.
Set<String> stamps(List<Session> all) => {
  for (final s in all)
    if (s.landed) s.to,
};

/// The session log as a CSV file. Quotes are doubled, and a leading = + - @
/// gets an apostrophe so that a spreadsheet does not run it as a formula.
String toCsv(List<Session> all) {
  String cell(Object v) {
    var t = '$v';
    if (RegExp(r'^[=+\-@]').hasMatch(t)) t = "'$t";
    return '"${t.replaceAll('"', '""')}"';
  }

  return [
    'Start,Task,Subject,Minutes,Status,From,To,Note',
    for (final s in all)
      [
        s.start.toIso8601String().substring(0, 16).replaceFirst('T', ' '),
        s.taskTitle,
        s.subject,
        s.minutes,
        s.landed ? 'Landed' : 'Diverted',
        s.from,
        s.to,
        s.note,
      ].map(cell).join(','),
  ].join('\r\n');
}
