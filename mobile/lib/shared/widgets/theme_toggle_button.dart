import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../data/providers.dart';

/// Round light/dark switch: a sun in light mode, a moon in dark mode.
/// Tapping it spins the icon over to the other one and swaps the theme.
///
/// Use [onBrand] when it sits on the violet gradient header (glassy white
/// look); otherwise it uses the normal surface colours.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key, this.onBrand = false, this.size = 40});

  final bool onBrand;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final dark = ref.watch(themeModeProvider) == AppThemeMode.dark;

    final bg = onBrand
        ? Colors.white.withValues(alpha: 0.18)
        : AppColors.surface;
    final border = onBrand
        ? Colors.white.withValues(alpha: 0.28)
        : AppColors.line;
    // Warm amber sun, cool lilac moon.
    final iconColor = onBrand
        ? Colors.white
        : (dark ? const Color(0xFFC9B8FF) : AppColors.bolt);

    return Tooltip(
      message: dark ? s.switchToLight : s.switchToDark,
      child: Semantics(
        button: true,
        label: dark ? s.switchToLight : s.switchToDark,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              ref
                  .read(themeModeProvider.notifier)
                  .set(dark ? AppThemeMode.light : AppThemeMode.dark);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                border: Border.all(color: border),
                boxShadow: onBrand ? null : AppColors.softShadow,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 420),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, anim) => RotationTransition(
                  turns: Tween(begin: -0.35, end: 0.0).animate(anim),
                  child: ScaleTransition(
                    scale: anim,
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                ),
                child: Icon(
                  dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  key: ValueKey(dark),
                  color: iconColor,
                  size: size * 0.52,
                  // Keep the crescent facing the same way in Arabic (RTL).
                  textDirection: TextDirection.ltr,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
