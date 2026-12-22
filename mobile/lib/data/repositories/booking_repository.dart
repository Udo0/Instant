import 'dart:math' as math;

import '../../core/utils.dart';
import '../local_store.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/payment.dart';
import '../models/promo.dart';
import '../models/venue.dart';
import 'payment_gateway.dart';

class SlotFullException implements Exception {}

class SlotPastException implements Exception {}

/// The chosen services run past closing time or into a slot that is full.
class NotEnoughTimeException implements Exception {}

/// The venue is closed on that weekday.
class ClosedDayException implements Exception {}

/// Customer tried to cancel less than [kFreeCancelHours] before the start.
class CancelTooLateException implements Exception {}

/// Start (minutes) of every slot a visit of [durationMinutes] would occupy
/// from [start], or null if it doesn't fit before closing time.
List<int>? slotsNeeded(Venue venue, int start, int durationMinutes) {
  final span = durationMinutes <= venue.slotMinutes
      ? 1
      : (durationMinutes / venue.slotMinutes).ceil();
  final all = venue.slotStarts.toSet();
  final list = [for (var i = 0; i < span; i++) start + i * venue.slotMinutes];
  return list.every(all.contains) ? list : null;
}

class BookingRepository {
  BookingRepository(this._store, this._gateway);

  final LocalStore _store;
  final PaymentGateway _gateway;

  /// Customers whose first-booking discount is being used by a booking that
  /// is still waiting for its payment, so a second parallel booking can't
  /// grab the same one-time discount.
  final Set<String> _firstDiscountInFlight = {};

  final _random = math.Random();

  /// Short, easy-to-read booking code such as `INS-4K7Q2` (no 0/O/1/I).
  String _newCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    while (true) {
      final code =
          'INS-${List.generate(5, (_) => chars[_random.nextInt(chars.length)]).join()}';
      if (!_store.bookings.values.any((b) => b.code == code)) return code;
    }
  }

  /// True while the customer has never had a booking that went ahead
  /// (cancelled bookings don't count).
  bool isFirstBooking(String uid) =>
      !_firstDiscountInFlight.contains(uid) &&
      !_store.bookings.values
          .any((b) => b.customerId == uid && b.status != BookingStatus.cancelled);

  /// Looks a code up; null if it doesn't exist.
  PromoCode? findPromo(String raw) => _store.promoCodes[PromoCode.normalize(raw)];

  /// Map of slot start (minutes) -> number of units already booked, for one day.
  Stream<Map<int, int>> watchSlots(String venueId, String dateKey) =>
      _store.watch(() {
        final prefix = '$venueId|$dateKey|';
        return {
          for (final e in _store.slots.entries)
            if (e.key.startsWith(prefix)) int.parse(e.key.substring(prefix.length)): e.value,
        };
      });

  Stream<List<Booking>> watchForCustomer(String uid) =>
      _store.watch(() => _sorted((b) => b.customerId == uid));

  Stream<List<Booking>> watchForOwner(String ownerId) =>
      _store.watch(() => _sorted((b) => b.ownerId == ownerId));

  List<Booking> _sorted(bool Function(Booking) test) =>
      _store.bookings.values.where(test).toList()
        ..sort((a, b) => b.startsAt.compareTo(a.startsAt));

  /// Books a slot, charging online first when the customer chose to pay now.
  ///
  /// 1. Capacity is checked and the seats are **held** synchronously (Dart is
  ///    single-threaded, so two customers can never grab the same last seat).
  /// 2. If paying online, the gateway is charged. The hold stays in place while
  ///    we wait, so nobody else can take the slot mid-payment. If the charge
  ///    fails the hold is released and the error is rethrown.
  /// 3. Only after a successful charge is the booking written as confirmed.
  Future<Booking> createBooking({
    required Venue venue,
    required AppUser customer,
    required String dateKey,
    required int startMinutes,
    required int units,
    String? serviceName,
    String serviceNameEn = '',
    int durationMinutes = 0,
    String notes = '',
    num subtotal = 0,
    String? promoCode,
    PaymentMethod method = PaymentMethod.cash,
    PaymentDetails details = const PaymentDetails(),
  }) async {
    final startsAt = parseDateKey(dateKey).add(Duration(minutes: startMinutes));
    if (!startsAt.isAfter(DateTime.now())) throw SlotPastException();
    if (venue.isClosedOn(startsAt)) throw ClosedDayException();
    final held = slotsNeeded(venue, startMinutes, durationMinutes);
    if (held == null) throw NotEnoughTimeException();

    // The price is always recomputed here (never trusted from the UI).
    PromoCode? promo;
    if (promoCode != null && promoCode.trim().isNotEmpty) {
      promo = findPromo(promoCode);
      if (promo == null) throw const PromoException(PromoError.notFound);
    }
    final quote = quotePrice(
      category: venue.category,
      subtotal: subtotal,
      firstBooking: isFirstBooking(customer.uid),
      promo: promo,
    ); // may throw PromoException
    final amount = quote.total;
    final usesFirst = quote.source == DiscountSource.firstBooking;

    // Every slot the visit covers must have room.
    final keys = [for (final m in held) LocalStore.slotKey(venue.id, dateKey, m)];
    for (var i = 0; i < keys.length; i++) {
      if ((_store.slots[keys[i]] ?? 0) + units > venue.capacityPerSlot) {
        throw i == 0 ? SlotFullException() : NotEnoughTimeException();
      }
    }

    // 1) Hold the seats in every slot (and the one-time discount).
    for (final k in keys) {
      _store.slots[k] = (_store.slots[k] ?? 0) + units;
    }
    if (usesFirst) _firstDiscountInFlight.add(customer.uid);
    _store.changed();

    // 2) Charge (online methods only).
    final payOnline = method.isOnline && amount > 0;
    PaymentReceipt? receipt;
    if (payOnline) {
      try {
        receipt = await _gateway.charge(
          PaymentRequest(method: method, amount: amount, details: details),
        );
      } catch (_) {
        _releaseSeats(keys, units);
        _firstDiscountInFlight.remove(customer.uid);
        rethrow;
      }
    }

    // 3) Confirm.
    final id = _store.nextId('b');
    final booking = Booking(
      id: id,
      venueId: venue.id,
      venueName: venue.name,
      venueNameEn: venue.nameEn,
      ownerId: venue.ownerId,
      category: venue.category,
      customerId: customer.uid,
      customerName: customer.name,
      dateKey: dateKey,
      startMinutes: startMinutes,
      units: units,
      serviceName: serviceName,
      serviceNameEn: serviceNameEn,
      status: BookingStatus.confirmed,
      amount: amount,
      paymentMethod: payOnline ? method : PaymentMethod.cash,
      paymentStatus: payOnline ? PaymentStatus.paid : PaymentStatus.payAtVenue,
      paymentRef: receipt?.reference,
      paymentHint: receipt?.hint,
      subtotal: quote.subtotal,
      discount: quote.discount,
      discountSource: quote.source,
      discountPercent: quote.percent,
      promoCode: quote.promoCode,
      code: _newCode(),
      customerPhone: customer.phone,
      notes: notes.trim(),
      heldSlots: held,
      endMinutes: held.last + venue.slotMinutes,
    );
    _store.bookings[id] = booking;
    _firstDiscountInFlight.remove(customer.uid);
    _store.changed();
    return booking;
  }

  void _releaseSeats(List<String> keys, int units) {
    for (final k in keys) {
      _store.slots[k] = math.max(0, (_store.slots[k] ?? 0) - units);
    }
    _store.changed();
  }

  /// Changes the status. Cancelling gives the capacity back to the slot and
  /// refunds the customer if the booking was paid online.
  ///
  /// [byCustomer] enforces the free-cancellation window
  /// ([kFreeCancelHours]); throws [CancelTooLateException] when it's over.
  Future<void> setStatus(Booking b, BookingStatus status, {bool byCustomer = false}) async {
    final current = _store.bookings[b.id];
    if (current == null || current.status != BookingStatus.confirmed) return;
    if (byCustomer) {
      if (status != BookingStatus.cancelled || current.customerId != b.customerId) return;
      if (!current.customerCanCancel) throw CancelTooLateException();
    }

    final refund = status == BookingStatus.cancelled &&
        current.paymentStatus == PaymentStatus.paid &&
        current.paymentRef != null;

    // Update state synchronously first, so a second tap can't cancel (and
    // refund) the same booking twice while the refund is in flight.
    if (status == BookingStatus.cancelled) {
      _releaseSeats(
        [for (final m in current.slots) LocalStore.slotKey(b.venueId, b.dateKey, m)],
        current.units,
      );
    }
    _store.bookings[b.id] = current.copyWith(status: status);
    _store.changed();

    if (refund) {
      // A real gateway can fail here: add a `refundPending` state and retry.
      await _gateway.refund(current.paymentRef!, current.amount);
      final latest = _store.bookings[b.id];
      if (latest != null) {
        _store.bookings[b.id] = latest.copyWith(paymentStatus: PaymentStatus.refunded);
        _store.changed();
      }
    }
  }
}
