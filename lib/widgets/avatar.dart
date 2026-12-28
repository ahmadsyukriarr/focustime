import 'package:material_ui/material_ui.dart';

import '../data/avatar_shapes.dart';
import '../models/models.dart';
import '../theme.dart';

const avatarStyles = ['scarf', 'bob', 'short', 'side', 'round'];
const hairColors = [
  Color(0xFF3E8C94),
  Color(0xFF2C2630),
  Color(0xFFB8553C),
  Color(0xFF8A5A78),
  Color(0xFFE8DCC3),
  Color(0xFF4F7F68),
];
const skinColors = [
  Color(0xFFF3D9BD),
  Color(0xFFE9C09A),
  Color(0xFFD9A47A),
  Color(0xFFC48A5E),
  Color(0xFFA8714A),
  Color(0xFF6F4630),
];
const shirtColors = [
  Color(0xFF2F5A80),
  Color(0xFFF5A623),
  Color(0xFFC25A3E),
  Color(0xFF4F8A68),
  Color(0xFF9A5F86),
  Color(0xFFE8DCC3),
];

/// Draws head and shoulders from the shapes in avatar_shapes.dart, using the
/// colours the user picked. The point (0, 0) is the base of the neck.
void paintBust(
  Canvas canvas,
  Avatar a,
  Offset neck,
  double scale, {
  bool night = false,
}) {
  Color grade(Color c) =>
      night ? Color.alphaBlend(const Color(0x33203060), c) : c;
  Color shade(Color c) => Color.lerp(c, const Color(0xFF2B2140), .28)!;
  final skin = skinColors[a.skin.clamp(0, 5)];
  final hair = hairColors[a.hair.clamp(0, 5)];
  final shirt = shirtColors[a.shirt.clamp(0, 5)];
  final byRole = [
    skin,
    shade(skin),
    hair,
    shade(hair),
    shirt,
    shade(shirt),
    Color.lerp(hair, Colors.white, .2)!,
  ];
  canvas.save();
  canvas.translate(neck.dx, neck.dy);
  canvas.scale(scale);
  for (final shape in avatarShapes[a.style] ?? avatarShapes['short']!) {
    final path = Path()..moveTo(shape[1], shape[2]);
    for (var i = 3; i < shape.length; i += 2) {
      path.lineTo(shape[i], shape[i + 1]);
    }
    canvas.drawPath(
      path..close(),
      Paint()..color = grade(byRole[shape[0].toInt()]),
    );
  }
  canvas.restore();
}

class _BustPainter extends CustomPainter {
  final Avatar avatar;
  final Offset neck; // as a fraction of the size
  final double scale; // as a fraction of the height
  final bool scenery, night;
  const _BustPainter(
    this.avatar,
    this.neck,
    this.scale,
    this.scenery,
    this.night,
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (scenery) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..color = night ? const Color(0xFF2B4478) : const Color(0xFF9FD4EA),
      );
      canvas.drawOval(
        Rect.fromLTWH(
          -size.width * .2,
          size.height * .7,
          size.width * 1.4,
          size.height * .8,
        ),
        Paint()
          ..color = night ? const Color(0xFF35523F) : const Color(0xFF8FB35A),
      );
    }
    paintBust(
      canvas,
      avatar,
      Offset(size.width * neck.dx, size.height * neck.dy),
      size.height * scale,
      night: night && !scenery,
    );
  }

  @override
  bool shouldRepaint(_BustPainter o) => o.avatar != avatar || o.night != night;
}

/// The round avatar in lists and settings.
class AvatarCircle extends StatelessWidget {
  final Avatar avatar;
  final double size;
  const AvatarCircle(this.avatar, {super.key, this.size = 36});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipOval(
      child: CustomPaint(
        size: Size.square(size),
        painter: _BustPainter(
          avatar,
          const Offset(.5, .68),
          .012,
          true,
          context.colors.dark,
        ),
      ),
    ),
  );
}

/// A room member flying their own small plane.
class Flyer extends StatelessWidget {
  final Avatar avatar;
  const Flyer(this.avatar, {super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: 110 / 84,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(context.art('fly_sky'), fit: BoxFit.cover),
          CustomPaint(
            painter: _BustPainter(
              avatar,
              const Offset(58 / 110, .5),
              .5 / 84,
              false,
              context.colors.dark,
            ),
          ),
          Image.asset(context.art('fly_plane'), fit: BoxFit.cover),
        ],
      ),
    ),
  );
}

/// The lounge picture, with up to two resting members in the armchairs.
class Lounge extends StatelessWidget {
  final List<Avatar> resting;
  const Lounge(this.resting, {super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, box) {
        final k = box.maxWidth / 600; // the drawing is 600 wide, 43 to 400 high
        return ClipRect(
          child: SizedBox(
            height: 357 * k,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(context.art('lounge'), fit: BoxFit.cover),
                ),
                for (final (i, x) in const [(0, 372.0), (1, 500.0)]) ...[
                  _seat(context, 'seat${i}_back', x, k),
                  if (i < resting.length)
                    Positioned(
                      left: (x - 70) * k,
                      top: (306 - 43 - 90) * k,
                      width: 140 * k,
                      height: 145 * k,
                      child: CustomPaint(
                        painter: _BustPainter(
                          resting[i],
                          const Offset(.5, 90 / 145),
                          1.35 / 145,
                          false,
                          context.colors.dark,
                        ),
                      ),
                    ),
                  _seat(context, 'seat${i}_front', x, k),
                ],
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget _seat(BuildContext context, String name, double x, double k) =>
      Positioned(
        left: (x - 70) * k,
        top: (368 - 96 - 43) * k,
        width: 140 * k,
        height: 126 * k,
        child: Image.asset(context.art(name)),
      );
}
