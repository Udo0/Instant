import 'package:flutter_test/flutter_test.dart';
import 'package:instant/data/models/app_user.dart';
import 'package:instant/data/models/promo.dart';
import 'package:instant/data/models/venue_category.dart';

void main() {
  test('Firestore profile round-trips without changing the user role', () {
    const profile = AppUser(
      uid: 'test-user',
      name: 'Example Owner',
      email: 'owner@example.com',
      role: UserRole.owner,
    );

    final restored = AppUser.fromMap(profile.uid, profile.toMap());
    expect(restored.uid, profile.uid);
    expect(restored.role, UserRole.owner);
    expect(restored.email, profile.email);
    expect(restored.phone, isEmpty);
  });

  test('first booking and promo discounts do not stack', () {
    final quote = quotePrice(
      category: VenueCategory.restaurant,
      subtotal: 200,
      firstBooking: true,
      promo: const PromoCode(
        code: 'EXAMPLE20',
        kind: DiscountKind.percent,
        value: 20,
      ),
    );

    expect(quote.discount, 40);
    expect(quote.total, 160);
    expect(quote.source, DiscountSource.promo);
  });

  test('fixed discount is capped at subtotal', () {
    final quote = quotePrice(
      category: VenueCategory.cafe,
      subtotal: 20,
      firstBooking: false,
      promo: const PromoCode(
        code: 'EXAMPLE',
        kind: DiscountKind.fixed,
        value: 100,
      ),
    );

    expect(quote.total, 0);
  });
}
