import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../data/models/booking.dart';
import '../../data/models/venue.dart';
import '../../data/models/venue_category.dart';

/// Renders loading / error / data for an [AsyncValue].
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({super.key, required this.value, required this.data});

  final AsyncValue<T> value;
  final Widget Function(T) data;

  @override
  Widget build(BuildContext context) => value.when(
        data: data,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$e', textAlign: TextAlign.center),
          ),
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: AppColors.muted.withValues(alpha: 0.5)),
              const SizedBox(height: 12),
              Text(message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 15)),
            ],
          ),
        ),
      );
}

/// Network photo with a coloured gradient + icon placeholder while loading or
/// when the URL is empty / broken.
class NetImage extends StatelessWidget {
  const NetImage({
    super.key,
    required this.url,
    required this.color,
    required this.icon,
    this.iconSize = 48,
  });

  final String url;
  final Color color;
  final IconData icon;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.15)!,
            Color.lerp(color, Colors.black, 0.35)!,
          ],
        ),
      ),
      child: Center(
        child: Icon(icon, size: iconSize, color: Colors.white.withValues(alpha: 0.9)),
      ),
    );
    if (url.isEmpty) return placeholder;
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (_, __) => placeholder,
      errorWidget: (_, __, ___) => placeholder,
    );
  }
}

/// Venue photo, or a category-coloured placeholder when there is none.
class VenueImage extends StatelessWidget {
  const VenueImage({super.key, required this.venue, this.iconSize = 56});

  final Venue venue;
  final double iconSize;

  @override
  Widget build(BuildContext context) => NetImage(
        url: venue.imageUrl,
        color: venue.category.color,
        icon: venue.category.icon,
        iconSize: iconSize,
      );
}

/// Small pill shown on top of photos (rating, price, badges).
class GlassPill extends StatelessWidget {
  const GlassPill({super.key, required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color ?? AppColors.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(20),
        ),
        child: child,
      );
}

/// Section header with an optional trailing note.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            if (trailing != null)
              Text(trailing!,
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
          ],
        ),
      );
}

class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category});

  final VenueCategory category;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(category.icon, size: 14, color: category.color),
          const SizedBox(width: 5),
          Text(category.label(s),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: category.color)),
        ],
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final (label, color) = switch (status) {
      BookingStatus.confirmed => (s.confirmed, AppColors.primary),
      BookingStatus.completed => (s.completed, AppColors.success),
      BookingStatus.cancelled => (s.cancelled, AppColors.danger),
      BookingStatus.noShow => (s.noShow, AppColors.warning),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

/// The "Instant" wordmark: a lightning bolt in a rounded square + name.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.circular(size * 0.3),
            ),
            child: Icon(Icons.bolt_rounded, color: AppColors.onPrimary, size: size * 0.65),
          ),
          const SizedBox(width: 10),
          Text('Instant',
              style: TextStyle(
                  fontSize: size * 0.6,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink)),
        ],
      );
}

/// Small tags: men / women, hijabi section, brides for salons, and the sports
/// offered (jiu-jitsu, Muay Thai…) for sports places. Renders nothing otherwise.
class VenueTags extends StatelessWidget {
  const VenueTags({super.key, required this.venue, this.long = false});

  final Venue venue;

  /// Longer wording, for the details page.
  final bool long;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final v = venue;
    final tags = <(IconData, String, Color)>[
      if (v.audience == SalonAudience.men) (Icons.man_rounded, s.menSalon, const Color(0xFF3B82F6)),
      if (v.audience == SalonAudience.women)
        (Icons.woman_rounded, s.womenSalon, const Color(0xFFEC4899)),
      if (v.hijabSection)
        (Icons.lock_rounded, long ? s.hijabSectionLong : s.hijabSection,
            const Color(0xFF8B5CF6)),
      if (v.bridalSection)
        (Icons.diamond_rounded, long ? s.bridalSectionLong : s.bridalSection,
            const Color(0xFFF59E0B)),
      for (final t in SportType.values)
        if (v.sports.contains(t)) (t.icon, t.label(s), t.color),
    ];
    if (tags.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (icon, label, color) in tags)
          Container(
            padding: EdgeInsets.symmetric(horizontal: long ? 10 : 8, vertical: long ? 6 : 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: long ? 16 : 13, color: color),
                const SizedBox(width: 4),
                Text(label,
                    style: TextStyle(
                        fontSize: long ? 13 : 11.5, fontWeight: FontWeight.w700, color: color)),
              ],
            ),
          ),
      ],
    );
  }
}
