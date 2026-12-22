import '../models/payment.dart';

enum PaymentFailure { declined, unavailable }

class PaymentFailedException implements Exception {
  PaymentFailedException(this.reason);

  final PaymentFailure reason;

  @override
  String toString() => 'PaymentFailedException($reason)';
}

/// The single seam between the app and a real payment provider
/// (Paymob, Kashier, Fawry Pay…). The app only talks to this interface, so
/// moving from the fake to a real provider means writing one new class and
/// changing `paymentGatewayProvider` — nothing else.
///
/// IMPORTANT for a real implementation: charge the card / wallet on the
/// provider's own hosted page or SDK so that raw card data never touches your
/// servers, and confirm payment from the provider's server-side webhook.
abstract class PaymentGateway {
  /// Charges [request.amount]. Throws [PaymentFailedException] on failure.
  Future<PaymentReceipt> charge(PaymentRequest request);

  /// Returns the money for a previous [charge].
  Future<void> refund(String reference, num amount);
}

/// Local stand-in used while the app runs on in-memory data. **No money moves.**
///
/// Test cards:
///  * any Luhn-valid 16-digit number (e.g. 4242 4242 4242 4242) → succeeds
///  * 4000 0000 0000 0002 → declined
class FakePaymentGateway implements PaymentGateway {
  static const declinedTestCard = '4000000000000002';

  int _seq = 0;

  String _reference() => 'PAY-${DateTime.now().millisecondsSinceEpoch}-${++_seq}';

  @override
  Future<PaymentReceipt> charge(PaymentRequest request) async {
    // Simulate the network round trip / wallet confirmation.
    await Future<void>.delayed(const Duration(milliseconds: 1400));

    final d = request.details;
    switch (request.method) {
      case PaymentMethod.cash:
        throw ArgumentError('Cash is paid at the venue and is never charged online.');
      case PaymentMethod.card:
        if (d.cardNumber == declinedTestCard) {
          throw PaymentFailedException(PaymentFailure.declined);
        }
        return PaymentReceipt(reference: _reference(), hint: maskCard(d.cardNumber));
      case PaymentMethod.wallet:
        return PaymentReceipt(reference: _reference(), hint: maskPhone(d.phone));
      case PaymentMethod.instapay:
        return PaymentReceipt(reference: _reference());
    }
  }

  @override
  Future<void> refund(String reference, num amount) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
  }
}
