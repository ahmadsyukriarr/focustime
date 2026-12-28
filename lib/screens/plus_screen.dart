import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n.dart';
import '../state/app_data.dart';
import '../state/settings.dart';
import '../theme.dart';

Future<void> openPlus(BuildContext context) => Navigator.push(
  context,
  MaterialPageRoute(builder: (_) => const PlusScreen()),
);

/// The mock upgrade. It switches the extras on and off without any payment.
class PlusScreen extends StatelessWidget {
  const PlusScreen({super.key});

  void _switch(BuildContext context, bool on) {
    final data = context.read<AppData>(),
        messenger = ScaffoldMessenger.of(context);
    data.saveProfile(data.profile!.copyWith(plus: on));
    if (on) {
      messenger.showSnackBar(SnackBar(content: Text(context.sNow('plusOn'))));
    } else {
      context.read<Settings>().accent = 0;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final on = context.watch<AppData>().profile?.plus ?? false;
    Widget row(String name, String free, String plus, {bool head = false}) {
      final strong = context.type.bodyLarge!.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: head ? 15 : 16,
      );
      return Container(
        constraints: BoxConstraints(minHeight: head ? 36 : 52),
        decoration: BoxDecoration(
          border: head
              ? null
              : Border(top: BorderSide(color: context.colors.line)),
        ),
        child: Row(
          children: [
            Expanded(child: Text(name, style: context.type.bodyLarge)),
            SizedBox(
              width: 72,
              child: Text(
                free,
                textAlign: TextAlign.center,
                style: head
                    ? strong
                    : context.type.bodyLarge!.copyWith(
                        color: context.colors.muted,
                      ),
              ),
            ),
            SizedBox(
              width: 96,
              child: Text(plus, textAlign: TextAlign.center, style: strong),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          AspectRatio(
            aspectRatio: 1.25,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  child: Image.asset(
                    context.art('nrt_t'),
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -.6),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 24, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          icon: Icon(Icons.arrow_back, color: context.onArt),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.s('firstClass'),
                                style: context.type.headlineMedium!.copyWith(
                                  fontSize: 34,
                                  color: context.onArt,
                                ),
                              ),
                              Text(
                                context.s('plusPrice'),
                                style: context.type.bodyLarge!.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: context.onArt,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                row('', context.s('free'), context.s('firstClass'), head: true),
                row(context.s('pRooms'), '1', context.s('noLimit')),
                row(context.s('pCsv'), context.s('no'), context.s('yes')),
                row(context.s('pThemes'), '1', '${accents.length}'),
                row(context.s('pCore'), context.s('yes'), context.s('yes')),
                const SizedBox(height: 22),
                Text(
                  context.s('plusDemo'),
                  textAlign: TextAlign.center,
                  style: context.type.bodyMedium!.copyWith(
                    color: context.colors.muted,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () => _switch(context, !on),
                  child: Text(context.s(on ? 'endPlus' : 'tryPlus')),
                ),
                if (!on)
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(context.s('stayEconomy')),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
