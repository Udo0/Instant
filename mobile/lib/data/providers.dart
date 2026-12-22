import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme.dart';
import '../core/utils.dart';

import 'local_store.dart';
import 'models/app_user.dart';
import 'models/booking.dart';
import 'models/review.dart';
import 'models/venue.dart';
import 'models/venue_category.dart';
import 'repositories/auth_repository.dart';
import 'repositories/booking_repository.dart';
import 'repositories/payment_gateway.dart';
import 'repositories/review_repository.dart';
import 'repositories/venue_repository.dart';

// ── Infrastructure ────────────────────────────────────────────────
final localStoreProvider = Provider<LocalStore>((ref) {
  final store = LocalStore();
  ref.onDispose(store.dispose);
  return store;
});
/// Auth is on Firebase; the other repositories still use [LocalStore].
final authRepoProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(FirebaseAuth.instance, FirebaseFirestore.instance),
);
final venueRepoProvider =
    Provider<VenueRepository>((ref) => VenueRepository(ref.watch(localStoreProvider)));
final reviewRepoProvider =
    Provider<ReviewRepository>((ref) => ReviewRepository(ref.watch(localStoreProvider)));

/// Swap [FakePaymentGateway] for a real provider implementation here.
final paymentGatewayProvider = Provider<PaymentGateway>((ref) => FakePaymentGateway());
final bookingRepoProvider = Provider<BookingRepository>((ref) => BookingRepository(
      ref.watch(localStoreProvider),
      ref.watch(paymentGatewayProvider),
    ));

// ── Session ───────────────────────────────────────────────────────
/// Signed-in user id, or null.
final authStateProvider =
    StreamProvider<String?>((ref) => ref.watch(authRepoProvider).authStateChanges());

final appUserProvider = StreamProvider<AppUser?>((ref) {
  final uid = ref.watch(authStateProvider).valueOrNull;
  if (uid == null) return Stream.value(null);
  return ref.watch(authRepoProvider).watchProfile(uid);
});

// ── UI state ──────────────────────────────────────────────────────
/// Loaded in `main()` before the app starts and injected with an override.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider must be overridden in main()'),
);

/// Light / dark look. Saved on the device so it survives restarts.
final themeModeProvider =
    StateNotifierProvider<ThemeModeController, AppThemeMode>(
  (ref) => ThemeModeController(ref.watch(sharedPrefsProvider)),
);

class ThemeModeController extends StateNotifier<AppThemeMode> {
  ThemeModeController(this._prefs) : super(_read(_prefs));

  static const _key = 'theme_mode';
  final SharedPreferences _prefs;

  static AppThemeMode _read(SharedPreferences p) =>
      p.getString(_key) == AppThemeMode.dark.name ? AppThemeMode.dark : AppThemeMode.light;

  void set(AppThemeMode mode) {
    if (mode == state) return;
    state = mode;
    _prefs.setString(_key, mode.name);
  }
}

/// Venue ids the signed-in customer saved as favourites. Kept on the device,
/// separately for each account.
final favoritesProvider = StateNotifierProvider<FavoritesController, Set<String>>(
  (ref) => FavoritesController(
    ref.watch(sharedPrefsProvider),
    ref.watch(authStateProvider).valueOrNull,
  ),
);

class FavoritesController extends StateNotifier<Set<String>> {
  FavoritesController(this._prefs, this._uid)
      : super(_uid == null
            ? <String>{}
            : (_prefs.getStringList('favorites_$_uid') ?? const <String>[]).toSet());

  final SharedPreferences _prefs;
  final String? _uid;

  void toggle(String venueId) {
    final uid = _uid;
    if (uid == null) return;
    final next = {...state};
    if (!next.remove(venueId)) next.add(venueId);
    state = next;
    _prefs.setStringList('favorites_$uid', next.toList());
  }
}

final localeProvider = StateProvider<Locale>((ref) => const Locale('ar'));
final homeTabProvider = StateProvider<int>((ref) => 0);
final ownerTabProvider = StateProvider<int>((ref) => 0);
final categoryFilterProvider = StateProvider<VenueCategory?>((ref) => null);
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Men / women / hijabi section / brides — only applies under "Salons".
final salonFilterProvider = StateProvider<SalonFilter?>((ref) => null);

/// Jiu-jitsu / Muay Thai / weightlifting… — only applies under "Sports".
final sportFilterProvider = StateProvider<SportType?>((ref) => null);

// ── Venues ────────────────────────────────────────────────────────
final venuesProvider =
    StreamProvider<List<Venue>>((ref) => ref.watch(venueRepoProvider).watchActive());

final filteredVenuesProvider = Provider<AsyncValue<List<Venue>>>((ref) {
  final category = ref.watch(categoryFilterProvider);
  final salonFilter =
      category == VenueCategory.salon ? ref.watch(salonFilterProvider) : null;
  final sportFilter =
      category == VenueCategory.sports ? ref.watch(sportFilterProvider) : null;
  // Arabic-aware: ignores hamza/taa-marbuta/yaa differences and harakat,
  // and accepts Arabic digits.
  final query = normalizeForSearch(ref.watch(searchQueryProvider));
  bool matches(Venue v) => [
        v.name,
        v.nameEn,
        v.area,
        v.areaEn,
        v.address,
        v.addressEn,
        for (final x in v.services) ...[x.name, x.nameEn],
      ].any((field) => normalizeForSearch(field).contains(query));
  return ref.watch(venuesProvider).whenData(
        (list) => list
            .where((v) =>
                (category == null || v.category == category) &&
                (salonFilter == null || salonFilter.matches(v)) &&
                (sportFilter == null || v.sports.contains(sportFilter)) &&
                (query.isEmpty || matches(v)))
            .toList(),
      );
});

final venueProvider = StreamProvider.family<Venue?, String>(
  (ref, id) => ref.watch(venueRepoProvider).watchVenue(id),
);

final ownerVenueProvider = StreamProvider<Venue?>((ref) {
  final user = ref.watch(appUserProvider).valueOrNull;
  if (user == null || user.role != UserRole.owner) return Stream.value(null);
  return ref.watch(venueRepoProvider).watchOwnerVenue(user.uid);
});

// ── Bookings ──────────────────────────────────────────────────────
/// Key: (venueId, dateKey)
final slotsProvider = StreamProvider.family<Map<int, int>, (String, String)>(
  (ref, key) => ref.watch(bookingRepoProvider).watchSlots(key.$1, key.$2),
);

final myBookingsProvider = StreamProvider<List<Booking>>((ref) {
  final user = ref.watch(appUserProvider).valueOrNull;
  if (user == null) return Stream.value(const <Booking>[]);
  return ref.watch(bookingRepoProvider).watchForCustomer(user.uid);
});

/// True until the customer's first (non-cancelled) booking: they get the
/// one-time first-booking discount. Mirrors `BookingRepository.isFirstBooking`.
final isFirstBookingProvider = Provider<bool>((ref) {
  final list = ref.watch(myBookingsProvider).valueOrNull;
  if (list == null) return false;
  return !list.any((b) => b.status != BookingStatus.cancelled);
});

final ownerBookingsProvider = StreamProvider<List<Booking>>((ref) {
  final user = ref.watch(appUserProvider).valueOrNull;
  if (user == null) return Stream.value(const <Booking>[]);
  return ref.watch(bookingRepoProvider).watchForOwner(user.uid);
});

// ── Reviews ───────────────────────────────────────────────────────
final venueReviewsProvider = StreamProvider.family<List<Review>, String>(
  (ref, venueId) => ref.watch(reviewRepoProvider).watchForVenue(venueId),
);

/// Bookings of the signed-in customer that already have a review.
final reviewedBookingIdsProvider = StreamProvider<Set<String>>((ref) {
  final uid = ref.watch(authStateProvider).valueOrNull;
  if (uid == null) return Stream.value(const <String>{});
  return ref.watch(reviewRepoProvider).watchReviewedBookingIds(uid);
});
