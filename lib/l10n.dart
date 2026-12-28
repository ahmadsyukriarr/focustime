import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/cities.dart';
import 'state/settings.dart';

/// Every text in the app: English first, then Bahasa Melayu.
/// {name} is replaced by a value when the text is shown.
const _texts = <String, (String, String)>{
  // Tabs and titles
  'home': ('Home', 'Utama'),
  'tickets': ('Tickets', 'Tiket'),
  'fly': ('Fly', 'Terbang'),
  'passport': ('Passport', 'Pasport'),
  'departures': ('Departures', 'Berlepas'),
  'settings': ('Settings', 'Tetapan'),
  'today': ('Today', 'Hari ini'),
  // Log in
  'tagline': (
    'Study one flight at a time',
    'Belajar satu penerbangan demi satu',
  ),
  'name': ('Name', 'Nama'),
  'email': ('Email', 'E-mel'),
  'password': ('Password', 'Kata laluan'),
  'checkIn': ('Check in', 'Daftar masuk'),
  'logIn': ('Log in', 'Log masuk'),
  'forgot': ('Forgot password?', 'Lupa kata laluan?'),
  'createAccount': ('Create an account', 'Cipta akaun'),
  'haveAccount': ('I already have an account', 'Saya sudah ada akaun'),
  'resetSent': (
    'If {email} has an account, a reset link is on its way. Check spam too.',
    'Jika {email} mempunyai akaun, pautan set semula akan dihantar. Semak spam juga.',
  ),
  'logOut': ('Log out', 'Log keluar'),
  'logOutAsk': ('Log out of FocusTime?', 'Log keluar daripada FocusTime?'),
  // Errors
  'needName': ('Enter your name', 'Masukkan nama anda'),
  'errEmail': ('Enter a valid email address', 'Masukkan alamat e-mel yang sah'),
  'errPassword': (
    'Use at least 8 characters',
    'Gunakan sekurang-kurangnya 8 aksara',
  ),
  'needPassword': ('Enter your password', 'Masukkan kata laluan anda'),
  'errEmailUsed': (
    'This email already has an account. Log in instead.',
    'E-mel ini sudah mempunyai akaun. Sila log masuk.',
  ),
  'errLogin': (
    'The email or password is wrong. Check both and try again.',
    'E-mel atau kata laluan salah. Semak dan cuba lagi.',
  ),
  'errTooMany': (
    'Too many tries. Wait a few minutes, then try again.',
    'Terlalu banyak percubaan. Tunggu beberapa minit, kemudian cuba lagi.',
  ),
  'errNetwork': (
    'No connection. Check your internet and try again.',
    'Tiada sambungan. Semak internet anda dan cuba lagi.',
  ),
  'errUnknown': (
    'That did not work. Try again in a moment.',
    'Tidak berjaya. Cuba lagi sebentar nanti.',
  ),
  'errNoRoom': (
    'No room has this code. Check it with your group.',
    'Tiada bilik dengan kod ini. Semak dengan kumpulan anda.',
  ),
  'errRoomFull': (
    'This room is full (20 members).',
    'Bilik ini penuh (20 ahli).',
  ),
  // Home
  'ofMin': ('of {n} min', 'daripada {n} min'),
  'streakDays': ('{n} days', '{n} hari'),
  'streakDay': ('{n} day', '{n} hari'),
  'goalStreak': ('Goal streak', 'Hari berturut'),
  'nFlights': ('{n} flights', '{n} penerbangan'),
  'nFlight': ('{n} flight', '{n} penerbangan'),
  'landedToday': ('Landed today', 'Mendarat hari ini'),
  'nextDepartures': ('Next departures', 'Berlepas seterusnya'),
  'boardNext': ('Board next flight', 'Naik penerbangan'),
  'noTickets': ('No tickets yet', 'Tiada tiket lagi'),
  'noTicketsBody': (
    'Add a task and it becomes a ticket you can fly.',
    'Tambah tugasan dan ia menjadi tiket untuk anda terbang.',
  ),
  // Tickets
  'upcoming': ('Upcoming', 'Akan datang'),
  'done': ('Landed', 'Selesai'),
  'all': ('All', 'Semua'),
  'newTicket': ('New ticket', 'Tiket baharu'),
  'editTicket': ('Edit ticket', 'Sunting tiket'),
  'flights': ('flights', 'terbang'),
  'due': ('Due {d}', 'Tarikh akhir {d}'),
  'noDue': ('No due date', 'Tiada tarikh akhir'),
  'late': ('Delayed since {d}', 'Lewat sejak {d}'),
  'finished': ('Finished', 'Selesai'),
  'nothingLanded': ('Nothing has landed yet', 'Belum ada yang selesai'),
  'nothingLandedBody': (
    'Mark a ticket as done and it appears here.',
    'Tandakan tiket sebagai selesai dan ia muncul di sini.',
  ),
  'task': ('Task', 'Tugasan'),
  'subject': ('Subject', 'Subjek'),
  'addSubject': ('Add subject', 'Tambah subjek'),
  'subjectName': ('Subject name', 'Nama subjek'),
  'dueDate': ('Due date', 'Tarikh akhir'),
  'chooseDate': ('Choose a date', 'Pilih tarikh'),
  'clear': ('Clear', 'Padam'),
  'priority': ('Priority', 'Keutamaan'),
  'economy': ('Economy', 'Ekonomi'),
  'business': ('Business', 'Perniagaan'),
  'first': ('First', 'Pertama'),
  'low': ('Low', 'Rendah'),
  'medium': ('Medium', 'Sederhana'),
  'high': ('High', 'Tinggi'),
  'estimate': ('Estimated flights', 'Anggaran penerbangan'),
  'estimateBody': ('{n} × {m} min', '{n} × {m} min'),
  'issue': ('Issue ticket', 'Keluarkan tiket'),
  'saveTask': ('Save task', 'Simpan tugasan'),
  'needTask': ('Say what the task is', 'Nyatakan tugasan anda'),
  'needSubject': ('Choose a subject', 'Pilih subjek'),
  'markDone': ('Mark as done', 'Tandakan selesai'),
  'reopen': ('Mark as not done', 'Tandakan belum selesai'),
  'delete': ('Delete', 'Padam'),
  'deleteTask': ('Delete this ticket?', 'Padam tiket ini?'),
  'deleteTaskBody': (
    'Its flights stay in your log and statistics.',
    'Penerbangannya kekal dalam log dan statistik anda.',
  ),
  'cancel': ('Cancel', 'Batal'),
  'save': ('Save', 'Simpan'),
  'edit': ('Edit', 'Sunting'),
  'more': ('More options', 'Pilihan lain'),
  // Boarding pass and flight
  'ready': ('Ready to board', 'Sedia untuk naik'),
  'flightNo': ('Flight', 'Penerbangan'),
  'flightOf': ('{a} of {b}, {m} min', '{a} daripada {b}, {m} min'),
  'dueShort': ('Due', 'Tarikh akhir'),
  'takeOff': ('Take off', 'Berlepas'),
  'otherTicket': ('Choose another ticket', 'Pilih tiket lain'),
  'freeFlight': ('Free flight', 'Penerbangan bebas'),
  'freeFlightBody': ('Focus without a ticket', 'Fokus tanpa tiket'),
  'general': ('General', 'Umum'),
  'hold': ('Hold', 'Tahan'),
  'pause': ('Pause', 'Jeda'),
  'resume': ('Resume', 'Sambung'),
  'carryOn': ('Continue', 'Teruskan'),
  'divert': ('Divert', 'Lencong'),
  'stop': ('Stop', 'Henti'),
  'divertAsk': ('Stop this flight early?', 'Hentikan penerbangan ini awal?'),
  'divertBody': (
    'The {n} min so far still count, but you get no stamp.',
    '{n} min setakat ini masih dikira, tetapi tiada cop.',
  ),
  'divertShort': (
    'Flights under a minute are not logged.',
    'Penerbangan kurang seminit tidak direkodkan.',
  ),
  'keepFlying': ('Keep flying', 'Terus terbang'),
  'flown': ('Flown', 'Telah terbang'),
  'toGo': ('To go', 'Lagi'),
  'landsAt': ('Lands at', 'Mendarat'),
  'onHold': ('On hold', 'Ditahan'),
  'mapView': ('Map', 'Peta'),
  'windowView': ('Cabin window', 'Tingkap kabin'),
  'landedIn': ('Landed in {city}', 'Mendarat di {city}'),
  'minutesOn': ('{n} minutes on {task}', '{n} minit untuk {task}'),
  'aTicket': ('{a} to {b}', '{a} ke {b}'),
  'moreToGoal': (
    'Another {n} min reaches today’s goal.',
    'Lagi {n} min untuk capai sasaran hari ini.',
  ),
  'goalReached': ('Today’s goal is reached.', 'Sasaran hari ini tercapai.'),
  'startLayover': ('Start {n} min layover', 'Mula transit {n} min'),
  'skipLayover': ('Skip layover', 'Langkau transit'),
  'layover': ('Layover', 'Transit'),
  'layoverBody': ('Take a break in {city}', 'Berehat di {city}'),
  // Passport
  'stampsTitle': ('Stamps', 'Cop'),
  'ofCities': ('{a} of {b} cities', '{a} daripada {b} bandar'),
  'weekMinutes': ('Focus minutes this week', 'Minit fokus minggu ini'),
  'bySubject': ('Time by subject', 'Masa mengikut subjek'),
  'noWeek': (
    'Finish a flight to see your week here.',
    'Tamatkan penerbangan untuk melihat minggu anda.',
  ),
  'notVisited': ('Not visited yet', 'Belum dilawati'),
  // Flight log
  'log': ('Flight log', 'Log terbang'),
  'exportCsv': ('Export CSV', 'Eksport CSV'),
  'noFlights': ('No flights yet', 'Tiada penerbangan lagi'),
  'noFlightsBody': (
    'Every flight is saved here, also those you stop early.',
    'Setiap penerbangan disimpan di sini, termasuk yang dihentikan awal.',
  ),
  'landed': ('Landed', 'Mendarat'),
  'diverted': ('Diverted', 'Dilencongkan'),
  'note': ('Note', 'Nota'),
  'noteHint': ('What did you get done?', 'Apa yang telah anda siapkan?'),
  'deleteFlight': ('Delete this flight?', 'Padam penerbangan ini?'),
  'deleteFlightBody': (
    'Its minutes leave your statistics and streak.',
    'Minitnya akan dikeluarkan daripada statistik anda.',
  ),
  // Rooms
  'noRooms': ('Study with your group', 'Belajar bersama kumpulan'),
  'noRoomsBody': (
    'Open a Focus Room and share its code, or join one with a code.',
    'Buka Bilik Fokus dan kongsi kodnya, atau sertai dengan kod.',
  ),
  'createRoom': ('Open a room', 'Buka bilik'),
  'joinRoom': ('Join with a code', 'Sertai dengan kod'),
  'roomName': ('Room name', 'Nama bilik'),
  'roomCode': ('6-character code', 'Kod 6 aksara'),
  'needRoomName': ('Give the room a name', 'Beri nama bilik'),
  'needCode': ('The code has 6 characters', 'Kod mempunyai 6 aksara'),
  'roomPrivacy': (
    'Members see your name, avatar, streak, weekly minutes, and the subject you are studying.',
    'Ahli dapat melihat nama, avatar, hari berturut, minit mingguan dan subjek yang anda belajar.',
  ),
  'open': ('Open', 'Buka'),
  'join': ('Join', 'Sertai'),
  'share': ('Share', 'Kongsi'),
  'shareText': (
    'Join my FocusTime room "{name}" with the code {code}.',
    'Sertai bilik FocusTime saya "{name}" dengan kod {code}.',
  ),
  'codeFlying': ('Code {code}, {n} flying', 'Kod {code}, {n} terbang'),
  'nobodyFlying': (
    'Nobody is flying right now. Take off and you appear here.',
    'Tiada sesiapa sedang terbang. Berlepas dan anda muncul di sini.',
  ),
  'ranking': ('Most focused this week', 'Paling fokus minggu ini'),
  'rankingRight': ('Streak, minutes', 'Hari, minit'),
  'you': ('You', 'Anda'),
  'min': ('{n} min', '{n} min'),
  'removeMember': ('Remove {name}?', 'Keluarkan {name}?'),
  'remove': ('Remove', 'Keluarkan'),
  'leave': ('Leave room', 'Tinggalkan bilik'),
  'leaveAsk': ('Leave {name}?', 'Tinggalkan {name}?'),
  'closeRoom': ('Close room', 'Tutup bilik'),
  'closeAsk': ('Close {name} for everyone?', 'Tutup {name} untuk semua?'),
  'anotherRoom': ('Another room', 'Bilik lain'),
  // Settings
  'sFlights': ('Flights', 'Penerbangan'),
  'sFocus': ('Flight time (focus)', 'Masa terbang (fokus)'),
  'sShort': ('Layover (short break)', 'Transit (rehat pendek)'),
  'sLong': ('Long layover', 'Transit panjang'),
  'sEvery': ('Long layover after', 'Transit panjang selepas'),
  'sGoal': ('Daily goal', 'Sasaran harian'),
  'sAuto': ('Start layovers by themselves', 'Mula transit secara automatik'),
  'sAlerts': ('Alerts', 'Makluman'),
  'sVibrate': ('Vibration', 'Getaran'),
  'sNudge': (
    'Reminder if the goal is not reached',
    'Peringatan jika sasaran belum dicapai',
  ),
  'sNudgeAt': ('Reminder time', 'Masa peringatan'),
  'sYou': ('You', 'Anda'),
  'sHome': ('Home city', 'Bandar asal'),
  'sAvatar': ('Avatar', 'Avatar'),
  'sLang': ('Language', 'Bahasa'),
  'sTheme': ('Theme', 'Tema'),
  'sSystem': ('Same as phone', 'Ikut telefon'),
  'sLight': ('Light', 'Cerah'),
  'sDark': ('Dark', 'Gelap'),
  'sAccent': ('Accent colour', 'Warna aksen'),
  // Avatar
  'yourAvatar': ('Your avatar', 'Avatar anda'),
  'hairOrScarf': ('Hair or headscarf', 'Rambut atau tudung'),
  'hairColour': ('Hair colour', 'Warna rambut'),
  'scarfColour': ('Headscarf colour', 'Warna tudung'),
  'skin': ('Skin', 'Kulit'),
  'shirt': ('Shirt', 'Baju'),
  'saveAvatar': ('Save avatar', 'Simpan avatar'),
  'hScarf': ('Headscarf', 'Tudung'),
  'hBob': ('Bob', 'Bob'),
  'hShort': ('Short', 'Pendek'),
  'hSide': ('Side part', 'Belah tepi'),
  'hRound': ('Round', 'Bulat'),
  'colourN': ('Colour {n}', 'Warna {n}'),
  // Plus
  'firstClass': ('First class', 'Kelas pertama'),
  'plusPrice': (
    'FocusTime Plus, RM 4.90 a month',
    'FocusTime Plus, RM 4.90 sebulan',
  ),
  'free': ('Free', 'Percuma'),
  'pRooms': ('Focus Rooms', 'Bilik Fokus'),
  'pCsv': ('Export log as CSV', 'Eksport log sebagai CSV'),
  'pThemes': ('Accent colours', 'Warna aksen'),
  'pCore': ('Tickets and statistics', 'Tiket dan statistik'),
  'noLimit': ('No limit', 'Tiada had'),
  'yes': ('Yes', 'Ya'),
  'no': ('No', 'Tidak'),
  'plusDemo': (
    'This is a demo screen. No payment is taken.',
    'Ini skrin demo. Tiada bayaran dikenakan.',
  ),
  'tryPlus': ('Try First class', 'Cuba Kelas pertama'),
  'endPlus': ('Back to Economy', 'Kembali ke Ekonomi'),
  'stayEconomy': ('Stay in Economy', 'Kekal di Ekonomi'),
  'plusOn': ('First class is on', 'Kelas pertama aktif'),
  // Notifications
  'nLanded': ('Landed in {city}', 'Mendarat di {city}'),
  'nLandedBody': (
    'Focus session done. Time for a layover.',
    'Sesi fokus selesai. Masa untuk transit.',
  ),
  'nFlying': ('Flying to {city}', 'Terbang ke {city}'),
  'nLayoverBody': ('Break time', 'Masa rehat'),
  'nBreakOver': ('Layover is over', 'Transit tamat'),
  'nBreakOverBody': (
    'Ready to board the next flight?',
    'Sedia untuk penerbangan seterusnya?',
  ),
  'nNudge': ('Your goal is still open today', 'Sasaran hari ini belum dicapai'),
  'nNudgeBody': (
    'Reach {n} focus minutes to keep your streak.',
    'Capai {n} minit fokus untuk kekalkan hari berturut anda.',
  ),
  'nDue': ('Due tomorrow: {task}', 'Tarikh akhir esok: {task}'),
};

String tr(String lang, String key, [Map<String, String> args = const {}]) {
  final pair = _texts[key];
  assert(pair != null, 'Missing text: $key');
  var text = pair == null ? key : (lang == 'ms' ? pair.$2 : pair.$1);
  args.forEach((k, v) => text = text.replaceAll('{$k}', v));
  return text;
}

String cityName(String code) => cityOf(code).name;

extension Texts on BuildContext {
  String get lang => watch<Settings>().lang;
  String s(String key, [Map<String, String> args = const {}]) =>
      tr(watch<Settings>().lang, key, args);

  /// The same, for use inside a button's code (outside build).
  String sNow(String key, [Map<String, String> args = const {}]) =>
      tr(read<Settings>().lang, key, args);

  String date(DateTime d, [String pattern = 'EEE d MMM']) =>
      DateFormat(pattern, watch<Settings>().lang).format(d);
}
