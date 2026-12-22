import '../../core/utils.dart';
import 'venue_category.dart';

enum DiscountKind { percent, fixed }

/// A promo code typed by the customer at payment.
class PromoCode {
  const PromoCode({
    required this.code,
    required this.kind,
    required this.value,
    this.category,
    this.minSubtotal = 0,
    this.maxDiscount,
  });

  /// Stored upper-case, e.g. `WELCOME10`.
  final String code;
  final DiscountKind kind;

  /// Percent (0-100) or a fixed EGP amount, depending on [kind].
  final num value;

  /// Only valid for this category. Null = every category.
  final VenueCategory? category;

  /// Minimum order before the discount (EGP).
  final num minSubtotal;

  /// Cap for percentage codes (EGP). Null = no cap.
  final num? maxDiscount;

  /// What the user may type: case, spaces and Arabic digits don't matter.
  static String normalize(String raw) =>
      toLatinDigits(raw).replaceAll(RegExp(r'\s'), '').toUpperCase();
}

/// Why a promo code was refused.
enum PromoError { notFound, wrongCategory, belowMinimum }

class PromoException implements Exception {
  const PromoException(this.error, [this.promo]);
  final PromoError error;
  final PromoCode? promo;
}

/// Where the discount on a booking comes from.
enum DiscountSource { none, firstBooking, promo }

/// Price breakdown shown to the customer and stored on the booking.
class PriceQuote {
  const PriceQuote({
    required this.subtotal,
    this.discount = 0,
    this.source = DiscountSource.none,
    this.percent,
    this.promoCode,
  });

  final num subtotal;
  final num discount;
  final DiscountSource source;

  /// Set for percentage discounts (first booking or % promo).
  final num? percent;

  /// Set when [source] is [DiscountSource.promo].
  final String? promoCode;

  num get total => subtotal - discount;
  bool get hasDiscount => discount > 0;
}

/// One-time discount on a customer's very first booking, by category.
extension FirstBookingDiscount on VenueCategory {
  int get firstBookingPercent => switch (this) {
        VenueCategory.restaurant => 10,
        VenueCategory.cafe => 15,
        VenueCategory.salon => 20,
        VenueCategory.sports => 25,
      };
}

num _round(num v) => (v * 100).round() / 100;

/// Throws [PromoException] if [promo] can't be used for this order.
void checkPromo(PromoCode promo, VenueCategory category, num subtotal) {
  if (promo.category != null && promo.category != category) {
    throw PromoException(PromoError.wrongCategory, promo);
  }
  if (subtotal < promo.minSubtotal) {
    throw PromoException(PromoError.belowMinimum, promo);
  }
}

/// Works out the price. Discounts don't stack: if the customer is on their
/// first booking **and** enters a promo code, the bigger discount wins.
/// Throws [PromoException] when [promo] is not valid for this order.
PriceQuote quotePrice({
  required VenueCategory category,
  required num subtotal,
  required bool firstBooking,
  PromoCode? promo,
}) {
  if (subtotal <= 0) return PriceQuote(subtotal: subtotal < 0 ? 0 : subtotal);

  PriceQuote best = PriceQuote(subtotal: subtotal);

  if (firstBooking) {
    final pct = category.firstBookingPercent;
    best = PriceQuote(
      subtotal: subtotal,
      discount: _round(subtotal * pct / 100),
      source: DiscountSource.firstBooking,
      percent: pct,
    );
  }

  if (promo != null) {
    checkPromo(promo, category, subtotal);
    var off = promo.kind == DiscountKind.percent
        ? subtotal * promo.value / 100
        : promo.value;
    if (promo.maxDiscount != null && off > promo.maxDiscount!) off = promo.maxDiscount!;
    if (off > subtotal) off = subtotal;
    off = _round(off);
    if (off >= best.discount) {
      best = PriceQuote(
        subtotal: subtotal,
        discount: off,
        source: DiscountSource.promo,
        percent: promo.kind == DiscountKind.percent ? promo.value : null,
        promoCode: promo.code,
      );
    }
  }
  return best;
}
