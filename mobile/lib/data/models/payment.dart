import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';

/// How the customer pays for a booking.
enum PaymentMethod {
  /// Nothing is charged in the app; the customer pays the venue on arrival.
  cash(Icons.payments_rounded),
  card(Icons.credit_card_rounded),

  /// Vodafone Cash, Orange Cash, Etisalat Cash, WE Pay…
  wallet(Icons.account_balance_wallet_rounded),
  instapay(Icons.account_balance_rounded);

  const PaymentMethod(this.icon);
  final IconData icon;

  /// True when money is charged through the gateway at booking time.
  bool get isOnline => this != PaymentMethod.cash;

  String label(S s) => switch (this) {
        PaymentMethod.cash => s.payAtVenue,
        PaymentMethod.card => s.payCard,
        PaymentMethod.wallet => s.payWallet,
        PaymentMethod.instapay => s.payInstapay,
      };

  String subtitle(S s) => switch (this) {
        PaymentMethod.cash => s.payAtVenueSub,
        PaymentMethod.card => s.payCardSub,
        PaymentMethod.wallet => s.payWalletSub,
        PaymentMethod.instapay => s.payInstapaySub,
      };
}

enum PaymentStatus {
  /// Booking has a price but the customer will pay at the venue.
  payAtVenue,
  paid,
  refunded,
}

/// Raw values typed by the customer. They are handed to the payment gateway
/// and are **never** stored on the booking (no card number / CVV is kept).
class PaymentDetails {
  const PaymentDetails({
    this.cardNumber = '',
    this.cardHolder = '',
    this.cardExpiry = '',
    this.cardCvv = '',
    this.phone = '',
    this.instapayAddress = '',
  });

  /// Digits only, no spaces.
  final String cardNumber;
  final String cardHolder;

  /// `MM/YY`
  final String cardExpiry;
  final String cardCvv;

  /// Wallet mobile number, 11 digits.
  final String phone;
  final String instapayAddress;
}

class PaymentRequest {
  const PaymentRequest({
    required this.method,
    required this.amount,
    required this.details,
  });

  final PaymentMethod method;
  final num amount;
  final PaymentDetails details;
}

/// What we keep after a successful charge.
class PaymentReceipt {
  const PaymentReceipt({required this.reference, this.hint});

  /// Gateway transaction id (needed later for refunds).
  final String reference;

  /// Safe-to-display hint, e.g. `•••• 4242` or `010••••5678`.
  final String? hint;
}

// ── Validation helpers ──────────────────────────────────────────

/// Luhn checksum + length 16 (Visa / Mastercard / Meeza).
bool isValidCardNumber(String raw) {
  final digits = raw.replaceAll(RegExp(r'\s'), '');
  if (!RegExp(r'^\d{16}$').hasMatch(digits)) return false;
  var sum = 0;
  var alternate = false;
  for (var i = digits.length - 1; i >= 0; i--) {
    var n = int.parse(digits[i]);
    if (alternate) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    sum += n;
    alternate = !alternate;
  }
  return sum % 10 == 0;
}

/// `MM/YY`, month 1–12, and not past the end of that month.
bool isValidExpiry(String value, {DateTime? now}) {
  final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(value);
  if (m == null) return false;
  final month = int.parse(m.group(1)!);
  final year = 2000 + int.parse(m.group(2)!);
  if (month < 1 || month > 12) return false;
  final n = now ?? DateTime.now();
  // A card is valid through the last day of its expiry month.
  final firstDayOfNextMonth = DateTime(year, month + 1);
  return firstDayOfNextMonth.isAfter(DateTime(n.year, n.month, n.day));
}

bool isValidCvv(String value) => RegExp(r'^\d{3}$').hasMatch(value);

/// Egyptian mobile: 010 / 011 / 012 / 015 + 8 digits.
bool isValidEgyptMobile(String value) => RegExp(r'^01[0125]\d{8}$').hasMatch(value);

/// Either a mobile number or an InstaPay address like `name@instapay`.
bool isValidInstapayId(String value) =>
    isValidEgyptMobile(value) ||
    RegExp(r'^[A-Za-z0-9._-]{2,}@[A-Za-z]{2,}$').hasMatch(value);

String maskCard(String digits) =>
    digits.length < 4 ? '••••' : '•••• ${digits.substring(digits.length - 4)}';

String maskPhone(String phone) => phone.length < 7
    ? '••••'
    : '${phone.substring(0, 3)}••••${phone.substring(phone.length - 4)}';
