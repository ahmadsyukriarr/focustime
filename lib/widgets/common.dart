import 'package:material_ui/material_ui.dart';

import '../data/repositories.dart';
import '../l10n.dart';
import '../theme.dart';

/// A city's picture in a circle. Grey when it has not been visited.
class CityCircle extends StatelessWidget {
  final String code;
  final double size;
  final bool grey;
  const CityCircle(this.code, {super.key, this.size = 76, this.grey = false});

  @override
  Widget build(BuildContext context) {
    Widget image = Image.asset(
      context.art('${code.toLowerCase()}_c'),
      width: size,
      height: size,
      semanticLabel: cityName(code),
    );
    if (grey) {
      image = Opacity(
        opacity: .45,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            .3, .59, .11, 0, 0, .3, .59, .11, 0, 0, //
            .3, .59, .11, 0, 0, 0, 0, 0, 1, 0,
          ]),
          child: image,
        ),
      );
    }
    return image;
  }
}

/// Cuts two half circles out of a ticket where the stub tears off.
class TicketClipper extends CustomClipper<Path> {
  /// Distance of the tear line from the right (horizontal) or bottom edge.
  final double stub, radius, notch;
  final Axis axis;
  const TicketClipper({
    required this.stub,
    this.axis = Axis.horizontal,
    this.radius = 16,
    this.notch = 9,
  });

  @override
  Path getClip(Size s) {
    final card = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(radius)),
      );
    final (a, b) = axis == Axis.horizontal
        ? (Offset(s.width - stub, 0), Offset(s.width - stub, s.height))
        : (Offset(0, s.height - stub), Offset(s.width, s.height - stub));
    final holes = Path()
      ..addOval(Rect.fromCircle(center: a, radius: notch))
      ..addOval(Rect.fromCircle(center: b, radius: notch));
    return Path.combine(PathOperation.difference, card, holes);
  }

  @override
  bool shouldReclip(TicketClipper o) => o.stub != stub;
}

/// The dashed tear line.
class DashedLine extends StatelessWidget {
  final Axis axis;
  const DashedLine({super.key, this.axis = Axis.horizontal});
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: axis == Axis.horizontal
        ? const Size(double.infinity, 2)
        : const Size(2, double.infinity),
    painter: _DashPainter(context.colors.dash, axis),
  );
}

class _DashPainter extends CustomPainter {
  final Color color;
  final Axis axis;
  const _DashPainter(this.color, this.axis);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2;
    final length = axis == Axis.horizontal ? size.width : size.height;
    for (var d = 0.0; d < length; d += 9) {
      final e = (d + 5).clamp(0.0, length);
      axis == Axis.horizontal
          ? canvas.drawLine(Offset(d, 1), Offset(e, 1), p)
          : canvas.drawLine(Offset(1, d), Offset(1, e), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter o) => o.color != color;
}

/// Decoration only: it cannot be scanned.
class Barcode extends StatelessWidget {
  const Barcode({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size(double.infinity, 50),
      painter: _BarPainter(context.colors.text),
    ),
  );
}

class _BarPainter extends CustomPainter {
  final Color color;
  const _BarPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    const widths = [2, 2, 3, 5, 2, 3, 2, 5, 3, 2, 2, 3];
    const gaps = [2, 3, 3, 5, 3, 2, 4, 3, 2, 5, 3];
    final p = Paint()..color = color;
    var x = 0.0;
    for (var i = 0; x < size.width - 5; i++) {
      final w = widths[i % widths.length].toDouble();
      canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), p);
      x += w + gaps[(i * 3) % gaps.length];
    }
  }

  @override
  bool shouldRepaint(_BarPainter o) => o.color != color;
}

/// A label with its value below it.
class Fact extends StatelessWidget {
  final String label, value;
  final CrossAxisAlignment align;
  const Fact(
    this.label,
    this.value, {
    super.key,
    this.align = CrossAxisAlignment.start,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: align,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: context.type.bodySmall),
      Text(
        value,
        style: context.type.titleMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ],
  );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? right;
  const SectionTitle(this.title, {super.key, this.right});
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(title, style: context.type.titleMedium),
        ),
      ),
      if (right != null) Text(right!, style: context.type.bodySmall),
    ],
  );
}

/// Big title at the top of a page, with an optional button on the right.
class PageTitle extends StatelessWidget {
  final String title;
  final Widget? action;
  const PageTitle(this.title, {super.key, this.action});
  @override
  Widget build(BuildContext context) {
    final back =
        Navigator.canPop(context) && ModalRoute.of(context)?.isFirst == false;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          if (back)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: const Icon(Icons.arrow_back),
              ),
            ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: context.type.headlineMedium),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// The grey button used beside the amber one.
class QuietButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final double height;
  final Color? color;
  const QuietButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.height = 54,
    this.color,
  });
  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: color ?? context.colors.card,
      foregroundColor: context.colors.text,
      minimumSize: Size(48, height),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      textStyle: TextStyle(
        fontFamily: 'AlbertSans',
        fontSize: height < 54 ? 15 : 17,
        fontWeight: FontWeight.w600,
      ),
    ),
    child: child,
  );
}

/// A flight word with its plain meaning below, such as "Hold / Pause".
class TwoWords extends StatelessWidget {
  final String word, plain;
  const TwoWords(this.word, this.plain, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(word),
          Text(
            plain,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.2,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Shown when a list has nothing in it yet.
class EmptyNote extends StatelessWidget {
  final String title, body;
  final Widget? action;
  final bool picture;
  const EmptyNote(
    this.title,
    this.body, {
    super.key,
    this.action,
    this.picture = true,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Column(
      children: [
        if (picture) ...[
          const CityCircle('SIN', size: 128),
          const SizedBox(height: 18),
        ],
        Text(
          title,
          style: context.type.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          body,
          style: context.type.bodyMedium!.copyWith(color: context.colors.muted),
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[const SizedBox(height: 18), action!],
      ],
    ),
  );
}

/// Asks before something that cannot be undone. Returns true for yes.
Future<bool> confirm(
  BuildContext context,
  String title, {
  String? body,
  required String yes,
  String? no,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title, style: c.type.titleMedium!.copyWith(fontSize: 20)),
        content: body == null ? null : Text(body, style: c.type.bodyLarge),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(no ?? c.s('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: c.colors.accentText),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;

/// Runs something that needs the internet. If it fails, says why.
/// Returns true if it worked.
Future<bool> attempt(
  BuildContext context,
  Future<void> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  String key;
  try {
    await action();
    return true;
  } on AppException catch (e) {
    key = e.key;
  } catch (e) {
    debugPrint('$e');
    key = 'errUnknown';
  }
  if (context.mounted) {
    messenger.showSnackBar(SnackBar(content: Text(context.sNow(key))));
  }
  return false;
}

/// "8h 55m", or "45m" when under an hour.
String hours(int minutes) => minutes < 60
    ? '${minutes}m'
    : '${minutes ~/ 60}h ${(minutes % 60).toString().padLeft(2, '0')}m';
