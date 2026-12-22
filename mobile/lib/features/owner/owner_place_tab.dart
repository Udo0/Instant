import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/venue.dart';
import '../../shared/widgets/account_section.dart';
import '../../shared/widgets/common.dart';

class OwnerPlaceTab extends StatelessWidget {
  const OwnerPlaceTab({super.key, required this.venue});

  final Venue venue;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final v = venue;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 140, width: double.infinity, child: VenueImage(venue: v)),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(v.nameIn(s.ar),
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w800)),
                        ),
                        if (!v.active)
                          Icon(Icons.visibility_off_rounded, color: AppColors.muted),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${v.category.label(s)} · '
                      '${fmtTime(v.openMinutes, s.ar)} – ${fmtTime(v.closeMinutes, s.ar)} · '
                      '${s.minutes(v.slotMinutes)} · ${v.capacityPerSlot}',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                    if (v.audience != null) ...[
                      const SizedBox(height: 8),
                      VenueTags(venue: v),
                    ],
                    if (v.closedWeekdays.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        s.closedOn((v.closedWeekdays.toList()..sort())
                            .map((d) => weekdayName(d, s.lang))
                            .join(s.ar ? ' و' : ', ')),
                        style: TextStyle(color: AppColors.danger, fontSize: 13),
                      ),
                    ],
                    if (v.ratingCount > 0) ...[
                      const SizedBox(height: 4),
                      Text('★ ${v.rating.toStringAsFixed(1)} · ${v.ratingCount} ${s.reviews}',
                          style: TextStyle(color: AppColors.bolt, fontSize: 13,
                              fontWeight: FontWeight.w700)),
                    ],
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/owner/place'),
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: Text(s.editPlace),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const AccountSection(),
      ],
    );
  }
}
