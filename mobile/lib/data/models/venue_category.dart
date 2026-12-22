import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';

enum VenueCategory {
  restaurant(Icons.restaurant_rounded, Color(0xFFF97316)),
  cafe(Icons.local_cafe_rounded, Color(0xFFB7791F)),
  salon(Icons.content_cut_rounded, Color(0xFFEC4899)),
  sports(Icons.sports_martial_arts_rounded, Color(0xFF10B981));

  const VenueCategory(this.icon, this.color);
  final IconData icon;
  final Color color;

  /// Salons let the customer pick several services in one visit.
  bool get multiService => this == VenueCategory.salon;

  /// Restaurants and cafés book a table for N guests; salons and sports book one spot.
  bool get partyBased =>
      this == VenueCategory.restaurant || this == VenueCategory.cafe;

  String label(S s) {
    switch (this) {
      case VenueCategory.restaurant:
        return s.restaurants;
      case VenueCategory.cafe:
        return s.cafes;
      case VenueCategory.salon:
        return s.salons;
      case VenueCategory.sports:
        return s.sports;
    }
  }

  /// 'gym' is the old name of [sports]; kept so older data still loads.
  static VenueCategory fromName(String? name) => name == 'gym'
      ? VenueCategory.sports
      : VenueCategory.values
          .firstWhere((c) => c.name == name, orElse: () => VenueCategory.restaurant);
}
