import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../data/models/booking.dart';
import '../../data/providers.dart';
import '../../shared/widgets/booking_tile.dart';
import '../../shared/widgets/common.dart';

class OwnerBookingsTab extends ConsumerStatefulWidget {
  const OwnerBookingsTab({super.key});

  @override
  ConsumerState<OwnerBookingsTab> createState() => _OwnerBookingsTabState();
}

class _OwnerBookingsTabState extends ConsumerState<OwnerBookingsTab> {
  BookingStatus? _filter; // null = all

  String _label(S s, BookingStatus st) => switch (st) {
        BookingStatus.confirmed => s.confirmed,
        BookingStatus.completed => s.completed,
        BookingStatus.cancelled => s.cancelled,
        BookingStatus.noShow => s.noShow,
      };

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final bookings = ref.watch(ownerBookingsProvider);

    return Column(
      children: [
        SizedBox(
          height: 60,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(s.all),
                  selected: _filter == null,
                  onSelected: (_) => setState(() => _filter = null),
                ),
              ),
              for (final st in BookingStatus.values)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(_label(s, st)),
                    selected: _filter == st,
                    onSelected: (_) => setState(() => _filter = st),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: AsyncBody<List<Booking>>(
            value: bookings,
            data: (all) {
              final list =
                  _filter == null ? all : all.where((b) => b.status == _filter).toList();
              if (list.isEmpty) {
                return EmptyState(icon: Icons.event_busy_rounded, message: s.noBookings);
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => BookingTile(booking: list[i], forOwner: true),
              );
            },
          ),
        ),
      ],
    );
  }
}
