import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/promo.dart';
import '../../data/models/review.dart';
import '../../data/models/venue.dart';
import '../../data/providers.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/favorite_button.dart';
import '../../shared/widgets/review_sheet.dart';

class VenueDetailsScreen extends ConsumerWidget {
  const VenueDetailsScreen({super.key, required this.venueId});

  final String venueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final venue = ref.watch(venueProvider(venueId));
    return AsyncBody<Venue?>(
      value: venue,
      data: (v) => v == null
          ? const Scaffold(body: Center(child: Icon(Icons.error_outline_rounded)))
          : _Details(venue: v),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.venue});

  final Venue venue;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final v = venue;
    final isMenu = v.category.partyBased;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            stretch: true,
            expandedHeight: 290,
            backgroundColor: v.category.color,
            foregroundColor: Colors.white,
            leading: Padding(
              padding: const EdgeInsetsDirectional.only(start: 8),
              child: Center(
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.surface.withValues(alpha: 0.92),
                    foregroundColor: AppColors.ink,
                  ),
                  icon: const BackButtonIcon(),
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Center(child: FavoriteButton(venueId: v.id, size: 40)),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(tag: 'venue-${v.id}', child: VenueImage(venue: v, iconSize: 72)),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x66000000), Color(0x00000000), Color(0x99000000)],
                        stops: [0, 0.4, 1],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 20,
                    end: 20,
                    bottom: 34,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CategoryBadge(category: v.category),
                        const SizedBox(height: 8),
                        Text(v.nameIn(s.ar),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              // Pull the sheet up over the photo for a rounded-card look.
              transform: Matrix4.translationValues(0, -22, 0),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Quick facts ──────────────────────────────
                  Row(
                    children: [
                      Expanded(
                        child: _Fact(
                          icon: Icons.star_rounded,
                          iconColor: AppColors.bolt,
                          title: v.ratingCount > 0 ? v.rating.toStringAsFixed(1) : s.isNew,
                          sub: v.ratingCount > 0 ? '${v.ratingCount} ${s.reviews}' : '',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Fact(
                          icon: Icons.schedule_rounded,
                          iconColor: AppColors.primary,
                          title: fmtTime(v.openMinutes, s.ar),
                          sub: fmtTime(v.closeMinutes, s.ar),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Fact(
                          icon: Icons.place_rounded,
                          iconColor: v.category.color,
                          title: v.areaIn(s.ar),
                          sub: s.area,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (v.audience != null ||
                      v.hijabSection ||
                      v.bridalSection ||
                      v.sports.isNotEmpty) ...[
                    VenueTags(venue: v, long: true),
                    const SizedBox(height: 16),
                  ],

                  // ── One-time first-booking offer ─────────────
                  if (v.services.isNotEmpty)
                    Consumer(
                      builder: (context, ref, _) => !ref.watch(isFirstBookingProvider)
                          ? const SizedBox.shrink()
                          : Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                    color: AppColors.success.withValues(alpha: 0.4)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.card_giftcard_rounded,
                                      color: AppColors.success),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      s.firstBookingBadge(v.category.firstBookingPercent),
                                      style: TextStyle(
                                          color: AppColors.success,
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),

                  // ── Contact ──────────────────────────────────
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.map_outlined),
                          title: Text(v.addressIn(s.ar), style: const TextStyle(fontSize: 14)),
                        ),
                        if (v.closedWeekdays.isNotEmpty) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: Icon(Icons.event_busy_rounded, color: AppColors.danger),
                            title: Text(
                              s.closedOn((v.closedWeekdays.toList()..sort())
                                  .map((d) => weekdayName(d, s.lang))
                                  .join(s.ar ? ' و' : ', ')),
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                        if (v.phone.isNotEmpty) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.phone_outlined),
                            title: Text(v.phone,
                                textDirection: TextDirection.ltr,
                                textAlign: s.ar ? TextAlign.right : TextAlign.left,
                                style: const TextStyle(fontSize: 14)),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (v.descriptionIn(s.ar).isNotEmpty) ...[
                    const SizedBox(height: 20),
                    SectionHeader(s.about),
                    Text(v.descriptionIn(s.ar),
                        style: TextStyle(height: 1.7, color: AppColors.muted, fontSize: 15)),
                  ],

                  // ── Menu / services with photos ──────────────
                  if (v.services.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    SectionHeader(
                      isMenu ? s.menu : s.servicesPrices,
                      trailing: isMenu ? s.perPerson : null,
                    ),
                    if (isMenu)
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.zero,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.82,
                        ),
                        itemCount: v.services.length,
                        itemBuilder: (_, i) => _MenuCard(venue: v, item: v.services[i]),
                      )
                    else
                      for (final item in v.services) ...[
                        ServiceRow(venue: v, item: item),
                        const SizedBox(height: 10),
                      ],
                  ],

                  // ── Reviews ──────────────────────────────────
                  const SizedBox(height: 22),
                  _ReviewsSection(venue: v),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: AppColors.softShadow,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                if (v.priceFrom != null && !isMenu) ...[
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.fromPrice('').trim(),
                          style: TextStyle(color: AppColors.muted, fontSize: 12)),
                      Text(fmtPrice(v.priceFrom!, s.ar),
                          style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: AppColors.primary)),
                    ],
                  ),
                  const SizedBox(width: 16),
                ],
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => context.push('/book/${v.id}'),
                    icon: const Icon(Icons.bolt_rounded),
                    label: Text(s.bookNow),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.sub,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(height: 6),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            if (sub.isNotEmpty)
              Text(sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.muted, fontSize: 11)),
          ],
        ),
      );
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.venue, required this.item});

  final Venue venue;
  final ServiceItem item;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: NetImage(
              url: item.imageUrl,
              color: venue.category.color,
              icon: venue.category.icon,
              iconSize: 32,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.nameIn(s.ar),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(fmtPrice(item.price, s.ar),
                    style: TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A service with its photo, duration and price. Used on the details page and
/// (with [selected] / [onTap]) as a selectable row on the booking page.
class ServiceRow extends StatelessWidget {
  const ServiceRow({
    super.key,
    required this.venue,
    required this.item,
    this.selected,
    this.multi = false,
    this.onTap,
  });

  final Venue venue;
  final ServiceItem item;

  /// Null = display only (no checkbox / radio).
  final bool? selected;
  final bool multi;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final isOn = selected ?? false;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: isOn ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isOn ? AppColors.primary : AppColors.line, width: isOn ? 1.6 : 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: NetImage(
                      url: item.imageUrl,
                      color: venue.category.color,
                      icon: venue.category.icon,
                      iconSize: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.nameIn(s.ar),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      if (item.minutes > 0) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.timer_outlined, size: 14, color: AppColors.muted),
                            const SizedBox(width: 3),
                            Text(s.minutes(item.minutes),
                                style: TextStyle(color: AppColors.muted, fontSize: 12)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Text(fmtPrice(item.price, s.ar),
                    style: TextStyle(
                        fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 15)),
                if (selected != null) ...[
                  const SizedBox(width: 6),
                  Icon(
                    multi
                        ? (isOn ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded)
                        : (isOn
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded),
                    color: isOn ? AppColors.primary : AppColors.muted,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Average + count, then the latest reviews (3 at first, "Show all" for more).
class _ReviewsSection extends ConsumerStatefulWidget {
  const _ReviewsSection({required this.venue});

  final Venue venue;

  @override
  ConsumerState<_ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends ConsumerState<_ReviewsSection> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final v = widget.venue;
    final reviews = ref.watch(venueReviewsProvider(v.id)).valueOrNull ?? const <Review>[];
    final shown = _all ? reviews : reviews.take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          s.reviewsTitle,
          trailing: v.ratingCount > 0
              ? '★ ${v.rating.toStringAsFixed(1)} · ${v.ratingCount} ${s.reviews}'
              : null,
        ),
        if (reviews.isEmpty)
          Text(s.noReviews, style: TextStyle(color: AppColors.muted))
        else ...[
          for (final r in shown) ...[
            ReviewCard(review: r),
            const SizedBox(height: 10),
          ],
          if (!_all && reviews.length > 3)
            Center(
              child: TextButton(
                onPressed: () => setState(() => _all = true),
                child: Text('${s.showAllReviews} (${reviews.length})'),
              ),
            ),
        ],
      ],
    );
  }
}
