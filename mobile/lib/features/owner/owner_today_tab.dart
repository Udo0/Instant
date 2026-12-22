import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/booking.dart';
import '../../data/models/venue.dart';
import '../../data/providers.dart';
import '../../shared/widgets/booking_tile.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/theme_toggle_button.dart';

class OwnerTodayTab extends ConsumerWidget {
  const OwnerTodayTab({super.key, required this.venue});

  final Venue venue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final bookings = ref.watch(ownerBookingsProvider);

    return AsyncBody<List<Booking>>(
      value: bookings,
      data: (all) {
        final now = DateTime.now();
        final todayKey = dateKey(now);
        final todays = all.where((b) => b.dateKey == todayKey).toList()
          ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
        final live = todays.where(
            (b) => b.status == BookingStatus.confirmed || b.status == BookingStatus.completed);
        final guests = live.fold<int>(0, (sum, b) => sum + b.units);

        // Confirmed bookings per day for the next 7 days.
        final week = List<int>.generate(7, (i) {
          final key = dateKey(DateTime(now.year, now.month, now.day + i));
          return all
              .where((b) => b.dateKey == key && b.status == BookingStatus.confirmed)
              .length;
        });
        final cancelled = all.where((b) => b.status == BookingStatus.cancelled).length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(venue.nameIn(s.ar),
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                      Text(fmtDate(now, s.lang), style: TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
                const ThemeToggleButton(),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    icon: Icons.event_available_rounded,
                    color: AppColors.primary,
                    value: '${live.length}',
                    label: s.todaysBookings,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(
                    icon: Icons.groups_rounded,
                    color: AppColors.success,
                    value: '$guests',
                    label: s.guestsToday,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    icon: Icons.date_range_rounded,
                    color: AppColors.warning,
                    value: '${week.fold<int>(0, (a, b) => a + b)}',
                    label: s.next7,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(
                    icon: Icons.event_busy_rounded,
                    color: AppColors.danger,
                    value: '$cancelled',
                    label: s.cancelledTotal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _WeekBars(counts: week, lang: s.lang),
            const SizedBox(height: 20),
            Text(s.todaysBookings,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            if (todays.isEmpty)
              SizedBox(
                height: 200,
                child: EmptyState(icon: Icons.event_available_outlined, message: s.noBookingsToday),
              )
            else
              for (final b in todays) ...[
                BookingTile(booking: b, forOwner: true),
                const SizedBox(height: 12),
              ],
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 10),
              Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ],
          ),
        ),
      );
}

/// Tiny bar chart: confirmed bookings for today + the next 6 days.
class _WeekBars extends StatelessWidget {
  const _WeekBars({required this.counts, required this.lang});

  final List<int> counts;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final maxCount = counts.fold<int>(1, (m, c) => c > m ? c : m);
    final now = DateTime.now();
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: SizedBox(
          height: 110,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < counts.length; i++)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text('${counts[i]}',
                          style: TextStyle(fontSize: 11, color: AppColors.muted)),
                      const SizedBox(height: 3),
                      Container(
                        height: 6 + 54 * counts[i] / maxCount,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: i == 0 ? AppColors.primary : AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('E', lang)
                            .format(DateTime(now.year, now.month, now.day + i)),
                        style: TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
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
