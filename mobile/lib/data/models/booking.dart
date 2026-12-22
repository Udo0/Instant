import '../../core/utils.dart';
import 'payment.dart';
import 'promo.dart';
import 'venue_category.dart';

enum BookingStatus { confirmed, completed, cancelled, noShow }

/// Customers may cancel for free until this many hours before the start.
/// Venue owners can always cancel.
const kFreeCancelHours = 2;

class Booking {
  const Booking({
    required this.id,
    required this.venueId,
    required this.venueName,
    required this.ownerId,
    required this.category,
    required this.customerId,
    required this.customerName,
    required this.dateKey,
    required this.startMinutes,
    required this.units,
    required this.serviceName,
    required this.status,
    this.amount = 0,
    this.paymentMethod = PaymentMethod.cash,
    this.paymentStatus = PaymentStatus.payAtVenue,
    this.paymentRef,
    this.paymentHint,
    this.subtotal,
    this.discount = 0,
    this.discountSource = DiscountSource.none,
    this.discountPercent,
    this.promoCode,
    this.code = '',
    this.customerPhone = '',
    this.notes = '',
    this.heldSlots = const [],
    this.endMinutes,
    this.venueNameEn = '',
    this.serviceNameEn = '',
  });

  final String id;
  final String venueId;
  final String venueName;
  final String ownerId;
  final VenueCategory category;
  final String customerId;
  final String customerName;

  /// `yyyy-MM-dd`
  final String dateKey;
  final int startMinutes;

  /// Guests (restaurant/café) or 1 (salon/sports). This is what counts against slot capacity.
  final int units;
  final String? serviceName;
  final BookingStatus status;

  /// Price of the booking in EGP. `0` means nothing to pay (e.g. a table reservation).
  final num amount;
  final PaymentMethod paymentMethod;
  final PaymentStatus paymentStatus;

  /// Gateway transaction id (used for refunds). Null unless paid online.
  final String? paymentRef;

  /// Display-only hint such as `•••• 4242`. Never the full card number.
  final String? paymentHint;

  /// Price before discount. Null on bookings without a price breakdown.
  final num? subtotal;

  /// EGP taken off [subtotal]. `amount = subtotal - discount`.
  final num discount;
  final DiscountSource discountSource;
  final num? discountPercent;
  final String? promoCode;

  /// Short code shown to the customer and the venue, e.g. `INS-4K7Q2`.
  final String code;
  final String customerPhone;

  /// Special requests typed by the customer (allergies, occasion, seating…).
  final String notes;

  /// Start (minutes) of every slot this booking occupies. A 90-minute salon
  /// visit on 30-minute slots holds three. Empty on old data = just [startMinutes].
  final List<int> heldSlots;

  /// When the visit ends (minutes since midnight). Null if unknown.
  final int? endMinutes;

  final String venueNameEn;
  final String serviceNameEn;

  String venueNameIn(bool ar) => pickLang(ar, venueName, venueNameEn);
  String serviceNameIn(bool ar) => pickLang(ar, serviceName ?? '', serviceNameEn);

  List<int> get slots => heldSlots.isEmpty ? [startMinutes] : heldSlots;

  /// Free cancellation is still possible for the customer.
  bool get customerCanCancel =>
      status == BookingStatus.confirmed &&
      startsAt.difference(DateTime.now()) >= const Duration(hours: kFreeCancelHours);

  bool get hasDiscount => discount > 0;

  bool get isPaid => paymentStatus == PaymentStatus.paid;

  DateTime get date => parseDateKey(dateKey);
  DateTime get startsAt => date.add(Duration(minutes: startMinutes));

  Booking copyWith({BookingStatus? status, PaymentStatus? paymentStatus}) => Booking(
        id: id,
        venueId: venueId,
        venueName: venueName,
        ownerId: ownerId,
        category: category,
        customerId: customerId,
        customerName: customerName,
        dateKey: dateKey,
        startMinutes: startMinutes,
        units: units,
        serviceName: serviceName,
        status: status ?? this.status,
        amount: amount,
        paymentMethod: paymentMethod,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        paymentRef: paymentRef,
        paymentHint: paymentHint,
        subtotal: subtotal,
        discount: discount,
        discountSource: discountSource,
        discountPercent: discountPercent,
        promoCode: promoCode,
        code: code,
        customerPhone: customerPhone,
        notes: notes,
        heldSlots: heldSlots,
        endMinutes: endMinutes,
        venueNameEn: venueNameEn,
        serviceNameEn: serviceNameEn,
      );
}
