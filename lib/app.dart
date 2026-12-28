import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'l10n.dart';
import 'screens/departures_screen.dart';
import 'screens/fly_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/passport_screen.dart';
import 'screens/tickets_screen.dart';
import 'state/app_data.dart';
import 'state/flight_timer.dart';
import 'state/settings.dart';
import 'theme.dart';

class FocusTimeApp extends StatelessWidget {
  final Settings settings;
  final FlightTimer timer;
  final AppData data;
  const FocusTimeApp({
    super.key,
    required this.settings,
    required this.timer,
    required this.data,
  });

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: timer),
      ChangeNotifierProvider.value(value: data),
      ChangeNotifierProvider(create: (_) => Tabs()),
    ],
    child: Builder(
      builder: (context) {
        final s = context.watch<Settings>();
        return MaterialApp(
          title: 'FocusTime',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(false, s.accent),
          darkTheme: buildTheme(true, s.accent),
          themeMode: s.theme,
          locale: Locale(s.lang),
          supportedLocales: const [Locale('en'), Locale('ms')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Gate(),
        );
      },
    ),
  );
}

/// Which of the five tabs is open, and which ticket is chosen for the next
/// flight. Any screen can change it.
class Tabs extends ChangeNotifier {
  int index = 0;
  String? ticketId; // null: the app picks the next one
  bool freeFlight = false;

  void open(int i) {
    index = i;
    notifyListeners();
  }

  void board({String? ticket, bool free = false}) {
    ticketId = ticket;
    freeFlight = free;
    open(2);
  }
}

/// Shows the log in screen, or the app when someone is signed in.
class Gate extends StatelessWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext context) {
    final data = context.watch<AppData>();
    if (data.uid == null && !data.loading) return const LoginScreen();
    if (data.loading) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: context.colors.accent),
        ),
      );
    }
    return const Shell();
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // A flight may still be running from before the app was closed.
    if (context.read<FlightTimer>().active) context.read<Tabs>().index = 2;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back to the app: catch up on anything that ended meanwhile.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    context.read<FlightTimer>().tick();
    context.read<AppData>().planNudges();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = context.watch<Tabs>();
    return PopScope(
      canPop: tabs.index == 0, // Back returns to Home before leaving the app
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) tabs.open(0);
      },
      child: Scaffold(
        body: switch (tabs.index) {
          0 => const HomeScreen(),
          1 => const TicketsScreen(),
          2 => const FlyScreen(),
          3 => const PassportScreen(),
          _ => const DeparturesScreen(),
        },
        bottomNavigationBar: _TabBar(tabs),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  final Tabs tabs;
  const _TabBar(this.tabs);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final items = [
      (Icons.home_outlined, 'home'),
      (Icons.confirmation_number_outlined, 'tickets'),
      (Icons.flight, 'fly'),
      (Icons.badge_outlined, 'passport'),
      (Icons.groups_outlined, 'departures'),
    ];
    return Material(
      color: c.panel,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final (i, (icon, key)) in items.indexed)
              Expanded(
                child: Semantics(
                  selected: tabs.index == i,
                  button: true,
                  child: InkWell(
                    onTap: () => tabs.open(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icon,
                            size: 25,
                            color: tabs.index == i ? c.accentText : c.muted,
                          ),
                          const SizedBox(height: 3),
                          FittedBox(
                            child: Text(
                              context.s(key),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: tabs.index == i ? c.accentText : c.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
