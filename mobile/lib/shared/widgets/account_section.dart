import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../data/providers.dart';

/// Name/email card + language switch + sign out. Shared by customer and owner.
class AccountSection extends ConsumerWidget {
  const AccountSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    final user = ref.watch(appUserProvider).valueOrNull;

    return Column(
      children: [
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.primarySoft,
              child: Icon(Icons.person_rounded, color: AppColors.primary),
            ),
            title: Text(user?.name ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              [user?.email ?? '', if ((user?.phone ?? '').isNotEmpty) user!.phone]
                  .join('  ·  '),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(
                  AppColors.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                ),
                title: Text(s.appearance),
                trailing: _ThemeToggle(
                  value: ref.watch(themeModeProvider),
                  onChanged: (m) => ref.read(themeModeProvider.notifier).set(m),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.translate_rounded),
                title: Text(s.language),
                trailing: Text(s.otherLanguage,
                    style: TextStyle(
                        color: AppColors.primary, fontWeight: FontWeight.w700)),
                onTap: () => ref.read(localeProvider.notifier).state =
                    Locale(s.ar ? 'en' : 'ar'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(Icons.logout_rounded, color: AppColors.danger),
                title: Text(s.signOut, style: TextStyle(color: AppColors.danger)),
                onTap: () async {
                  ref.read(homeTabProvider.notifier).state = 0;
                  ref.read(ownerTabProvider.notifier).state = 0;
                  await ref.read(authRepoProvider).signOut();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Two-option pill switch: ☀ Light | ☾ Dark.
class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle({required this.value, required this.onChanged});

  final AppThemeMode value;
  final ValueChanged<AppThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    Widget option(AppThemeMode mode, IconData icon, String label) {
      final on = value == mode;
      return InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => onChanged(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: on ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: on ? AppColors.onPrimary : AppColors.muted),
              const SizedBox(width: 4),
              Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: on ? AppColors.onPrimary : AppColors.muted)),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          option(AppThemeMode.light, Icons.light_mode_rounded, s.lightMode),
          option(AppThemeMode.dark, Icons.dark_mode_rounded, s.darkMode),
        ],
      ),
    );
  }
}
