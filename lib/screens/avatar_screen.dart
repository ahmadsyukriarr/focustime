import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n.dart';
import '../state/app_data.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';

class AvatarScreen extends StatefulWidget {
  const AvatarScreen({super.key});
  @override
  State<AvatarScreen> createState() => _AvatarScreenState();
}

class _AvatarScreenState extends State<AvatarScreen> {
  late var _a = context.read<AppData>().profile!.avatar;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget label(String key) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        context.s(key),
        style: context.type.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
      ),
    );
    const names = ['hScarf', 'hBob', 'hShort', 'hSide', 'hRound'];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
          children: [
            PageTitle(context.s('yourAvatar')),
            const SizedBox(height: 6),
            Center(child: AvatarCircle(_a, size: 160)),
            label('hairOrScarf'),
            Row(
              children: [
                for (final (i, style) in avatarStyles.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: _a.style == style,
                      label: context.s(names[i]),
                      child: InkWell(
                        onTap: () =>
                            setState(() => _a = _a.copyWith(style: style)),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 64,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _a.style == style ? c.accentText : c.card,
                              width: 3,
                            ),
                          ),
                          child: AvatarCircle(
                            _a.copyWith(style: style),
                            size: 46,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            label(_a.style == 'scarf' ? 'scarfColour' : 'hairColour'),
            _Swatches(
              hairColors,
              _a.hair,
              (i) => setState(() => _a = _a.copyWith(hair: i)),
            ),
            label('skin'),
            _Swatches(
              skinColors,
              _a.skin,
              (i) => setState(() => _a = _a.copyWith(skin: i)),
            ),
            label('shirt'),
            _Swatches(
              shirtColors,
              _a.shirt,
              (i) => setState(() => _a = _a.copyWith(shirt: i)),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: () {
                final data = context.read<AppData>();
                data.saveProfile(data.profile!.copyWith(avatar: _a));
                Navigator.pop(context);
              },
              child: Text(context.s('saveAvatar')),
            ),
          ],
        ),
      ),
    );
  }
}

class _Swatches extends StatelessWidget {
  final List<Color> colors;
  final int selected;
  final ValueChanged<int> onPick;
  const _Swatches(this.colors, this.selected, this.onPick);
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      for (final (i, color) in colors.indexed)
        Swatch(color, i, selected == i, () => onPick(i)),
    ],
  );
}

/// A round colour button.
class Swatch extends StatelessWidget {
  final Color color;
  final int index;
  final bool on;
  final VoidCallback onTap;
  const Swatch(this.color, this.index, this.on, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: on,
    label: context.s('colourN', {'n': '${index + 1}'}),
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 48,
        height: 48,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: on ? context.colors.accentText : Colors.transparent,
            width: 3,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: context.colors.dash),
          ),
        ),
      ),
    ),
  );
}
