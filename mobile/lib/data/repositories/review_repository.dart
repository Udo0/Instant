import '../local_store.dart';
import '../models/booking.dart';
import '../models/review.dart';

/// Why a review was refused.
class ReviewException implements Exception {
  const ReviewException(this.reason);
  final String reason;

  @override
  String toString() => 'ReviewException($reason)';
}

class ReviewRepository {
  ReviewRepository(this._store);

  final LocalStore _store;

  /// Newest first.
  Stream<List<Review>> watchForVenue(String venueId) => _store.watch(() =>
      _store.reviews.values.where((r) => r.venueId == venueId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)));

  /// Ids of the bookings this customer has already reviewed.
  Stream<Set<String>> watchReviewedBookingIds(String uid) => _store.watch(() => {
        for (final r in _store.reviews.values)
          if (r.customerId == uid && r.bookingId.isNotEmpty) r.bookingId,
      });

  /// Rates a completed visit (once) and updates the venue's average rating.
  Future<void> addReview({
    required Booking booking,
    required int rating,
    String comment = '',
  }) async {
    final current = _store.bookings[booking.id];
    if (current == null || current.status != BookingStatus.completed) {
      throw const ReviewException('not-completed');
    }
    if (_store.reviews.values.any((r) => r.bookingId == booking.id)) {
      throw const ReviewException('already-reviewed');
    }
    final stars = rating.clamp(1, 5);

    final id = _store.nextId('r');
    _store.reviews[id] = Review(
      id: id,
      venueId: current.venueId,
      bookingId: current.id,
      customerId: current.customerId,
      customerName: current.customerName,
      rating: stars,
      comment: comment.trim(),
      createdAt: DateTime.now(),
    );

    final venue = _store.venues[current.venueId];
    if (venue != null) {
      final count = venue.ratingCount + 1;
      final avg = (venue.rating * venue.ratingCount + stars) / count;
      _store.venues[venue.id] = venue.copyWith(
        rating: (avg * 10).round() / 10,
        ratingCount: count,
      );
    }
    _store.changed();
  }
}
