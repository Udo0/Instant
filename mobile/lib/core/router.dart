import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/models/app_user.dart';
import '../data/providers.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/register_screen.dart';
import '../features/customer/booking_screen.dart';
import '../features/customer/home_shell.dart';
import '../features/customer/venue_details_screen.dart';
import '../features/owner/owner_shell.dart';
import '../features/owner/venue_editor_screen.dart';

/// Role-aware router: the redirect decides where a user may be based on
/// (1) signed in or not, (2) customer or owner.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, __) => refresh.value++);
  ref.listen(appUserProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final auth = ref.read(authStateProvider);
      final profile = ref.read(appUserProvider);

      if (auth.isLoading) return loc == '/splash' ? null : '/splash';

      final atAuthPage = loc == '/login' || loc == '/register';
      if (auth.valueOrNull == null) return atAuthPage ? null : '/login';

      // Signed in: wait for the user profile (it has the role).
      final user = profile.valueOrNull;
      if (user == null) return loc == '/splash' ? null : '/splash';

      final home = user.role == UserRole.owner ? '/owner' : '/home';
      if (atAuthPage || loc == '/splash') return home;
      if (user.role == UserRole.owner && !loc.startsWith('/owner')) return home;
      if (user.role == UserRole.customer && loc.startsWith('/owner')) return home;
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const _Splash()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/home', builder: (_, __) => const HomeShell()),
      GoRoute(
        path: '/venue/:id',
        builder: (_, state) => VenueDetailsScreen(venueId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/book/:id',
        builder: (_, state) => BookingScreen(venueId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/owner', builder: (_, __) => const OwnerShell()),
      GoRoute(path: '/owner/place', builder: (_, __) => const VenueEditorScreen()),
    ],
  );
});

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
