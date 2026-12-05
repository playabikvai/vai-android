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
