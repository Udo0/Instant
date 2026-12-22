import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/venue.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/favorite_button.dart';

/// Photo on top, details underneath. [compact] is the narrower carousel version.
class VenueCard extends StatelessWidget {
  const VenueCard({
    super.key,
    required this.venue,
    this.compact = false,
    this.heroSuffix = '',
  });

  final Venue venue;
  final bool compact;

  /// Keeps hero tags unique when the same venue appears in two lists.
  final String heroSuffix;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final v = venue;
    final price = v.priceFrom;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(kRadius),
        boxShadow: AppColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/venue/${v.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: compact ? 130 : 170,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                        tag: 'venue-${v.id}${compact ? '-c' : ''}$heroSuffix',
                        child: VenueImage(venue: v)),
                    PositionedDirectional(
                      top: 10,
                      start: 10,
                      child: CategoryBadge(category: v.category),
                    ),
                    PositionedDirectional(
                      bottom: 10,
                      end: 10,
                      child: FavoriteButton(venueId: v.id, size: compact ? 32 : 36),
                    ),
                    PositionedDirectional(
                      top: 10,
                      end: 10,
                      child: GlassPill(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.star_rounded, size: 15, color: AppColors.bolt),
                            const SizedBox(width: 3),
                            Text(
                              v.ratingCount > 0 ? v.rating.toStringAsFixed(1) : s.isNew,
                              style: TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(14, 12, 14, compact ? 12 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.nameIn(s.ar),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: compact ? 16 : 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.place_rounded, size: 15, color: AppColors.muted),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(v.areaIn(s.ar),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: AppColors.muted, fontSize: 13)),
                        ),
                        if (!compact) ...[
                          Icon(Icons.schedule_rounded, size: 14, color: AppColors.muted),
                          const SizedBox(width: 3),
                          Text(
                            '${fmtTime(v.openMinutes, s.ar)} – ${fmtTime(v.closeMinutes, s.ar)}',
                            style: TextStyle(color: AppColors.muted, fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                    if (!compact && v.audience != null) ...[
                      const SizedBox(height: 8),
                      VenueTags(venue: v),
                    ],
                    if (price != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(s.fromPrice(fmtPrice(price, s.ar)),
                                style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
