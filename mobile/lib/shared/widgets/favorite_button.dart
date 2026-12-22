import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../data/providers.dart';

/// Round heart that adds / removes a venue from the customer's favourites.
/// Sits on top of photos, so it has its own light background.
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.venueId, this.size = 36});

  final String venueId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final on = ref.watch(favoritesProvider).contains(venueId);
    return Material(
      color: AppColors.surface.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          ref.read(favoritesProvider.notifier).toggle(venueId);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              duration: const Duration(milliseconds: 1200),
              content: Text(on ? s.removedFromFavorites : s.addedToFavorites),
            ));
        },
        child: SizedBox(
          width: size,
          height: size,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
              child: child,
            ),
            child: Icon(
              on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              key: ValueKey(on),
              size: size * 0.55,
              color: on ? AppColors.danger : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
