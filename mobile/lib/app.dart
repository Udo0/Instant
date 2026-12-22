import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'data/providers.dart';

class InstantApp extends ConsumerWidget {
  const InstantApp({super.key});

  /// Widgets read [AppColors] directly (not through `Theme.of`), so after a
  /// palette switch every element is marked dirty once to repaint with the new
  /// colours. State (scroll position, open screens, forms) is kept.
  static void _repaintAll(BuildContext context) {
    void visit(Element e) {
      e.markNeedsBuild();
      e.visitChildren(visit);
    }

    if (context.mounted) context.visitChildElements(visit);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    AppColors.use(AppPalette.of(mode));
    SystemChrome.setSystemUIOverlayStyle(AppColors.systemUi);

    ref.listen<AppThemeMode>(themeModeProvider, (_, __) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _repaintAll(context));
    });

    return MaterialApp.router(
      title: 'Instant',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // AppColors switch instantly, so the Material theme must too.
      themeAnimationDuration: Duration.zero,
      locale: ref.watch(localeProvider),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: ref.watch(routerProvider),
    );
  }
}
