import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme.dart';
import '../../data/providers.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/theme_toggle_button.dart';

/// Shared frame for login / register: brand header, theme + language toggles, scrollable body.
class AuthScaffold extends ConsumerWidget {
  const AuthScaffold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = S.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const ThemeToggleButton(),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => ref.read(localeProvider.notifier).state =
                            Locale(s.ar ? 'en' : 'ar'),
                        icon: const Icon(Icons.translate_rounded, size: 18),
                        label: Text(s.otherLanguage),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Center(child: BrandMark(size: 56)),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(s.tagline, style: TextStyle(color: AppColors.muted)),
                  ),
                  const SizedBox(height: 32),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
