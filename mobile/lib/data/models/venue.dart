import 'package:flutter/material.dart';

import '../../core/l10n/strings.dart';
import '../../core/utils.dart';
import 'venue_category.dart';

/// Who a salon serves.
enum SalonAudience { men, women }

/// Extra filter shown under "Salons" on the explore page.
enum SalonFilter {
  men,
  women,
  hijab,
  bridal;

  bool matches(Venue v) => switch (this) {
        SalonFilter.men => v.audience == SalonAudience.men,
        SalonFilter.women => v.audience == SalonAudience.women,
        SalonFilter.hijab => v.hijabSection,
        SalonFilter.bridal => v.bridalSection,
      };
}

/// What a place under "Sports" offers. A place can offer several.
enum SportType {
  weightlifting(Icons.fitness_center_rounded, Color(0xFF10B981)),
  jiujitsu(Icons.sports_kabaddi_rounded, Color(0xFF2563EB)),
  muayThai(Icons.sports_martial_arts_rounded, Color(0xFFDC2626)),
  boxing(Icons.sports_mma_rounded, Color(0xFFEA580C)),
  mma(Icons.sports_kabaddi_rounded, Color(0xFF7C3AED)),
  karate(Icons.sports_martial_arts_rounded, Color(0xFF0F766E)),
  yoga(Icons.self_improvement_rounded, Color(0xFFDB2777)),
  swimming(Icons.pool_rounded, Color(0xFF0284C7));

  const SportType(this.icon, this.color);
  final IconData icon;
  final Color color;

  String label(S s) => switch (this) {
        SportType.weightlifting => s.sportWeightlifting,
        SportType.jiujitsu => s.sportJiujitsu,
        SportType.muayThai => s.sportMuayThai,
        SportType.boxing => s.sportBoxing,
        SportType.mma => s.sportMma,
        SportType.karate => s.sportKarate,
        SportType.yoga => s.sportYoga,
        SportType.swimming => s.sportSwimming,
      };

  static SportType? fromName(String? name) {
    for (final t in SportType.values) {
      if (t.name == name) return t;
    }
    return null;
  }
}

class ServiceItem {
  const ServiceItem({
    required this.name,
    required this.price,
    required this.minutes,
    this.imageUrl = '',
    this.nameEn = '',
  });

  /// Arabic name (or whatever the owner typed if they only use one language).
  final String name;

  /// English name. Empty = not translated.
  final String nameEn;

  String nameIn(bool ar) => pickLang(ar, name, nameEn);
  final num price;
  final int minutes;

  /// Optional photo of the item (dish, drink, service...).
  final String imageUrl;

  factory ServiceItem.fromMap(Map<String, dynamic> m) => ServiceItem(
        name: (m['name'] as String?) ?? '',
        price: (m['price'] as num?) ?? 0,
        minutes: (m['minutes'] as num?)?.toInt() ?? 0,
        imageUrl: (m['imageUrl'] as String?) ?? '',
        nameEn: (m['nameEn'] as String?) ?? '',
      );

  Map<String, dynamic> toMap() =>
      {'name': name, 'nameEn': nameEn, 'price': price, 'minutes': minutes, 'imageUrl': imageUrl};
}

class Venue {
  const Venue({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.category,
    required this.description,
    required this.address,
    required this.area,
    required this.phone,
    required this.imageUrl,
    required this.openMinutes,
    required this.closeMinutes,
    required this.slotMinutes,
    required this.capacityPerSlot,
    required this.services,
    required this.rating,
    required this.ratingCount,
    required this.active,
    this.closedWeekdays = const {},
    this.nameEn = '',
    this.descriptionEn = '',
    this.addressEn = '',
    this.areaEn = '',
    this.audience,
    this.hijabSection = false,
    this.bridalSection = false,
    this.sports = const {},
  });

  final String id;
  final String ownerId;
  final String name;
  final VenueCategory category;
  final String description;
  final String address;
  final String area;
  final String phone;
  final String imageUrl;

  /// Minutes since midnight.
  final int openMinutes;
  final int closeMinutes;
  final int slotMinutes;

  /// Seats (restaurant/café) or parallel spots (salon/sports) per time slot.
  final int capacityPerSlot;
  final List<ServiceItem> services;
  final double rating;
  final int ratingCount;
  final bool active;

  /// Weekly days off, as [DateTime.weekday] values (1 = Monday … 7 = Sunday).
  final Set<int> closedWeekdays;

  // English versions. [name], [description], [address] and [area] hold the
  // Arabic text. Empty = not translated (the other language is shown).
  final String nameEn;
  final String descriptionEn;
  final String addressEn;
  final String areaEn;

  /// Salons only: men's or women's salon. Null for other categories.
  final SalonAudience? audience;

  /// Women's salon with a private, closed section and female-only staff for
  /// customers who wear hijab.
  final bool hijabSection;

  /// Has a bridal section (bride packages, henna, bridal make-up…).
  final bool bridalSection;

  /// Sports only: which sports the place offers (jiu-jitsu, Muay Thai…).
  final Set<SportType> sports;

  String nameIn(bool ar) => pickLang(ar, name, nameEn);
  String descriptionIn(bool ar) => pickLang(ar, description, descriptionEn);
  String addressIn(bool ar) => pickLang(ar, address, addressEn);
  String areaIn(bool ar) => pickLang(ar, area, areaEn);

  bool isClosedOn(DateTime day) => closedWeekdays.contains(day.weekday);

  /// Start time (minutes) of every bookable slot in a day.
  List<int> get slotStarts => [
        for (var m = openMinutes; m + slotMinutes <= closeMinutes; m += slotMinutes) m,
      ];

  num? get priceFrom => services.isEmpty
      ? null
      : services.map((s) => s.price).reduce((a, b) => a < b ? a : b);

  Venue copyWith({
    String? id,
    double? rating,
    int? ratingCount,
  }) =>
      Venue(
        id: id ?? this.id,
        ownerId: ownerId,
        name: name,
        category: category,
        description: description,
        address: address,
        area: area,
        phone: phone,
        imageUrl: imageUrl,
        openMinutes: openMinutes,
        closeMinutes: closeMinutes,
        slotMinutes: slotMinutes,
        capacityPerSlot: capacityPerSlot,
        services: services,
        rating: rating ?? this.rating,
        ratingCount: ratingCount ?? this.ratingCount,
        active: active,
        closedWeekdays: closedWeekdays,
        nameEn: nameEn,
        descriptionEn: descriptionEn,
        addressEn: addressEn,
        areaEn: areaEn,
        audience: audience,
        hijabSection: hijabSection,
        bridalSection: bridalSection,
        sports: sports,
      );

  Map<String, dynamic> toMap() => {
        'ownerId': ownerId,
        'name': name,
        'category': category.name,
        'description': description,
        'address': address,
        'area': area,
        'phone': phone,
        'imageUrl': imageUrl,
        'openMinutes': openMinutes,
        'closeMinutes': closeMinutes,
        'slotMinutes': slotMinutes,
        'capacityPerSlot': capacityPerSlot,
        'services': services.map((s) => s.toMap()).toList(),
        'rating': rating,
        'ratingCount': ratingCount,
        'active': active,
        'closedWeekdays': closedWeekdays.toList()..sort(),
        'nameEn': nameEn,
        'descriptionEn': descriptionEn,
        'addressEn': addressEn,
        'areaEn': areaEn,
        'audience': audience?.name,
        'hijabSection': hijabSection,
        'bridalSection': bridalSection,
        'sports': [for (final t in sports) t.name],
      };
}
