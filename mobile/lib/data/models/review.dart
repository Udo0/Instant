import '../../core/utils.dart';

/// A customer's rating of a visit. One per completed booking.
class Review {
  const Review({
    required this.id,
    required this.venueId,
    required this.bookingId,
    required this.customerId,
    required this.customerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.customerNameEn = '',
    this.commentEn = '',
  });

  final String id;
  final String venueId;

  /// Empty for demo reviews that don't come from a booking.
  final String bookingId;
  final String customerId;
  final String customerName;

  /// 1 – 5 stars.
  final int rating;
  final String comment;
  final DateTime createdAt;

  /// Optional English versions (used by the demo reviews). Reviews written
  /// in the app are shown as the customer typed them.
  final String customerNameEn;
  final String commentEn;

  String customerNameIn(bool ar) => pickLang(ar, customerName, customerNameEn);
  String commentIn(bool ar) => pickLang(ar, comment, commentEn);
}
