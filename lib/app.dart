import 'package:cupertino_ui/cupertino_ui.dart';
// material_ui / cupertino_ui provide GlobalMaterial/CupertinoLocalizations; only the widgets one comes from here.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/state/settings_controller.dart';
import 'core/theme/app_theme.dart';

class IlmiApp extends ConsumerWidget {
  const IlmiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final router = ref.watch(routerProvider);
    final a11y = settings.accessibility;

    return MaterialApp.router(
      title: 'ilmi',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      // GSR01 / NFR0010: Arabic & English with full RTL mirroring.
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(highContrast: a11y.highContrast),
      // UC001 BR01: accessibility modes applied app-wide.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(mq.textScaler.scale(1) * a11y.textScale),
            disableAnimations: mq.disableAnimations || a11y.reducesMotion,
            highContrast: mq.highContrast || a11y.highContrast,
          ),
          child: child!,
        );
      },
    );
  }
}
