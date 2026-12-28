import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/cities.dart';
import '../l10n.dart';
import '../models/stats.dart' as stats;
import '../state/app_data.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'log_screen.dart';

/// Stamps and statistics.
class PassportScreen extends StatelessWidget {
  const PassportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AppData>(), c = context.colors;
    final now = data.now();
    final got = stats.stamps(data.sessions);
    final cities = [
      ...destinations.where((d) => got.contains(d.code)),
      ...destinations.where((d) => !got.contains(d.code)),
    ];
    final week = stats.weekMinutes(data.sessions, now);
    final total = week.fold(0, (a, b) => a + b);
    final subjects = stats.minutesBySubject(data.sessions, now);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
        children: [
          PageTitle(
            context.s('passport'),
            action: QuietButton(
              height: 48,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LogScreen()),
              ),
              child: Text(context.s('log')),
            ),
          ),
          const SizedBox(height: 10),
          SectionTitle(
            context.s('stampsTitle'),
            right: context.s('ofCities', {
              'a': '${got.length}',
              'b': '${destinations.length}',
            }),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth / 4, d = (w - 16).clamp(48.0, 84.0);
              return Wrap(
                runSpacing: 10,
                children: [
                  for (final city in cities)
                    SizedBox(
                      width: w,
                      child: Semantics(
                        label:
                            '${city.name}${got.contains(city.code) ? '' : ', ${context.s('notVisited')}'}',
                        child: ExcludeSemantics(
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: got.contains(city.code)
                                        ? c.accent
                                        : c.dash,
                                    width: 2.5,
                                  ),
                                ),
                                child: CityCircle(
                                  city.code,
                                  size: d - 10,
                                  grey: !got.contains(city.code),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                city.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.type.bodySmall!.copyWith(
                                  fontSize: 13,
                                  color: got.contains(city.code)
                                      ? c.text
                                      : c.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          SectionTitle(
            context.s('weekMinutes'),
            right: total == 0 ? null : hours(total),
          ),
          if (total == 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.s('noWeek'),
                style: context.type.bodyMedium!.copyWith(color: c.muted),
              ),
            )
          else ...[
            const SizedBox(height: 6),
            SizedBox(height: 150, child: WeekChart(week, now)),
            const SizedBox(height: 18),
            SectionTitle(context.s('bySubject')),
            const SizedBox(height: 8),
            for (final (i, e) in subjects.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(
                        e.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: e.value / subjects.first.value,
                          minHeight: 10,
                          color: subjectColor(i, c.dark),
                          backgroundColor: c.control,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 68,
                      child: Text(hours(e.value), textAlign: TextAlign.end),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Focus minutes per day, Monday to Sunday.
class WeekChart extends StatelessWidget {
  final List<int> minutes;
  final DateTime now;
  const WeekChart(this.minutes, this.now, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final top = minutes.reduce((a, b) => a > b ? a : b);
    final days = [
      for (var i = 0; i < 7; i++)
        context.date(stats.addDays(stats.weekStart(now), i), 'EEE'),
    ];
    final small = context.type.bodySmall!.copyWith(fontSize: 13);
    return Semantics(
      label: [for (var i = 0; i < 7; i++) '${days[i]} ${minutes[i]}']
          .join(', '),
      child: ExcludeSemantics(
        child: BarChart(
          BarChartData(
            maxY: top * 1.22,
            alignment: BarChartAlignment.spaceAround,
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              topTitles: const AxisTitles(),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  getTitlesWidget: (x, meta) => Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      days[x.toInt()],
                      style: x.toInt() == now.weekday - 1
                          ? small.copyWith(
                              color: c.text,
                              fontWeight: FontWeight.w600,
                            )
                          : small,
                    ),
                  ),
                ),
              ),
            ),
            barTouchData: BarTouchData(
              enabled: false,
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => Colors.transparent,
                tooltipPadding: EdgeInsets.zero,
                tooltipMargin: 3,
                getTooltipItem: (g, _, rod, _) =>
                    BarTooltipItem('${minutes[g.x]}', small),
              ),
            ),
            barGroups: [
              for (var i = 0; i < 7; i++)
                BarChartGroupData(
                  x: i,
                  showingTooltipIndicators: minutes[i] > 0 ? [0] : [],
                  barRods: [
                    BarChartRodData(
                      toY: minutes[i] == 0 ? top * .02 : minutes[i].toDouble(),
                      width: 26,
                      color: minutes[i] == 0 ? c.control : c.accent,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(5),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
