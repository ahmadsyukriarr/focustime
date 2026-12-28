import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/cities.dart';
import '../l10n.dart';
import '../state/app_data.dart';
import '../state/settings.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'avatar_screen.dart';
import 'plus_screen.dart';
import 'ticket_editor.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Shows a list of choices and returns the one that was picked.
  Future<T?> _pick<T>(
    BuildContext context,
    String title,
    Map<T, String> options,
    T current,
  ) => showDialog<T>(
    context: context,
    builder: (c) => SimpleDialog(
      title: Text(title, style: c.type.titleMedium!.copyWith(fontSize: 20)),
      children: [
        for (final e in options.entries)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c, e.key),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: Row(
              children: [
                Expanded(child: Text(e.value, style: c.type.bodyLarge)),
                if (e.key == current)
                  Icon(Icons.check, color: c.colors.accentText),
              ],
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Settings>(),
        data = context.watch<AppData>(),
        c = context.colors;
    final profile = data.profile;
    if (profile == null) return const Scaffold();

    Widget head(String key) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Text(context.s(key), style: context.type.bodySmall),
    );
    Widget row(String label, Widget right, {VoidCallback? onTap}) => InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: context.type.bodyLarge)),
            const SizedBox(width: 10),
            right,
          ],
        ),
      ),
    );
    Widget value(String text) => Text(
      text,
      style: context.type.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
    );
    Widget minutes(
      String key,
      int now,
      int min,
      int max,
      int step,
      ValueChanged<int> set,
    ) => row(
      context.s(key),
      Stepper2(
        value: now,
        min: min,
        max: max,
        step: step,
        text: context.s('min', {'n': '$now'}),
        onChanged: set,
      ),
    );
    // One minute at a time below 5, so that a 1-minute demo is possible.
    void setFocus(int v) => s.focus = v > s.focus
        ? (s.focus < 5 ? s.focus + 1 : s.focus + 5)
        : (s.focus <= 5 ? s.focus - 1 : s.focus - 5);
    void setShort(int v) => s.shortBreak = v;

    final themes = {
      ThemeMode.system: context.s('sSystem'),
      ThemeMode.light: context.s('sLight'),
      ThemeMode.dark: context.s('sDark'),
    };
    final time = TimeOfDay(hour: s.nudgeAt ~/ 60, minute: s.nudgeAt % 60);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 32),
          children: [
            PageTitle(context.s('settings')),
            head('sFlights'),
            minutes('sFocus', s.focus, 1, 120, 1, setFocus),
            minutes('sShort', s.shortBreak, 1, 30, 1, setShort),
            minutes('sLong', s.longBreak, 5, 60, 5, (v) => s.longBreak = v),
            row(
              context.s('sEvery'),
              Stepper2(
                value: s.longEvery,
                min: 2,
                max: 8,
                text: context.s('nFlights', {'n': '${s.longEvery}'}),
                onChanged: (v) => s.longEvery = v,
              ),
            ),
            minutes('sGoal', s.goal, 25, 480, 25, (v) => s.goal = v),
            row(
              context.s('sAuto'),
              Switch(value: s.autoBreak, onChanged: (v) => s.autoBreak = v),
              onTap: () => s.autoBreak = !s.autoBreak,
            ),
            head('sAlerts'),
            row(
              context.s('sVibrate'),
              Switch(value: s.vibrate, onChanged: (v) => s.vibrate = v),
              onTap: () => s.vibrate = !s.vibrate,
            ),
            row(
              context.s('sNudge'),
              Switch(value: s.nudge, onChanged: (v) => s.nudge = v),
              onTap: () => s.nudge = !s.nudge,
            ),
            if (s.nudge)
              row(
                context.s('sNudgeAt'),
                value(time.format(context)),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: time,
                  );
                  if (t != null) s.nudgeAt = t.hour * 60 + t.minute;
                },
              ),
            head('sYou'),
            row(
              context.s('sHome'),
              value('${data.home.code}, ${data.home.name}'),
              onTap: () async {
                final code = await _pick(context, context.sNow('sHome'), {
                  for (final h in homeCities) h.code: '${h.code}, ${h.name}',
                }, data.home.code);
                if (code != null) {
                  data.saveProfile(data.profile!.copyWith(home: code));
                }
              },
            ),
            row(
              context.s('sAvatar'),
              AvatarCircle(profile.avatar, size: 40),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AvatarScreen()),
              ),
            ),
            row(
              context.s('sLang'),
              value(s.lang == 'ms' ? 'Bahasa Melayu' : 'English'),
              onTap: () async {
                final l = await _pick(context, context.sNow('sLang'), {
                  'en': 'English',
                  'ms': 'Bahasa Melayu',
                }, s.lang);
                if (l != null) s.lang = l;
              },
            ),
            row(
              context.s('sTheme'),
              value(themes[s.theme]!),
              onTap: () async {
                final t = await _pick(
                  context,
                  context.sNow('sTheme'),
                  themes,
                  s.theme,
                );
                if (t != null) s.theme = t;
              },
            ),
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              ),
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.s('sAccent'), style: context.type.bodyLarge),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final (i, a) in accents.indexed)
                        // Extra colours belong to the Plus tier.
                        Swatch(
                          a.$1,
                          i,
                          s.accent == i,
                          () => i == 0 || profile.plus
                              ? s.accent = i
                              : openPlus(context),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            QuietButton(
              onPressed: () => openPlus(context),
              child: const Text('FocusTime Plus'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () async {
                final nav = Navigator.of(context);
                if (await confirm(
                  context,
                  context.sNow('logOutAsk'),
                  yes: context.sNow('logOut'),
                )) {
                  nav.popUntil((r) => r.isFirst);
                  await data.auth.logOut();
                }
              },
              child: Text(context.s('logOut')),
            ),
            Text(
              profile.email,
              textAlign: TextAlign.center,
              style: context.type.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
