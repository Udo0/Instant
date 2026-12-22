import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/booking.dart';
import '../../data/models/payment.dart';
import '../../data/models/promo.dart';
import '../../data/providers.dart';
import '../../data/repositories/booking_repository.dart';
import 'common.dart';
import 'review_sheet.dart';

/// One booking row. Customers can cancel upcoming bookings; owners can
/// complete / mark no-show / cancel.
class BookingTile extends ConsumerWidget {
  const BookingTile({super.key, required this.booking, this.forOwner = false});

  final Booking booking;
  final bool forOwner;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final s = S.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.cancelAsk),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.no)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.yes)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(bookingRepoProvider)
          .setStatus(booking, BookingStatus.cancelled, byCustomer: !forOwner);
    } on CancelTooLateException {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.cancelTooLate(kFreeCancelHours))));
      }
    }
  }

  void _copy(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${S.of(context).copied}: $text')));
  }

  /// Price + how it is being paid: green when paid, grey when refunded,
  /// amber when the customer still has to pay at the venue.
  Widget _paymentChip(S s, Booking b) {
    final price = fmtPrice(b.amount, s.ar);
    return switch (b.paymentStatus) {
      PaymentStatus.paid => _InfoChip(
          icon: b.paymentMethod.icon,
          text: '$price · ${s.paidVia(b.paymentMethod.label(s))}',
          color: AppColors.success,
        ),
      PaymentStatus.refunded => _InfoChip(
          icon: Icons.undo_rounded,
          text: '$price · ${s.refunded}',
          color: AppColors.muted,
        ),
      PaymentStatus.payAtVenue => _InfoChip(
          icon: PaymentMethod.cash.icon,
          text: '$price · ${s.payAtVenue}',
          color: AppColors.warning,
        ),
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final b = booking;
    final isConfirmed = b.status == BookingStatus.confirmed;

    final color = b.category.color;
    final dimmed = b.status == BookingStatus.cancelled || b.status == BookingStatus.noShow;

    return Opacity(
      opacity: dimmed ? 0.7 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(b.category.icon, color: color, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(forOwner ? b.customerName : b.venueNameIn(s.ar),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800, fontSize: 16)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(Icons.calendar_today_rounded,
                                        size: 13, color: AppColors.muted),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(fmtDate(b.date, s.lang),
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              color: AppColors.muted, fontSize: 13)),
                                    ),
                                    const SizedBox(width: 10),
                                    Icon(Icons.schedule_rounded,
                                        size: 14, color: AppColors.muted),
                                    const SizedBox(width: 4),
                                    Text(
                                        b.endMinutes == null
                                            ? fmtTime(b.startMinutes, s.ar)
                                            : s.timeRange(fmtTime(b.startMinutes, s.ar),
                                                fmtTime(b.endMinutes!, s.ar)),
                                        style: TextStyle(
                                            color: AppColors.ink,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatusPill(status: b.status),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (b.code.isNotEmpty)
                            InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => _copy(context, b.code),
                              child: _InfoChip(
                                icon: Icons.confirmation_number_rounded,
                                text: b.code,
                                color: AppColors.primary,
                              ),
                            ),
                          if (b.category.partyBased)
                            _InfoChip(icon: Icons.group_rounded, text: s.guests(b.units)),
                          if (b.serviceNameIn(s.ar).isNotEmpty)
                            _InfoChip(
                                icon: Icons.design_services_rounded, text: b.serviceNameIn(s.ar)),
                          if (b.amount > 0 || b.hasDiscount) _paymentChip(s, b),
                          if (b.hasDiscount)
                            _InfoChip(
                              icon: Icons.local_offer_rounded,
                              text: '- ${fmtPrice(b.discount, s.ar)} · '
                                  '${b.discountSource == DiscountSource.promo ? b.promoCode : s.firstBookingDiscount}',
                              color: AppColors.success,
                            ),
                        ],
                      ),
                      if (forOwner && b.customerPhone.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _copy(context, b.customerPhone),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Icon(Icons.phone_rounded, size: 16, color: AppColors.primary),
                                const SizedBox(width: 6),
                                Text(b.customerPhone,
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                        color: AppColors.primary, fontWeight: FontWeight.w700)),
                                const SizedBox(width: 6),
                                Icon(Icons.copy_rounded, size: 14, color: AppColors.muted),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (b.notes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.sticky_note_2_rounded,
                                  size: 16, color: AppColors.warning),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text('${s.customerNotes}: ${b.notes}',
                                    style: TextStyle(fontSize: 13, color: AppColors.ink)),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (isConfirmed && forOwner) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: () => _cancel(context, ref),
                              child: Text(s.cancel),
                            ),
                            OutlinedButton(
                              onPressed: () => ref
                                  .read(bookingRepoProvider)
                                  .setStatus(b, BookingStatus.noShow),
                              child: Text(s.noShow),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 40),
                                textStyle: const TextStyle(fontSize: 14),
                              ),
                              onPressed: () => ref
                                  .read(bookingRepoProvider)
                                  .setStatus(b, BookingStatus.completed),
                              child: Text(s.complete),
                            ),
                          ],
                        ),
                      ],
                      if (isConfirmed && !forOwner && b.startsAt.isAfter(DateTime.now())) ...[
                        const SizedBox(height: 4),
                        const Divider(height: 16),
                        if (b.customerCanCancel)
                          Row(
                            children: [
                              Icon(Icons.verified_user_outlined,
                                  size: 15, color: AppColors.success),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(s.freeCancelUntil(kFreeCancelHours),
                                    style: TextStyle(fontSize: 12, color: AppColors.muted)),
                              ),
                              TextButton.icon(
                                onPressed: () => _cancel(context, ref),
                                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                                icon: const Icon(Icons.close_rounded, size: 18),
                                label: Text(s.cancelBooking),
                              ),
                            ],
                          )
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  size: 15, color: AppColors.warning),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(s.cancelTooLate(kFreeCancelHours),
                                    style: TextStyle(fontSize: 12, color: AppColors.muted)),
                              ),
                            ],
                          ),
                      ],
                      if (!forOwner && b.status == BookingStatus.completed) ...[
                        const SizedBox(height: 4),
                        const Divider(height: 16),
                        _ReviewAction(booking: b),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Rate your visit" button, or a "Rated" tick once the customer has reviewed.
class _ReviewAction extends ConsumerWidget {
  const _ReviewAction({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final reviewed = ref.watch(reviewedBookingIdsProvider).valueOrNull;
    if (reviewed == null) return const SizedBox.shrink();
    if (reviewed.contains(booking.id)) {
      return Row(
        children: [
          Icon(Icons.check_circle_rounded, size: 16, color: AppColors.success),
          const SizedBox(width: 6),
          Text(s.rated,
              style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
        ],
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FilledButton.tonalIcon(
        onPressed: () => showReviewSheet(context, booking),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 40),
          backgroundColor: AppColors.bolt.withValues(alpha: 0.15),
          foregroundColor: AppColors.ink,
        ),
        icon: Icon(Icons.star_rounded, color: AppColors.bolt),
        label: Text(s.rateVisit),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;

  /// Tints the chip; null keeps the neutral look.
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color == null ? AppColors.surface2 : color!.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color ?? AppColors.muted),
            const SizedBox(width: 5),
            Flexible(
              child: Text(text, style: TextStyle(color: color ?? AppColors.ink, fontSize: 12.5)),
            ),
          ],
        ),
      );
}
