import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n.dart';
import '../models/models.dart';
import '../models/stats.dart' as stats;
import '../state/app_data.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'plus_screen.dart';
import 'ticket_editor.dart';

/// Every focus session, newest first. Tap one to write a note or delete it.
class LogScreen extends StatelessWidget {
  const LogScreen({super.key});

  Future<void> _export(BuildContext context) async {
    final data = context.read<AppData>();
    if (!data.profile!.plus) return openPlus(context);
    await attempt(
      context,
      () => SharePlus.instance.share(
        ShareParams(
          // The first character tells Excel that the file is UTF-8.
          files: [
            XFile.fromData(
              utf8.encode('\uFEFF${stats.toCsv(data.sessions)}'),
              mimeType: 'text/csv',
            ),
          ],
          fileNameOverrides: ['focustime-log.csv'],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, Session s) async {
    final data = context.read<AppData>();
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.colors.page,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: Text(c.s('note')),
              onTap: () => Navigator.pop(c, 'note'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(c.s('delete')),
              onTap: () => Navigator.pop(c, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (choice == 'note') {
      final note = await askText(
        context,
        title: s.taskTitle,
        label: context.sNow('note'),
        hint: context.sNow('noteHint'),
        initial: s.note,
        maxLength: 200,
        allowEmpty: true,
        yes: context.sNow('save'),
      );
      if (note != null) data.saveSession(s.withNote(note));
    } else if (choice == 'delete') {
      if (await confirm(
        context,
        context.sNow('deleteFlight'),
        body: context.sNow('deleteFlightBody'),
        yes: context.sNow('delete'),
      )) {
        data.deleteSession(s);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = context.watch<AppData>().sessions;
    // Turn the list into rows: a DateTime is a day heading, a Session a flight.
    final rows = <Object>[];
    for (final s in all) {
      final day = stats.dayOf(s.start);
      if (rows.isEmpty || stats.dayOf((rows.last as Session).start) != day) {
        rows.add(day);
      }
      rows.add(s);
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 8),
              child: PageTitle(
                context.s('log'),
                action: all.isEmpty
                    ? null
                    : QuietButton(
                        height: 48,
                        onPressed: () => _export(context),
                        child: Text(context.s('exportCsv')),
                      ),
              ),
            ),
            Expanded(
              child: all.isEmpty
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: EmptyNote(
                        context.s('noFlights'),
                        context.s('noFlightsBody'),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                      itemCount: rows.length,
                      itemBuilder: (context, i) => switch (rows[i]) {
                        final DateTime day => Padding(
                          padding: const EdgeInsets.only(top: 16, bottom: 8),
                          child: Text(
                            '${context.date(day, 'EEEE d MMMM')}, ${context.s('min', {'n': '${stats.minutesOn(all, day)}'})}',
                            style: context.type.bodySmall,
                          ),
                        ),
                        final Session s => _Row(s, () => _edit(context, s)),
                        _ => const SizedBox(),
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final Session s;
  final VoidCallback onTap;
  const _Row(this.s, this.onTap);
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.colors.line)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          CityCircle(s.to, size: 48, grey: !s.landed),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.taskTitle,
                  style: context.type.titleMedium!.copyWith(fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${s.to}, ${s.subject}, ${DateFormat.Hm().format(s.start)}',
                  style: context.type.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (s.note.isNotEmpty)
                  Text(
                    s.note,
                    style: context.type.bodySmall!.copyWith(
                      color: context.colors.text,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                context.s('min', {'n': '${s.minutes}'}),
                style: context.type.titleMedium!.copyWith(fontSize: 16),
              ),
              Text(
                context.s(s.landed ? 'landed' : 'diverted'),
                style: context.type.bodySmall,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
