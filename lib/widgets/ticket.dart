import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../models/models.dart';
import '../theme.dart';
import 'common.dart';

/// A task in a list, drawn as a small ticket.
class SmallTicket extends StatelessWidget {
  final Task task;
  final int landed;
  final String city;
  final bool late;
  final VoidCallback onTap;
  const SmallTicket({
    super.key,
    required this.task,
    required this.landed,
    required this.city,
    required this.late,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final due = task.due == null
        ? null
        : context.date(task.due!, late ? 'd MMM' : 'EEE d MMM');
    final status = task.done
        ? context.s('finished')
        : due == null
        ? context.s('noDue')
        : context.s(late ? 'late' : 'due', {'d': due});
    return ClipPath(
      clipper: const TicketClipper(stub: 74),
      child: Material(
        color: c.card,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: CityCircle(city, size: 72, grey: task.done),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.subject,
                          style: context.type.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          task.title,
                          style: context.type.titleMedium!.copyWith(
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          status,
                          style: context.type.bodySmall!.copyWith(
                            color: late ? c.accentText : null,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const DashedLine(axis: Axis.vertical),
                SizedBox(
                  width: 73,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$landed/${task.estimate}',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(context.s('flights'), style: context.type.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
