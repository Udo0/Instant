import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../data/models/venue.dart';
import '../../data/providers.dart';
import '../../shared/widgets/account_section.dart';
import '../../shared/widgets/common.dart';
import 'owner_bookings_tab.dart';
import 'owner_place_tab.dart';
import 'owner_today_tab.dart';

class OwnerShell extends ConsumerWidget {
  const OwnerShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final venue = ref.watch(ownerVenueProvider);

    return AsyncBody<Venue?>(
      value: venue,
      data: (v) {
        // First run: the owner has not created a place yet.
        if (v == null) return const _SetupPlace();

        final tab = ref.watch(ownerTabProvider);
        return Scaffold(
          body: SafeArea(
            child: IndexedStack(
              index: tab,
              children: [
                OwnerTodayTab(venue: v),
                const OwnerBookingsTab(),
                OwnerPlaceTab(venue: v),
              ],
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => ref.read(ownerTabProvider.notifier).state = i,
            destinations: [
              NavigationDestination(
                  icon: const Icon(Icons.today_outlined),
                  selectedIcon: const Icon(Icons.today_rounded),
                  label: s.today),
              NavigationDestination(
                  icon: const Icon(Icons.event_note_outlined),
                  selectedIcon: const Icon(Icons.event_note_rounded),
                  label: s.bookings),
              NavigationDestination(
                  icon: const Icon(Icons.storefront_outlined),
                  selectedIcon: const Icon(Icons.storefront_rounded),
                  label: s.myPlace),
            ],
          ),
        );
      },
    );
  }
}

class _SetupPlace extends StatelessWidget {
  const _SetupPlace();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 24),
            const Center(child: BrandMark(size: 48)),
            const SizedBox(height: 40),
            Icon(Icons.storefront_rounded, size: 72, color: AppColors.primary),
            const SizedBox(height: 16),
            Text(s.setupPlace,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(s.setupPlaceBody,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, height: 1.5)),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.push('/owner/place'),
              child: Text(s.createPlace),
            ),
            const SizedBox(height: 32),
            const AccountSection(),
          ],
        ),
      ),
    );
  }
}
