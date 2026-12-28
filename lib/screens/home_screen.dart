import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app.dart';
import '../l10n.dart';
import '../state/app_data.dart';
import '../state/settings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ticket.dart';
import 'settings_screen.dart';
import 'ticket_editor.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AppData>();
    final goal = context.watch<Settings>().goal;
    final c = context.colors;
    final minutes = data.minutesToday, next = data.upcoming.take(2).toList();

    Widget stat(String value, String label) => Flexible(
      child: Padding(
        padding: const EdgeInsets.only(left: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w500,
                height: 1.25,
              ),
            ),
            Text(label, style: context.type.bodySmall),
          ],
        ),
      ),
    );

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        AspectRatio(
          aspectRatio: 468 / 350,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                child: Image.asset(
                  context.art('home'),
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 6, 18, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.s('today'),
                              style: context.type.headlineMedium!.copyWith(
                                color: context.onArt,
                              ),
                            ),
                            Text(
                              context.date(data.now(), 'EEEE d MMMM'),
                              style: context.type.bodyMedium!.copyWith(
                                fontWeight: FontWeight.w500,
                                color: context.onArt,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filled(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        ),
                        tooltip: context.s('settings'),
                        style: IconButton.styleFrom(
                          backgroundColor: c.card,
                          foregroundColor: c.text,
                          minimumSize: const Size.square(48),
                        ),
                        icon: const Icon(Icons.tune),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Semantics(
                    label: '$minutes ${context.s('ofMin', {'n': '$goal'})}',
                    child: ExcludeSemantics(
                      child: SizedBox.square(
                        dimension: 98,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(5),
                              child: CircularProgressIndicator(
                                value: (minutes / goal).clamp(0, 1),
                                strokeWidth: 9,
                                strokeCap: StrokeCap.round,
                                color: c.accent,
                                backgroundColor: c.control,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(15),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '$minutes',
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w500,
                                        height: 1.1,
                                      ),
                                    ),
                                    Text(
                                      context.s('ofMin', {'n': '$goal'}),
                                      style: context.type.bodySmall!.copyWith(
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  stat(
                    context.s(data.streak == 1 ? 'streakDay' : 'streakDays', {
                      'n': '${data.streak}',
                    }),
                    context.s('goalStreak'),
                  ),
                  stat(
                    context.s(data.flightsToday == 1 ? 'nFlight' : 'nFlights', {
                      'n': '${data.flightsToday}',
                    }),
                    context.s('landedToday'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (next.isEmpty)
                EmptyNote(
                  context.s('noTickets'),
                  context.s('noTicketsBody'),
                  picture: false,
                  action: QuietButton(
                    onPressed: () => openTicketEditor(context),
                    child: Text(context.s('newTicket')),
                  ),
                )
              else ...[
                SectionTitle(context.s('nextDepartures')),
                const SizedBox(height: 10),
                for (final t in next) ...[
                  SmallTicket(
                    task: t,
                    landed: data.landedFor(t),
                    city: data.cityFor(t).code,
                    late: data.isLate(t),
                    onTap: () => context.read<Tabs>().board(ticket: t.id),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
              const SizedBox(height: 6),
              FilledButton(
                onPressed: () => context.read<Tabs>().board(),
                child: Text(context.s('boardNext')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
