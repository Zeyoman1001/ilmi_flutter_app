import 'package:cupertino_ui/cupertino_ui.dart';
// material_ui / cupertino_ui provide GlobalMaterial/CupertinoLocalizations; only the widgets one comes from here.
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/app_localizations.dart';
import 'core/router/app_router.dart';
import 'core/services/read_aloud_service.dart';
import 'core/state/settings_controller.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/read_aloud_button.dart';

class IlmiApp extends ConsumerWidget {
  const IlmiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final router = ref.watch(routerProvider);
    final a11y = settings.accessibility;
    // UC001 modes that are read outside the theme (status colours, fonts, read aloud).
    AppColors.colorSafe = a11y.colorSafe;
    AppFonts.readable = a11y.readableFont;
    AppFonts.arabic = settings.languageCode == 'ar';
    a11y.readAloud ? ReadAloudService.instance.enable() : ReadAloudService.instance.disable();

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
      theme: AppTheme.light(a11y: a11y),
      // UC001 BR01: accessibility modes applied app-wide.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(mq.textScaler.scale(1) * a11y.textScale),
            disableAnimations: mq.disableAnimations || a11y.reducesMotion,
            highContrast: mq.highContrast || a11y.highContrast,
          ),
          child: a11y.readAloud
              ? Stack(children: [
                  child!,
                  // Bottom start, above the tab bar and clear of the QR button (bottom end).
                  PositionedDirectional(
                    start: 16,
                    bottom: 120 + mq.padding.bottom,
                    child: ReadAloudButton(languageCode: settings.languageCode),
                  ),
                ])
              : child!,
        );
      },
    );
  }
}
