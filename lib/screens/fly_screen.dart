import 'dart:math';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app.dart';
import '../data/cities.dart';
import '../l10n.dart';
import '../models/models.dart';
import '../state/app_data.dart';
import '../state/flight_timer.dart';
import '../state/settings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/flight_map.dart';
import '../widgets/ticket.dart';

/// The Fly tab shows a different screen for each phase of the timer.
class FlyScreen extends StatefulWidget {
  const FlyScreen({super.key});
  @override
  State<FlyScreen> createState() => _FlyScreenState();
}

class _FlyScreenState extends State<FlyScreen> {
  bool _takingOff = false;

  @override
  Widget build(BuildContext context) {
    final phase = context.select<FlightTimer, Phase>((t) => t.phase);
    if (phase == Phase.flying && _takingOff) {
      return TakeOff(onDone: () => setState(() => _takingOff = false));
    }
    return switch (phase) {
      Phase.idle => BoardingPass(
        onTakeOff: () {
          // Skip the animation if the phone is set to reduce motion.
          _takingOff = !MediaQuery.disableAnimationsOf(context);
        },
      ),
      Phase.flying => const InFlight(),
      Phase.landed => const Landed(),
      Phase.layover => const Layover(),
    };
  }
}

// ---------------------------------------------------------------- Boarding

class BoardingPass extends StatelessWidget {
  final VoidCallback onTakeOff;
  const BoardingPass({super.key, required this.onTakeOff});

  Future<void> _choose(BuildContext context) async {
    final data = context.read<AppData>(), tabs = context.read<Tabs>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.page,
      builder: (c) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(c).height * .75,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            for (final t in data.upcoming) ...[
              SmallTicket(
                task: t,
                landed: data.landedFor(t),
                city: data.cityFor(t).code,
                late: data.isLate(t),
                onTap: () {
                  tabs.board(ticket: t.id);
                  Navigator.pop(c);
                },
              ),
              const SizedBox(height: 10),
            ],
            QuietButton(
              onPressed: () {
                tabs.board(free: true);
                Navigator.pop(c);
              },
              child: TwoWords(c.s('freeFlight'), c.s('freeFlightBody')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _takeOff(BuildContext context, Task? task, City city) async {
    final data = context.read<AppData>(), timer = context.read<FlightTimer>();
    final title = task?.title ?? context.sNow('freeFlight');
    final subject = task?.subject ?? context.sNow('general');
    // Asked here, when the alert is about to be needed, so the reason is clear.
    // The flight starts either way.
    await data.notifier.askPermission();
    onTakeOff();
    timer.takeOff(
      taskId: task?.id,
      title: title,
      subject: subject,
      from: data.home.code,
      to: city.code,
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AppData>(),
        tabs = context.watch<Tabs>(),
        c = context.colors;
    final focus = context.watch<Settings>().focus;
    final open = data.upcoming;
    final task = tabs.freeFlight || open.isEmpty
        ? null
        : open.firstWhere(
            (t) => t.id == tabs.ticketId,
            orElse: () => open.first,
          );
    final city = data.cityFor(task), home = data.home;
    final landed = task == null ? 0 : data.landedFor(task);

    Widget place(City p, CrossAxisAlignment align) => Expanded(
      child: Column(
        crossAxisAlignment: align,
        children: [
          Text(
            p.code,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
          Text(
            p.name,
            style: context.type.bodySmall,
            textAlign: align == CrossAxisAlignment.end ? TextAlign.end : null,
          ),
        ],
      ),
    );

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PageTitle(context.s('ready')),
                      const SizedBox(height: 10),
                      ClipPath(
                        clipper: const TicketClipper(
                          stub: 86,
                          axis: Axis.vertical,
                          radius: 20,
                          notch: 11,
                        ),
                        child: ColoredBox(
                          color: c.card,
                          child: Column(
                            children: [
                              AspectRatio(
                                aspectRatio: 1.75,
                                child: Image.asset(
                                  context.art('${city.code.toLowerCase()}_w'),
                                  fit: BoxFit.cover,
                                  semanticLabel: city.name,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  14,
                                  24,
                                  16,
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        place(home, CrossAxisAlignment.start),
                                        Transform.rotate(
                                          angle: pi / 2,
                                          child: Icon(
                                            Icons.flight,
                                            color: c.accentText,
                                            size: 28,
                                          ),
                                        ),
                                        place(city, CrossAxisAlignment.end),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Fact(
                                            context.s('task'),
                                            task?.title ??
                                                context.s('freeFlight'),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Fact(
                                            context.s('subject'),
                                            task?.subject ??
                                                context.s('general'),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Fact(
                                            context.s('flightNo'),
                                            task == null
                                                ? context.s('min', {
                                                    'n': '$focus',
                                                  })
                                                : context.s('flightOf', {
                                                    'a': '${landed + 1}',
                                                    'b':
                                                        '${max(task.estimate, landed + 1)}',
                                                    'm': '$focus',
                                                  }),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Fact(
                                            context.s('dueShort'),
                                            task?.due == null
                                                ? context.s('noDue')
                                                : context.date(task!.due!),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const DashedLine(),
                              const SizedBox(
                                height: 84,
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 26,
                                    vertical: 17,
                                  ),
                                  child: Barcode(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton(
                          onPressed: () => _takeOff(context, task, city),
                          child: Text(context.s('takeOff')),
                        ),
                        TextButton(
                          onPressed: () => _choose(context),
                          child: Text(context.s('otherTicket')),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A short animation: the plane rolls along the runway and climbs away.
/// The timer is already running while it plays. Tap to skip it.
class TakeOff extends StatefulWidget {
  final VoidCallback onDone;
  const TakeOff({super.key, required this.onDone});
  @override
  State<TakeOff> createState() => _TakeOffState();
}

class _TakeOffState extends State<TakeOff> with SingleTickerProviderStateMixin {
  late final _move =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2300),
        )
        ..forward().whenComplete(() {
          if (mounted) widget.onDone();
        });

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: widget.onDone,
    child: LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight, plane = w * .78;
        return Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                context.art('runway'),
                fit: BoxFit.cover,
                alignment: const Alignment(-.2, 1),
              ),
            ),
            AnimatedBuilder(
              animation: _move,
              builder: (context, child) {
                final t = _move.value;
                final roll = Curves.easeInQuad.transform(t);
                final climb = Curves.easeInQuad.transform(
                  ((t - .42) / .58).clamp(0, 1),
                );
                return Positioned(
                  left: w * .04 + roll * w * 1.05,
                  top: h * .6 - climb * h * .55,
                  width: plane,
                  child: Transform.rotate(
                    angle:
                        -.32 *
                        Curves.easeOut.transform(((t - .4) / .35).clamp(0, 1)),
                    child: child,
                  ),
                );
              },
              child: Image.asset(context.art('plane')),
            ),
          ],
        );
      },
    ),
  );
}

// --------------------------------------------------------------- In flight

/// The time left. Each digit has its own fixed width, so the numbers do not
/// jump sideways every second.
class BigTime extends StatelessWidget {
  final Duration left;
  final double size;
  const BigTime(this.left, {super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    final seconds = (left.inMilliseconds / 1000).ceil();
    final text =
        '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: FittedBox(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final ch in text.split(''))
                SizedBox(
                  width: size * (ch == ':' ? .28 : .6),
                  child: Text(
                    ch,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: size,
                      height: 1.1,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class InFlight extends StatefulWidget {
  const InFlight({super.key});
  @override
  State<InFlight> createState() => _InFlightState();
}

class _InFlightState extends State<InFlight> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _divert() async {
    final timer = context.read<FlightTimer>();
    final n = (timer.total - timer.left).inMinutes;
    if (await confirm(
      context,
      context.sNow('divertAsk'),
      body: n < 1
          ? context.sNow('divertShort')
          : context.sNow('divertBody', {'n': '$n'}),
      yes: context.sNow('stop'),
      no: context.sNow('keepFlying'),
    )) {
      timer.divert();
    }
  }

  @override
  Widget build(BuildContext context) {
    final timer = context.watch<FlightTimer>(), c = context.colors;
    final from = cityOf(timer.from), to = cityOf(timer.to);
    final km = distanceKm(from, to);
    // Rounded to 10 km, so the last digits do not flicker.
    String distance(double part) =>
        '${NumberFormat.decimalPattern().format((km * part / 10).round() * 10)} km';
    final top = MediaQuery.paddingOf(context).top;

    final header = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          timer.onHold
              ? '${timer.subject}, ${context.s('onHold')}'
              : timer.subject,
          style: context.type.bodyMedium!.copyWith(
            color: timer.onHold ? c.accentText : c.muted,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          timer.taskTitle,
          style: context.type.titleMedium!.copyWith(fontSize: 18),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        BigTime(timer.left),
      ],
    );

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  FlightMap(
                    from: from,
                    to: to,
                    progress: timer.progress,
                    clear: EdgeInsets.only(top: top + 150),
                  ),
                  ColoredBox(
                    color: c.page,
                    child: Padding(
                      padding: EdgeInsets.only(top: top + 156, bottom: 14),
                      child: Center(child: CabinWindow(moving: timer.running)),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 20,
                right: 20,
                top: top + 8,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                    decoration: BoxDecoration(
                      color: _page == 0 ? c.card : c.page,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: header,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: c.panel,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final (i, key) in const [
                    'mapView',
                    'windowView',
                  ].indexed)
                    Semantics(
                      selected: _page == i,
                      child: IconButton(
                        onPressed: () => _pages.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        ),
                        tooltip: context.s(key),
                        icon: Icon(
                          Icons.circle,
                          size: 9,
                          color: _page == i ? c.accentText : c.dash,
                        ),
                      ),
                    ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Fact(context.s('flown'), distance(timer.progress)),
                  Fact(context.s('toGo'), distance(1 - timer.progress)),
                  Fact(
                    context.s('landsAt'),
                    timer.endsAt == null
                        ? '--:--'
                        : DateFormat.Hm().format(timer.endsAt!),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: timer.onHold ? timer.resume : timer.hold,
                      child: timer.onHold
                          ? TwoWords(context.s('resume'), context.s('carryOn'))
                          : TwoWords(context.s('hold'), context.s('pause')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: QuietButton(
                      onPressed: _divert,
                      color: c.control,
                      child: TwoWords(context.s('divert'), context.s('stop')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The view from the cabin, with clouds drifting past. They stop on hold and
/// when the phone is set to reduce motion.
class CabinWindow extends StatefulWidget {
  final bool moving;
  const CabinWindow({super.key, required this.moving});
  @override
  State<CabinWindow> createState() => _CabinWindowState();
}

class _CabinWindowState extends State<CabinWindow>
    with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );

  // Height in the window, size, speed (whole laps) and starting point.
  static const _clouds = [
    (.08, .34, 1, .1),
    (.2, .5, 2, .55),
    (.33, .28, 1, .8),
    (.44, .62, 3, .3),
  ];

  void _update() {
    final go = widget.moving && !MediaQuery.disableAnimationsOf(context);
    if (go && !_drift.isAnimating) _drift.repeat();
    if (!go) _drift.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(CabinWindow old) {
    super.didUpdateWidget(old);
    _update();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.s('windowView'),
    image: true,
    child: AspectRatio(
      aspectRatio: .66,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          BoxDecoration ring(Color color, double r) => BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(w * r),
          );
          return Container(
            decoration: ring(context.colors.control, .46),
            padding: EdgeInsets.all(w * .035),
            child: Container(
              decoration: ring(context.colors.dash, .42),
              padding: EdgeInsets.symmetric(
                horizontal: w * .06,
                vertical: w * .1,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(w * .36),
                child: LayoutBuilder(
                  builder: (context, inner) {
                    final iw = inner.maxWidth, ih = inner.maxHeight;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(context.art('window'), fit: BoxFit.cover),
                        for (final (y, size, laps, start) in _clouds)
                          AnimatedBuilder(
                            animation: _drift,
                            builder: (context, child) {
                              final t = (start + _drift.value * laps) % 1;
                              return Positioned(
                                left: iw * (1 - t * (1 + size)),
                                top: ih * y,
                                width: iw * size,
                                child: child!,
                              );
                            },
                            child: Image.asset(context.art('cloud')),
                          ),
                        Image.asset(context.art('wing'), fit: BoxFit.cover),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

// ------------------------------------------------------ Landed and layover

/// Picture of the city with a title on it, used after landing.
class _CityTop extends StatelessWidget {
  final String city, title, body;
  const _CityTop({required this.city, required this.title, required this.body});
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: ExcludeSemantics(
          child: Image.asset(
            context.art('${city.toLowerCase()}_t'),
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
        ),
      ),
      SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.type.headlineMedium!.copyWith(
                  color: context.onArt,
                ),
              ),
              Text(
                body,
                style: context.type.bodyLarge!.copyWith(
                  fontWeight: FontWeight.w500,
                  color: context.onArt,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class Landed extends StatefulWidget {
  const Landed({super.key});
  @override
  State<Landed> createState() => _LandedState();
}

class _LandedState extends State<Landed> with SingleTickerProviderStateMixin {
  late final _play = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _play.value = 1;
    } else if (_play.value == 0) {
      _play.forward();
    }
  }

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timer = context.watch<FlightTimer>(),
        data = context.watch<AppData>(),
        c = context.colors;
    final goal = context.watch<Settings>().goal;
    final rest = goal - data.minutesToday;
    // First the stub tears off, then the stamp comes down.
    final tear = CurvedAnimation(
      parent: _play,
      curve: const Interval(.15, .6, curve: Curves.easeOutBack),
    );
    final stamp = CurvedAnimation(
      parent: _play,
      curve: const Interval(.6, 1, curve: Curves.easeInCubic),
    );

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: box.maxHeight - 210,
                  child: _CityTop(
                    city: timer.to,
                    title: context.s('landedIn', {'city': cityName(timer.to)}),
                    body: context.s('minutesOn', {
                      'n': '${timer.planned}',
                      'task': timer.taskTitle,
                    }),
                  ),
                ),
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        constraints: const BoxConstraints(minHeight: 158),
                        padding: const EdgeInsets.fromLTRB(22, 16, 14, 16),
                        decoration: BoxDecoration(
                          color: c.card,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.s('aTicket', {
                                      'a': timer.from,
                                      'b': timer.to,
                                    }),
                                    style: context.type.titleMedium!.copyWith(
                                      fontSize: 20,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    rest > 0
                                        ? context.s('moreToGoal', {
                                            'n': '$rest',
                                          })
                                        : context.s('goalReached'),
                                    style: context.type.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            AnimatedBuilder(
                              animation: stamp,
                              builder: (context, child) => Opacity(
                                opacity: (stamp.value * 2).clamp(0, 1),
                                child: Transform.rotate(
                                  angle: -.14,
                                  child: Transform.scale(
                                    scale: 2 - stamp.value,
                                    child: child,
                                  ),
                                ),
                              ),
                              child: DateStamp(
                                timer.to,
                                timer.startedAt ?? data.now(),
                                size: 122,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AnimatedBuilder(
                        animation: tear,
                        builder: (context, child) => Transform.translate(
                          offset: Offset(0, 14 * tear.value),
                          child: Transform.rotate(
                            angle: -.06 * tear.value,
                            child: child,
                          ),
                        ),
                        child: ClipPath(
                          clipper: _TornEdge(),
                          child: Container(
                            color: c.card,
                            height: 92,
                            padding: const EdgeInsets.fromLTRB(26, 22, 26, 18),
                            child: const Barcode(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                onPressed: timer.startLayover,
                child: Text(
                  context.s('startLayover', {'n': '${timer.breakMinutes}'}),
                ),
              ),
              const SizedBox(height: 10),
              QuietButton(
                onPressed: timer.skipLayover,
                child: Text(context.s('skipLayover')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TornEdge extends CustomClipper<Path> {
  @override
  Path getClip(Size s) {
    final p = Path()..moveTo(0, 6);
    for (var i = 1; i <= 24; i++) {
      p.lineTo(s.width * i / 24, i.isOdd ? 0 : 6);
    }
    p
      ..lineTo(s.width, s.height - 20)
      ..quadraticBezierTo(s.width, s.height, s.width - 20, s.height)
      ..lineTo(20, s.height)
      ..quadraticBezierTo(0, s.height, 0, s.height - 20)
      ..close();
    return p;
  }

  @override
  bool shouldReclip(_) => false;
}

/// A passport stamp with the date on it.
class DateStamp extends StatelessWidget {
  final String city;
  final DateTime date;
  final double size;
  const DateStamp(this.city, this.date, {super.key, required this.size});
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: size,
      height: size + 8,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.card,
              border: Border.all(color: c.accent, width: 4),
            ),
            child: CityCircle(city, size: size - 18),
          ),
          Positioned(
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: c.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                context.date(date, 'd MMM'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.onAccent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class Layover extends StatelessWidget {
  const Layover({super.key});
  @override
  Widget build(BuildContext context) {
    final timer = context.watch<FlightTimer>(), c = context.colors;
    return Column(
      children: [
        Expanded(
          child: SizedBox(
            width: double.infinity,
            child: _CityTop(
              city: timer.to,
              title: context.s('layover'),
              body: context.s('layoverBody', {'city': cityName(timer.to)}),
            ),
          ),
        ),
        Container(
          width: double.infinity,
          color: c.page,
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: BigTime(timer.left, size: 80)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: timer.progress,
                  minHeight: 10,
                  color: c.accent,
                  backgroundColor: c.control,
                ),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: timer.onHold ? timer.resume : timer.hold,
                child: timer.onHold
                    ? TwoWords(context.s('resume'), context.s('carryOn'))
                    : TwoWords(context.s('hold'), context.s('pause')),
              ),
              const SizedBox(height: 10),
              QuietButton(
                onPressed: timer.skipLayover,
                child: Text(context.s('skipLayover')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
