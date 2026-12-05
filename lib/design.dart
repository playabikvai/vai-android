import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

const vaiFont = 'Sohne';
const vaiFontFallback = ['Rokh'];
const vaiMonoFont = 'SohneMono';

const violet = Color(0xff7c5cff);
const pink = Color(0xffff5fa2);
const mint = Color(0xff12ffcc);
const spectrum = LinearGradient(
  colors: [violet, Color(0xff587aff), pink, mint],
  stops: [0, .32, .68, 1],
);

bool dark(BuildContext context) =>
    CupertinoTheme.brightnessOf(context) == Brightness.dark;
Color ink(BuildContext context) =>
    dark(context) ? const Color(0xfff8f8f8) : const Color(0xff111111);
Color muted(BuildContext context) =>
    dark(context) ? const Color(0xffadadad) : const Color(0xff606060);
Color surface(BuildContext context) =>
    dark(context) ? const Color(0xff161919) : const Color(0xffffffff);
Color paper(bool night) =>
    night ? const Color(0xff050505) : const Color(0xfff4f4f2);
Color accent(BuildContext context) =>
    dark(context) ? mint : const Color(0xff067d6a);

TextStyle title(BuildContext context, [double size = 25]) => TextStyle(
  color: ink(context),
  fontFamily: vaiFont,
  fontFamilyFallback: vaiFontFallback,
  fontSize: size,
  fontWeight: FontWeight.w800,
  letterSpacing: -size * .04,
);
TextStyle caption(BuildContext context) => TextStyle(
  color: muted(context),
  fontSize: 13,
  fontFamily: vaiFont,
  fontFamilyFallback: vaiFontFallback,
);
const springCurve = Cubic(.22, 1.24, .38, 1);
const heroArt = 'assets/images/loadcover.webp';

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.radius = 24,
    this.padding,
  });
  final Widget child;
  final double radius;
  final EdgeInsets? padding;
  @override
  Widget build(BuildContext context) => LiquidGlass(
    shape: GlassShape.rect(radius),
    adaptiveForeground: false,
    padding: padding,
    child: child,
  );
}

class IconAction extends StatelessWidget {
  const IconAction(
    this.icon,
    this.name,
    this.onPressed, {
    super.key,
    this.tint,
  });
  final IconData icon;
  final String name;
  final VoidCallback? onPressed;
  final Color? tint;
  @override
  Widget build(BuildContext context) => GlassButton.icon(
    icon: icon,
    semanticLabel: name,
    foregroundColor: tint ?? ink(context),
    shape: GlassButtonShape.circle,
    onPressed: onPressed == null
        ? null
        : () {
            if (!kIsWeb) HapticFeedback.selectionClick();
            onPressed!();
          },
  );
}

class VaiGlassButton extends StatelessWidget {
  const VaiGlassButton({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => GlassButton(
    style: GlassButtonStyle.glassProminent,
    tint: accent(context),
    foregroundColor: dark(context)
        ? const Color(0xff051a16)
        : const Color(0xffffffff),
    onPressed: onPressed == null
        ? null
        : () {
            if (!kIsWeb) HapticFeedback.selectionClick();
            onPressed!();
          },
    child: Text(
      label,
      style: const TextStyle(
        fontFamily: vaiFont,
        fontFamilyFallback: vaiFontFallback,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(
    this.icon,
    this.heading,
    this.message, {
    super.key,
    this.action,
  });
  final IconData icon;
  final String heading;
  final String message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 350),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: accent(context)),
            const SizedBox(height: 13),
            Text(
              heading,
              textAlign: TextAlign.center,
              style: title(context, 22),
            ),
            const SizedBox(height: 7),
            Text(message, textAlign: TextAlign.center, style: caption(context)),
            if (action != null) ...[const SizedBox(height: 10), action!],
          ],
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action});
  final String text;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(text, style: title(context))),
      ?action,
    ],
  );
}

class PlayerTrackSlider extends StatefulWidget {
  const PlayerTrackSlider({
    super.key,
    required this.value,
    required this.tint,
    this.max = 1,
    this.semanticFormatter,
    this.onChangeStart,
    this.onChanged,
    this.onChangeEnd,
  });

  final double value;
  final double max;
  final Color tint;
  final String Function(double)? semanticFormatter;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  State<PlayerTrackSlider> createState() => _PlayerTrackSliderState();
}

class _PlayerTrackSliderState extends State<PlayerTrackSlider> {
  double? dragged;

  void commit(double value) {
    widget.onChangeStart?.call(value);
    widget.onChanged?.call(value);
    widget.onChangeEnd?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final value = (dragged ?? widget.value).clamp(0.0, widget.max);
    final fraction = widget.max > 0 ? value / widget.max : 0.0;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return RepaintBoundary(
      child: Semantics(
        slider: true,
        enabled: enabled,
        value:
            widget.semanticFormatter?.call(value) ??
            '${(fraction * 100).round()}%',
        onIncrease: enabled
            ? () => commit((value + widget.max / 20).clamp(0.0, widget.max))
            : null,
        onDecrease: enabled
            ? () => commit((value - widget.max / 20).clamp(0.0, widget.max))
            : null,
        child: LayoutBuilder(
          builder: (context, constraints) {
            double fromX(double x) {
              final position = (x / constraints.maxWidth).clamp(0.0, 1.0);
              return (rtl ? 1 - position : position) * widget.max;
            }

            return GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              onTapUp: enabled
                  ? (event) => commit(fromX(event.localPosition.dx))
                  : null,
              onHorizontalDragStart: enabled
                  ? (event) {
                      final next = fromX(event.localPosition.dx);
                      setState(() => dragged = next);
                      widget.onChangeStart?.call(next);
                      widget.onChanged?.call(next);
                    }
                  : null,
              onHorizontalDragUpdate: enabled
                  ? (event) {
                      final next = fromX(event.localPosition.dx);
                      setState(() => dragged = next);
                      widget.onChanged?.call(next);
                    }
                  : null,
              onHorizontalDragEnd: enabled
                  ? (_) {
                      widget.onChangeEnd?.call(dragged ?? value);
                      setState(() => dragged = null);
                    }
                  : null,
              onHorizontalDragCancel: enabled
                  ? () {
                      widget.onChangeEnd?.call(widget.value);
                      setState(() => dragged = null);
                    }
                  : null,
              child: SizedBox(
                height: 34,
                child: Center(
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 150),
                    curve: springCurve,
                    height: dragged == null ? 6 : 10,
                    decoration: BoxDecoration(
                      color: widget.tint.withValues(
                        alpha: dark(context) ? .29 : .22,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: fraction,
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: widget.tint.withValues(
                              alpha: dark(context) ? .95 : .85,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
