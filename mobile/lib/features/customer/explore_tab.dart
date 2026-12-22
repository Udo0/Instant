import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../data/models/venue.dart';
import '../../data/models/venue_category.dart';
import '../../data/providers.dart';
import '../../shared/widgets/arabic_input.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/theme_toggle_button.dart';
import 'venue_card.dart';

class ExploreTab extends ConsumerWidget {
  const ExploreTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final user = ref.watch(appUserProvider).valueOrNull;
    final selected = ref.watch(categoryFilterProvider);
    final query = ref.watch(searchQueryProvider).trim();
    final all = ref.watch(venuesProvider).valueOrNull ?? const <Venue>[];
    final venues = ref.watch(filteredVenuesProvider);
    final firstName = (user?.name ?? '').split(' ').first;

    final showFeatured = selected == null && query.isEmpty && all.isNotEmpty;
    final favIds = ref.watch(favoritesProvider);
    final favorites = all.where((v) => favIds.contains(v.id)).toList();
    final showFavorites = showFeatured && favorites.isNotEmpty;
    final featured = [...all]..sort((a, b) => b.rating.compareTo(a.rating));

    return CustomScrollView(
      slivers: [
        // ── Header ────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 8),
                    const Text('Instant',
                        style: TextStyle(
                            color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    const ThemeToggleButton(onBrand: true, size: 36),
                    const SizedBox(width: 10),
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      child: Text(
                        firstName.isEmpty ? '?' : firstName.characters.first,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(s.hello(firstName),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.2)),
                const SizedBox(height: 2),
                Text(s.whatToBook,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                const SizedBox(height: 16),
                const _SearchField(),
              ],
            ),
          ),
        ),

        // ── Categories ────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(s.categoriesTitle),
                Row(
                  children: [
                    for (final c in VenueCategory.values) ...[
                      if (c != VenueCategory.values.first) const SizedBox(width: 10),
                      Expanded(
                        child: _CategoryTile(
                          category: c,
                          count: all.where((v) => v.category == c).length,
                          selected: selected == c,
                          onTap: () {
                            ref.read(categoryFilterProvider.notifier).state =
                                selected == c ? null : c;
                            ref.read(salonFilterProvider.notifier).state = null;
                            ref.read(sportFilterProvider.notifier).state = null;
                          },
                        ),
                      ),
                    ],
                  ],
                ),
                // Men / women / hijabi / brides under "Salons";
                // jiu-jitsu / Muay Thai / weightlifting… under "Sports".
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: switch (selected) {
                    VenueCategory.salon => Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: _SalonFilterBar(all: all),
                      ),
                    VenueCategory.sports => Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: _SportFilterBar(all: all),
                      ),
                    _ => const SizedBox(width: double.infinity),
                  },
                ),
              ],
            ),
          ),
        ),

        // ── Favourites carousel ───────────────────────────────
        if (showFavorites)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SectionHeader('❤️  ${s.favorites}',
                        trailing: s.placesCount(favorites.length)),
                  ),
                  SizedBox(
                    height: 248,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: favorites.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => SizedBox(
                        width: 230,
                        child: VenueCard(
                            venue: favorites[i], compact: true, heroSuffix: '-fav'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // ── Top rated carousel ────────────────────────────────
        if (showFeatured)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SectionHeader(s.featured),
                  ),
                  SizedBox(
                    height: 248,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: featured.length.clamp(0, 5),
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => SizedBox(
                        width: 230,
                        child: VenueCard(venue: featured[i], compact: true),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // ── All / filtered places ─────────────────────────────
        ...venues.when(
          loading: () => const [
            SliverFillRemaining(child: Center(child: CircularProgressIndicator())),
          ],
          error: (e, _) => [SliverFillRemaining(child: Center(child: Text('$e')))],
          data: (list) => list.isEmpty
              ? [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(icon: Icons.search_off_rounded, message: s.noPlaces),
                  ),
                ]
              : [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(16, showFeatured ? 4 : 20, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: SectionHeader(
                        _listTitle(s, selected, ref.watch(salonFilterProvider),
                            ref.watch(sportFilterProvider)),
                        trailing: s.placesCount(list.length),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverList.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 16),
                      itemBuilder: (_, i) => VenueCard(venue: list[i]),
                    ),
                  ),
                ],
        ),
      ],
    );
  }
}

String _listTitle(S s, VenueCategory? category, SalonFilter? salon, SportType? sport) {
  if (category == null) return s.allPlaces;
  if (category == VenueCategory.salon && salon != null) {
    return '${category.label(s)} · ${_salonFilterLabel(s, salon)}';
  }
  if (category == VenueCategory.sports && sport != null) {
    return '${category.label(s)} · ${sport.label(s)}';
  }
  return category.label(s);
}

String _salonFilterLabel(S s, SalonFilter f) => switch (f) {
      SalonFilter.men => s.menSalon,
      SalonFilter.women => s.womenSalon,
      SalonFilter.hijab => s.hijabSection,
      SalonFilter.bridal => s.bridalSection,
    };

/// Chips under "Salons": All · Men · Women · Hijabi section · Brides, with counts.
class _SalonFilterBar extends ConsumerWidget {
  const _SalonFilterBar({required this.all});

  final List<Venue> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final current = ref.watch(salonFilterProvider);
    final salons = all.where((v) => v.category == VenueCategory.salon).toList();

    Widget chip(SalonFilter? f, IconData icon, String label, Color color) => _CountChip(
          on: current == f,
          icon: icon,
          label: label,
          count: f == null ? salons.length : salons.where(f.matches).length,
          color: color,
          onTap: () => ref.read(salonFilterProvider.notifier).state = f,
        );

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          chip(null, Icons.content_cut_rounded, s.all, VenueCategory.salon.color),
          chip(SalonFilter.men, Icons.man_rounded, s.menSalon, const Color(0xFF3B82F6)),
          chip(SalonFilter.women, Icons.woman_rounded, s.womenSalon, const Color(0xFFEC4899)),
          chip(SalonFilter.hijab, Icons.lock_rounded, s.hijabSection, const Color(0xFF8B5CF6)),
          chip(SalonFilter.bridal, Icons.diamond_rounded, s.bridalSection,
              const Color(0xFFF59E0B)),
        ],
      ),
    );
  }
}

/// Chips under "Sports": All · Gym & weightlifting · Jiu-jitsu · Muay Thai…,
/// with counts. Sports no place offers yet are hidden.
class _SportFilterBar extends ConsumerWidget {
  const _SportFilterBar({required this.all});

  final List<Venue> all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final current = ref.watch(sportFilterProvider);
    final places = all.where((v) => v.category == VenueCategory.sports).toList();
    void pick(SportType? t) => ref.read(sportFilterProvider.notifier).state = t;

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _CountChip(
            on: current == null,
            icon: VenueCategory.sports.icon,
            label: s.all,
            count: places.length,
            color: VenueCategory.sports.color,
            onTap: () => pick(null),
          ),
          for (final t in SportType.values)
            if (places.any((v) => v.sports.contains(t)) || current == t)
              _CountChip(
                on: current == t,
                icon: t.icon,
                label: t.label(s),
                count: places.where((v) => v.sports.contains(t)).length,
                color: t.color,
                onTap: () => pick(t),
              ),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.on,
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    required this.onTap,
  });

  final bool on;
  final IconData icon;
  final String label;
  final int count;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: on ? color : AppColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: on ? color : AppColors.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17, color: on ? Colors.white : color),
                const SizedBox(width: 5),
                Text('$label ($count)',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: on ? Colors.white : AppColors.ink)),
              ],
            ),
          ),
        ),
      );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final VenueCategory category;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = category.color;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? c : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? c : AppColors.line),
          boxShadow: selected
              ? [BoxShadow(color: c.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))]
              : null,
        ),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected ? Colors.white.withValues(alpha: 0.25) : c.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(category.icon, color: selected ? Colors.white : c, size: 22),
            ),
            const SizedBox(height: 8),
            Text(category.label(s),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: selected ? Colors.white : AppColors.ink)),
            Text('$count',
                style: TextStyle(
                    fontSize: 11,
                    color: selected ? Colors.white.withValues(alpha: 0.85) : AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

/// Search box: follows the typed language's direction (Arabic RTL, Latin LTR)
/// and has a clear button.
class _SearchField extends ConsumerStatefulWidget {
  const _SearchField();

  @override
  ConsumerState<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<_SearchField> {
  late final _controller =
      TextEditingController(text: ref.read(searchQueryProvider));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return AutoDirection(
      controller: _controller,
      builder: (_, dir) => TextField(
        controller: _controller,
        textDirection: dir,
        textInputAction: TextInputAction.search,
        onChanged: (v) => ref.read(searchQueryProvider.notifier).state = v,
        decoration: InputDecoration(
          hintText: s.searchHint,
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _controller.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _controller.clear();
                    ref.read(searchQueryProvider.notifier).state = '';
                  },
                ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }
}
