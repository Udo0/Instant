import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/models/booking.dart';
import '../../data/models/payment.dart';
import '../../data/models/promo.dart';
import '../../data/models/venue_category.dart';
import '../../data/models/venue.dart';
import '../../data/providers.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/payment_gateway.dart';
import '../../shared/widgets/arabic_input.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/user_header.dart';
import 'payment_section.dart';
import 'venue_details_screen.dart' show ServiceRow;

class BookingScreen extends ConsumerWidget {
  const BookingScreen({super.key, required this.venueId});

  final String venueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final venue = ref.watch(venueProvider(venueId));
    return AsyncBody<Venue?>(
      value: venue,
      data: (v) => v == null
          ? const Scaffold(
              body: Center(child: Icon(Icons.error_outline_rounded)),
            )
          : _BookingForm(venue: v),
    );
  }
}

class _BookingForm extends ConsumerStatefulWidget {
  const _BookingForm({required this.venue});

  final Venue venue;

  @override
  ConsumerState<_BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends ConsumerState<_BookingForm> {
  late DateTime _date;
  int? _start;
  late int _units;
  /// Chosen services, in the order they were tapped. Salons allow several;
  /// sports allow one.
  final List<ServiceItem> _selected = [];
  bool _busy = false;
  final _pay = PaymentFormController();
  final _notes = TextEditingController();

  /// Applied promo code (validated), and the last error to show under the box.
  PromoCode? _promo;
  PromoError? _promoError;

  /// The code last looked up (even if refused), for the error message.
  PromoCode? _promoTried;

  /// Customer has never booked before -> one-time category discount.
  bool _first = false;

  Venue get venue => widget.venue;

  /// Salons pick several services; restaurants/cafés pre-order several menu
  /// items; sports pick one session type.
  bool get _multi => venue.category.multiService || venue.category.partyBased;

  /// Price of the chosen services / pre-ordered items, before any discount.
  num get _subtotal => _selected.fold<num>(0, (sum, x) => sum + x.price);

  /// Price breakdown. If the applied promo stops being valid (e.g. items were
  /// removed and the order fell below its minimum) it is ignored here and the
  /// reason is shown under the promo box.
  PriceQuote get _quote {
    try {
      return quotePrice(
        category: venue.category,
        subtotal: _subtotal,
        firstBooking: _first,
        promo: _promo,
      );
    } on PromoException {
      return quotePrice(category: venue.category, subtotal: _subtotal, firstBooking: _first);
    }
  }

  /// Promo problem caused by the current order (null = fine / no promo).
  PromoError? get _promoProblem {
    if (_promo == null || _subtotal <= 0) return null;
    try {
      checkPromo(_promo!, venue.category, _subtotal);
      return null;
    } on PromoException catch (e) {
      return e.error;
    }
  }

  /// What the customer owes after discounts. 0 = nothing to pay.
  num get _amount => _quote.total;

  void _applyPromo(String raw) {
    final code = raw.trim();
    if (code.isEmpty) return;
    final promo = ref.read(bookingRepoProvider).findPromo(code);
    setState(() {
      _promoTried = promo;
      if (promo == null) {
        _promo = null;
        _promoError = PromoError.notFound;
        return;
      }
      try {
        checkPromo(promo, venue.category, _subtotal);
        _promo = promo;
        _promoError = null;
      } on PromoException catch (e) {
        _promo = null;
        _promoError = e.error;
      }
    });
  }

  void _removePromo() => setState(() {
        _promo = null;
        _promoError = null;
      });

  String _promoErrorText(S s, PromoError e, PromoCode? promo) => switch (e) {
        PromoError.notFound => s.promoNotFound,
        PromoError.wrongCategory =>
          s.promoWrongCategory(promo?.category?.label(s) ?? ''),
        PromoError.belowMinimum =>
          s.promoBelowMinimum(fmtPrice(promo?.minSubtotal ?? 0, s.ar)),
      };

  int get _totalMinutes => _selected.fold<int>(0, (sum, x) => sum + x.minutes);

  /// How long the visit takes, for blocking consecutive slots. Pre-ordered
  /// menu items don't add time.
  int get _visitMinutes => venue.category.partyBased ? 0 : _totalMinutes;

  void _toggle(ServiceItem item) => setState(() {
        if (_selected.contains(item)) {
          _selected.remove(item);
        } else {
          if (!_multi) _selected.clear();
          _selected.add(item);
        }
      });

  PaymentMethod get _method => _amount > 0 ? _pay.method : PaymentMethod.cash;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _date = DateTime(n.year, n.month, n.day);
    // Start on the first day the place is open.
    for (var i = 0; i < 7 && venue.isClosedOn(_date); i++) {
      _date = DateTime(n.year, n.month, n.day + i + 1);
    }
    _units = venue.category.partyBased ? 2 : 1;
  }

  @override
  void dispose() {
    _pay.dispose();
    _notes.dispose();
    super.dispose();
  }

  int get _maxUnits => venue.capacityPerSlot.clamp(1, 12);

  bool _isPast(int start) {
    final n = DateTime.now();
    final isToday =
        _date.year == n.year && _date.month == n.month && _date.day == n.day;
    return isToday && start <= nowMinutes();
  }

  Future<void> _confirm() async {
    final s = S.of(context);
    final user = ref.read(appUserProvider).valueOrNull;
    if (user == null || _start == null) return;
    // Only the fields of the chosen payment method are validated.
    if (_amount > 0 && !_pay.validate()) return;
    setState(() => _busy = true);
    try {
      final booking = await ref
          .read(bookingRepoProvider)
          .createBooking(
            venue: venue,
            customer: user,
            dateKey: dateKey(_date),
            startMinutes: _start!,
            units: _units,
            serviceName: _selected.isEmpty
                ? null
                : _selected.map((x) => x.nameIn(true)).join(' + '),
            serviceNameEn: _selected.map((x) => x.nameIn(false)).join(' + '),
            durationMinutes: _visitMinutes,
            notes: _notes.text,
            subtotal: _subtotal,
            promoCode: _promoProblem == null ? _promo?.code : null,
            method: _method,
            details: _pay.details,
          );
      if (!mounted) return;
      await _showConfirmed(booking);
      if (!mounted) return;
      ref.read(homeTabProvider.notifier).state = 1;
      context.go('/home');
    } on PromoException catch (e) {
      _toast(_promoErrorText(s, e.error, e.promo));
      setState(() => _promo = null);
    } on SlotFullException {
      _toast(s.slotTaken);
      setState(() => _start = null);
    } on NotEnoughTimeException {
      _toast(s.notEnoughTime);
      setState(() => _start = null);
    } on ClosedDayException {
      _toast(s.closedDay);
      setState(() => _start = null);
    } on SlotPastException {
      _toast(s.slotPast);
      setState(() => _start = null);
    } on PaymentFailedException catch (e) {
      _toast(
        e.reason == PaymentFailure.declined
            ? s.paymentDeclined
            : s.paymentFailed,
      );
    } catch (e) {
      _toast('$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showConfirmed(Booking booking) {
    final s = S.of(context);
    final body = booking.isPaid
        ? s.bookingPaidBody
        : (booking.amount > 0
              ? s.bookingPayLaterBody(fmtPrice(booking.amount, s.ar))
              : s.bookingConfirmedBody);
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.check_circle_rounded,
          color: AppColors.success,
          size: 56,
        ),
        title: Text(s.bookingConfirmed),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(body, textAlign: TextAlign.center),
            if (booking.code.isNotEmpty) ...[
              const SizedBox(height: 14),
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: booking.code));
                  _toast('${s.copied}: ${booking.code}');
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    children: [
                      Text(s.bookingCode,
                          style: TextStyle(color: AppColors.muted, fontSize: 12)),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(booking.code,
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.5,
                                  color: AppColors.primary)),
                          const SizedBox(width: 6),
                          Icon(Icons.copy_rounded, size: 16, color: AppColors.primary),
                        ],
                      ),
                      Text(s.showCodeHint,
                          style: TextStyle(color: AppColors.muted, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
            if (booking.hasDiscount) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  s.youSave(fmtPrice(booking.discount, s.ar)),
                  style: TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
            if (booking.isPaid) ...[
              const SizedBox(height: 12),
              Text(
                '${fmtPrice(booking.amount, s.ar)} · ${booking.paymentMethod.label(s)}'
                '${booking.paymentHint != null ? ' ${booking.paymentHint}' : ''}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              if (booking.paymentRef != null)
                Text(
                  '${s.reference}: ${booking.paymentRef}',
                  // textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.viewBookings),
          ),
        ],
      ),
    );
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final v = venue;
    final slots = ref.watch(slotsProvider((v.id, dateKey(_date))));
    final booked = slots.valueOrNull ?? const <int, int>{};
    final user = ref.watch(appUserProvider).valueOrNull;
    _first = ref.watch(isFirstBookingProvider);
    final quote = _quote;

    int remaining(int start) => v.capacityPerSlot - (booked[start] ?? 0);
    final closedDay = v.isClosedOn(_date);
    bool available(int start) {
      if (closedDay || _isPast(start)) return false;
      // Long services need every slot they cover to have room.
      final held = slotsNeeded(v, start, _visitMinutes);
      return held != null && held.every((m) => remaining(m) >= _units);
    }
    final end = _start == null
        ? null
        : (slotsNeeded(v, _start!, _visitMinutes)?.last ?? _start!) + v.slotMinutes;

    final needsService = v.services.isNotEmpty && !v.category.partyBased;
    final canConfirm =
        _start != null &&
        available(_start!) &&
        (!needsService || _selected.isNotEmpty) &&
        !_busy;

    return Scaffold(
      appBar: AppBar(title: Text(v.nameIn(s.ar))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // ── User name ──────────────────────────────────────
          if (user != null) ...[
            UserHeader(label: s.bookingFor, name: user.name),
            const SizedBox(height: 16),
          ],

          // ── One-time first-booking offer ───────────────────
          if (_first && v.services.isNotEmpty) ...[
            _FirstBookingBanner(category: v.category),
            const SizedBox(height: 16),
          ],

          // ── Date ───────────────────────────────────────────
          _SectionTitle(s.chooseDate),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 14,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final t = _today();
                final d = DateTime(t.year, t.month, t.day + i);
                final selected = dateKey(d) == dateKey(_date);
                return _DateChip(
                  weekday: DateFormat('E', s.lang).format(d),
                  day: '${d.day}',
                  selected: selected,
                  closedLabel: v.isClosedOn(d) ? s.closed : null,
                  onTap: () => setState(() {
                    _date = d;
                    _start = null;
                  }),
                );
              },
            ),
          ),
          const SizedBox(height: 20),

          // ── Party size or service ─────────────────────────
          if (v.category.partyBased) ...[
            _SectionTitle(s.partySize),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _units > 1
                          ? () => setState(() => _units--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                    Expanded(
                      child: Text(
                        s.guests(_units),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _units < _maxUnits
                          ? () => setState(() => _units++)
                          : null,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Optional pre-order from the menu (can be paid online).
            if (v.services.isNotEmpty) ...[
              _SectionTitle(s.preorderTitle, sub: s.preorderHint),
              for (final item in v.services) ...[
                ServiceRow(
                  venue: v,
                  item: item,
                  multi: true,
                  selected: _selected.contains(item),
                  onTap: _busy ? null : () => _toggle(item),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 10),
            ],
          ] else if (needsService) ...[
            _SectionTitle(
              _multi ? s.chooseServices : s.chooseService,
              sub: _multi ? s.multiServiceHint : null,
            ),
            for (final item in v.services) ...[
              ServiceRow(
                venue: v,
                item: item,
                multi: _multi,
                selected: _selected.contains(item),
                onTap: _busy ? null : () => _toggle(item),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 10),
          ],

          // ── Time slots (live) ─────────────────────────────
          _SectionTitle(s.chooseTime),
          if (closedDay)
            Text(s.closedDay, style: TextStyle(color: AppColors.danger))
          else if (v.slotStarts.isEmpty)
            Text(s.noSlots, style: TextStyle(color: AppColors.muted))
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final start in v.slotStarts)
                  _SlotChip(
                    time: fmtTime(start, s.ar),
                    sub: _isPast(start)
                        ? null
                        : (remaining(start) <= 0
                              ? s.full
                              : (available(start) ? s.left(remaining(start)) : null)),
                    enabled: available(start),
                    selected: _start == start,
                    onTap: () => setState(() => _start = start),
                  ),
              ],
            ),

          // ── Notes for the place ───────────────────────────
          const SizedBox(height: 24),
          _SectionTitle(s.notesTitle),
          AutoDirection(
            controller: _notes,
            builder: (_, dir) => TextField(
              controller: _notes,
              textDirection: dir,
              enabled: !_busy,
              minLines: 2,
              maxLines: 4,
              maxLength: 200,
              decoration: InputDecoration(
                hintText: s.notesHint,
                prefixIcon: const Icon(Icons.edit_note_rounded),
              ),
            ),
          ),

          // ── Summary: everything chosen + total, before booking ──
          const SizedBox(height: 12),
          _Summary(
            venue: v,
            date: _date,
            start: _start,
            end: end,
            units: _units,
            services: _selected,
            totalMinutes: _totalMinutes,
            quote: quote,
          ),

          // ── Payment methods (cash, card, wallet, InstaPay) ──
          // Always visible when the place has something payable; enabled as
          // soon as there is an amount.
          if (v.services.isNotEmpty) ...[
            const SizedBox(height: 24),
            if (_subtotal <= 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        v.category.partyBased ? s.payHintPreorder : s.payHintService,
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            _PromoBox(
              enabled: !_busy && _subtotal > 0,
              applied: _promo,
              error: _promoError ?? _promoProblem,
              errorText: (e) => _promoErrorText(s, e, _promo ?? _promoTried),
              showsBeatNote: _first && _promo != null,
              onApply: _applyPromo,
              onRemove: _removePromo,
            ),
            const SizedBox(height: 16),
            IgnorePointer(
              ignoring: _busy || _amount <= 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _amount > 0 ? 1 : 0.45,
                child: PaymentSection(
                  controller: _pay,
                  amount: _amount,
                  onChanged: () => setState(() {}),
                ),
              ),
            ),
          ],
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
              if (needsService || _subtotal > 0) ...[
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selected.isEmpty
                          ? s.totalLabel
                          : '${s.totalLabel} · ${s.servicesSelected(_selected.length)}',
                      style: TextStyle(color: AppColors.muted, fontSize: 12),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Text(
                            fmtPrice(_amount, s.ar),
                            key: ValueKey(_amount),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (quote.hasDiscount) ...[
                          const SizedBox(width: 6),
                          Text(
                            fmtPrice(quote.subtotal, s.ar),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.muted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
          child: FilledButton(
            onPressed: canConfirm ? _confirm : null,
            child: _busy
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.onPrimary,
                    ),
                  )
                : Text(
                    _method.isOnline
                        ? s.payAndConfirm(fmtPrice(_amount, s.ar))
                        : s.confirmBooking,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.sub});

  final String text;
  final String? sub;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Container(
          width: 4,
          height: sub == null ? 20 : 36,
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              if (sub != null)
                Text(
                  sub!,
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Recap of the booking: date/time, guests or chosen services, total time and
/// the total price, shown before the customer confirms.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.venue,
    required this.date,
    required this.start,
    this.end,
    required this.units,
    required this.services,
    required this.totalMinutes,
    required this.quote,
  });

  final Venue venue;
  final DateTime date;
  final int? start;
  final int? end;
  final int units;
  final List<ServiceItem> services;
  final int totalMinutes;
  final PriceQuote quote;

  num get total => quote.total;

  /// "Subtotal" + "Discount · label  -X" rows, only when a discount applies.
  List<Widget> _discountLines(
    S s,
    Widget Function(String, String, {bool strong, Color? color}) line,
  ) {
    if (!quote.hasDiscount) return const [];
    final pct = quote.percent == null ? '' : ' ${fmtPercent(quote.percent!)}';
    final label = switch (quote.source) {
      DiscountSource.firstBooking => '${s.firstBookingDiscount}$pct',
      DiscountSource.promo => '${quote.promoCode}$pct',
      DiscountSource.none => '',
    };
    return [
      line(s.subtotal, fmtPrice(quote.subtotal, s.ar)),
      line(s.discountLine(label), '- ${fmtPrice(quote.discount, s.ar)}',
          color: AppColors.success),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final party = venue.category.partyBased;
    final needsService = venue.services.isNotEmpty && !party;

    Widget line(String label, String value, {bool strong = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: strong ? AppColors.ink : AppColors.muted,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
                fontSize: strong ? 16 : 14,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: strong ? 20 : 14,
              color: color ?? AppColors.ink,
            ),
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(kRadius),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.receipt_long_rounded,
                    color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                s.bookingSummary,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 10),
          line(
            s.dateTime,
            '${fmtDate(date, s.lang)}'
            '${start == null ? '' : ' · ${end == null ? fmtTime(start!, s.ar) : s.timeRange(fmtTime(start!, s.ar), fmtTime(end!, s.ar))}'}',
          ),
          if (party) ...[
            line(s.partySize, s.guests(units)),
            if (services.isNotEmpty) ...[
              const Divider(height: 20),
              Text(s.preorder,
                  style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
              for (final x in services) line(x.nameIn(s.ar), fmtPrice(x.price, s.ar)),
            ],
            const Divider(height: 20),
            ..._discountLines(s, line),
            if (quote.subtotal > 0)
              line(s.totalLabel, fmtPrice(total, s.ar), strong: true, color: AppColors.primary)
            else
              line(s.totalLabel, s.freeTable, strong: true, color: AppColors.success),
          ] else if (needsService) ...[
            const Divider(height: 20),
            if (services.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 18, color: AppColors.warning),
                    const SizedBox(width: 6),
                    Text(
                      s.noServiceSelected,
                      style: TextStyle(color: AppColors.warning),
                    ),
                  ],
                ),
              )
            else
              for (final x in services) line(x.nameIn(s.ar), fmtPrice(x.price, s.ar)),
            if (totalMinutes > 0) line(s.totalDuration, s.minutes(totalMinutes)),
            const Divider(height: 20),
            ..._discountLines(s, line),
            line(s.totalLabel, fmtPrice(total, s.ar), strong: true, color: AppColors.primary),
          ],
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.weekday,
    required this.day,
    required this.selected,
    required this.onTap,
    this.closedLabel,
  });

  final String weekday;
  final String day;
  final bool selected;
  final VoidCallback onTap;

  /// Set on the venue's days off: the chip is greyed out and not tappable.
  final String? closedLabel;

  @override
  Widget build(BuildContext context) => closedLabel != null
      ? Container(
          width: 58,
          decoration: BoxDecoration(
            color: AppColors.line.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(weekday, style: TextStyle(fontSize: 12, color: AppColors.muted)),
              Text(day,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted.withValues(alpha: 0.6),
                    decoration: TextDecoration.lineThrough,
                  )),
              Text(closedLabel!,
                  style: TextStyle(fontSize: 10, color: AppColors.danger)),
            ],
          ),
        )
      : InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      width: 58,
      decoration: BoxDecoration(
        color: selected ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.line,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            weekday,
            style: TextStyle(
              fontSize: 12,
              color: selected ? AppColors.onPrimaryMuted : AppColors.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            day,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.onPrimary : AppColors.ink,
            ),
          ),
        ],
      ),
    ),
  );
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.time,
    required this.sub,
    required this.enabled,
    required this.selected,
    required this.onTap,
  });

  final String time;
  final String? sub;
  final bool enabled;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? AppColors.muted.withValues(alpha: 0.5)
        : (selected ? AppColors.onPrimary : AppColors.ink);
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 104,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (enabled
                    ? AppColors.surface
                    : AppColors.line.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.line,
          ),
        ),
        child: Column(
          children: [
            Text(
              time,
              style: TextStyle(fontWeight: FontWeight.w800, color: fg),
            ),
            if (sub != null)
              Text(
                sub!,
                style: TextStyle(
                  fontSize: 11,
                  color: selected
                      ? AppColors.onPrimaryMuted
                      : fg.withValues(alpha: 0.8),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "First booking? X% off" offer shown at the top until the first booking.
class _FirstBookingBanner extends StatelessWidget {
  const _FirstBookingBanner({required this.category});

  final VenueCategory category;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: BorderRadius.circular(kRadius),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '${category.firstBookingPercent}%',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              s.firstBookingBanner(category.firstBookingPercent, category.label(s)),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
          const Icon(Icons.card_giftcard_rounded, color: Colors.white),
        ],
      ),
    );
  }
}

/// Promo-code input: type + Apply, or the applied code with a remove button.
class _PromoBox extends StatefulWidget {
  const _PromoBox({
    required this.enabled,
    required this.applied,
    required this.error,
    required this.errorText,
    required this.showsBeatNote,
    required this.onApply,
    required this.onRemove,
  });

  final bool enabled;
  final PromoCode? applied;
  final PromoError? error;
  final String Function(PromoError) errorText;

  /// Customer also has the first-booking discount: explain they don't stack.
  final bool showsBeatNote;
  final ValueChanged<String> onApply;
  final VoidCallback onRemove;

  @override
  State<_PromoBox> createState() => _PromoBoxState();
}

class _PromoBoxState extends State<_PromoBox> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final applied = widget.applied;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(s.promoTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (applied != null)
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 6, 6, 6),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.success.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Icon(Icons.local_offer_rounded, color: AppColors.success, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.promoApplied(applied.code),
                    style: TextStyle(
                        color: AppColors.success, fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: widget.enabled
                      ? () {
                          _controller.clear();
                          widget.onRemove();
                        }
                      : null,
                  child: Text(s.remove),
                ),
              ],
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  enabled: widget.enabled,
                  textDirection: TextDirection.ltr,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  inputFormatters: const [ArabicDigitsFormatter()],
                  textInputAction: TextInputAction.done,
                  onSubmitted: widget.onApply,
                  decoration: InputDecoration(
                    hintText: widget.enabled ? s.promoHint : s.promoNeedsAmount,
                    prefixIcon: const Icon(Icons.confirmation_number_outlined),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    errorText: widget.error == null ? null : widget.errorText(widget.error!),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(88, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                  ),
                  onPressed: widget.enabled ? () => widget.onApply(_controller.text) : null,
                  child: Text(s.apply),
                ),
              ),
            ],
          ),
        if (applied != null && widget.error != null) ...[
          const SizedBox(height: 6),
          Text(widget.errorText(widget.error!),
              style: TextStyle(color: AppColors.danger, fontSize: 12.5)),
        ],
        if (widget.showsBeatNote) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 15, color: AppColors.muted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(s.promoBeatsFirst,
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
