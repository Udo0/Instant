import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/booking.dart';
import '../../data/providers.dart';
import '../../shared/widgets/booking_tile.dart';
import '../../shared/widgets/common.dart';

class MyBookingsTab extends ConsumerStatefulWidget {
  const MyBookingsTab({super.key});

  @override
  ConsumerState<MyBookingsTab> createState() => _MyBookingsTabState();
}

class _MyBookingsTabState extends ConsumerState<MyBookingsTab> {
  bool _showUpcoming = true;

  String _dayLabel(S s, DateTime d) {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final diff = DateTime(d.year, d.month, d.day).difference(today).inDays;
    if (diff == 0) return s.today;
    if (diff == 1) return s.tomorrow;
    return fmtDate(d, s.lang);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final bookings = ref.watch(myBookingsProvider);
    final user = ref.watch(appUserProvider).valueOrNull;
    final now = DateTime.now();

    final all = bookings.valueOrNull ?? const <Booking>[];
    final upcoming = all
        .where((b) => b.status == BookingStatus.confirmed && b.startsAt.isAfter(now))
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final upcomingIds = {for (final b in upcoming) b.id};
    final past = all.where((b) => !upcomingIds.contains(b.id)).toList();
    final completed = all.where((b) => b.status == BookingStatus.completed).length;

    return Column(
      children: [
        _Hero(
          name: user?.name ?? '',
          stats: [
            (s.upcoming, upcoming.length),
            (s.completed, completed),
            (s.totalLabel, all.length),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: _Switcher(
            leftLabel: s.upcoming,
            rightLabel: s.past,
            leftCount: upcoming.length,
            rightCount: past.length,
            showLeft: _showUpcoming,
            onChanged: (v) => setState(() => _showUpcoming = v),
          ),
        ),
        Expanded(
          child: AsyncBody<List<Booking>>(
            value: bookings,
            data: (_) {
              final list = _showUpcoming ? upcoming : past;
              if (list.isEmpty) {
                return _Empty(
                  message: _showUpcoming ? s.noUpcoming : s.noPast,
                  hint: _showUpcoming ? s.noUpcomingHint : null,
                  actionLabel: _showUpcoming ? s.bookNow : null,
                  onAction: () => ref.read(homeTabProvider.notifier).state = 0,
                );
              }

              // Upcoming bookings are grouped under a day heading.
              final items = <Object>[];
              String? lastDay;
              for (final b in list) {
                if (_showUpcoming) {
                  final label = _dayLabel(s, b.date);
                  if (label != lastDay) {
                    items.add(label);
                    lastDay = label;
                  }
                }
                items.add(b);
              }

              return ListView.builder(
                key: ValueKey(_showUpcoming),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final item = items[i];
                  final child = item is String
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                          child: Text(item,
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.muted)),
                        )
                      : Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: BookingTile(booking: item as Booking),
                        );
                  return _FadeIn(index: i, child: child);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Gradient header: greeting, user name and three quick counters.
class _Hero extends StatelessWidget {
  const _Hero({required this.name, required this.stats});

  final String name;
  final List<(String, int)> stats;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: AppColors.brandGradient,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.onPrimary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.person_rounded, color: AppColors.onPrimary, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.welcome,
                        style: TextStyle(color: AppColors.onPrimaryMuted, fontSize: 13)),
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: AppColors.onPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              Icon(Icons.bolt_rounded, color: AppColors.onPrimary, size: 30),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.onPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                for (var i = 0; i < stats.length; i++) ...[
                  if (i > 0)
                    Container(width: 1, height: 28, color: AppColors.onPrimaryFaint),
                  Expanded(
                    child: Column(
                      children: [
                        Text('${stats[i].$2}',
                            style: TextStyle(
                                color: AppColors.onPrimary,
                                fontSize: 20,
                                fontWeight: FontWeight.w800)),
                        Text(stats[i].$1,
                            style: TextStyle(color: AppColors.onPrimaryMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Two-option pill switch with live counters.
class _Switcher extends StatelessWidget {
  const _Switcher({
    required this.leftLabel,
    required this.rightLabel,
    required this.leftCount,
    required this.rightCount,
    required this.showLeft,
    required this.onChanged,
  });

  final String leftLabel;
  final String rightLabel;
  final int leftCount;
  final int rightCount;
  final bool showLeft;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            _Segment(
                label: leftLabel,
                count: leftCount,
                selected: showLeft,
                onTap: () => onChanged(true)),
            _Segment(
                label: rightLabel,
                count: rightCount,
                selected: !showLeft,
                onTap: () => onChanged(false)),
          ],
        ),
      );
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected ? AppColors.onPrimary : AppColors.muted)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.onPrimary.withValues(alpha: 0.12)
                        : AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('$count',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: selected ? AppColors.onPrimary : AppColors.primary)),
                ),
              ],
            ),
          ),
        ),
      );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.message, this.hint, this.actionLabel, this.onAction});

  final String message;
  final String? hint;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                    color: AppColors.primarySoft, shape: BoxShape.circle),
                child: Icon(Icons.event_available_rounded,
                    size: 46, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              if (hint != null) ...[
                const SizedBox(height: 6),
                Text(hint!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 14)),
              ],
              if (actionLabel != null) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: 200,
                  child: FilledButton.icon(
                    onPressed: onAction,
                    icon: const Icon(Icons.explore_rounded),
                    label: Text(actionLabel!),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
}

/// Soft fade + slide-up when an item first appears.
class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 280 + (index.clamp(0, 6) * 50)),
        curve: Curves.easeOutCubic,
        builder: (_, t, c) => Opacity(
          opacity: t,
          child: Transform.translate(offset: Offset(0, (1 - t) * 14), child: c),
        ),
        child: child,
      );
}
