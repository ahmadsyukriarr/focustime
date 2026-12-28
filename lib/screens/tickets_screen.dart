import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n.dart';
import '../state/app_data.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ticket.dart';
import 'ticket_editor.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});
  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AppData>(), c = context.colors;
    final done = data.tasks.where((t) => t.done).toList().reversed;
    final shown = [
      if (_filter != 1) ...data.upcoming,
      if (_filter != 0) ...done,
    ];
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
        children: [
          PageTitle(context.s('tickets')),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, key) in const ['upcoming', 'done', 'all'].indexed)
                Semantics(
                  selected: _filter == i,
                  child: FilledButton(
                    onPressed: () => setState(() => _filter = i),
                    style: FilledButton.styleFrom(
                      backgroundColor: _filter == i ? c.text : c.card,
                      foregroundColor: _filter == i ? c.page : c.text,
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(
                        fontFamily: 'AlbertSans',
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    child: Text(context.s(key)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (shown.isEmpty)
            _filter == 1
                ? EmptyNote(
                    context.s('nothingLanded'),
                    context.s('nothingLandedBody'),
                  )
                : EmptyNote(context.s('noTickets'), context.s('noTicketsBody')),
          for (final t in shown) ...[
            SmallTicket(
              task: t,
              landed: data.landedFor(t),
              city: data.cityFor(t).code,
              late: data.isLate(t),
              onTap: () => openTicketEditor(context, task: t),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => openTicketEditor(context),
            child: Text(context.s('newTicket')),
          ),
        ],
      ),
    );
  }
}
