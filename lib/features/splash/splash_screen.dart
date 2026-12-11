import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

/// Shown while the stored session is restored; the router redirects away.
/// Figma "Splash" page (frames 1-3): lime background with the yellow brand
/// shapes, ilmi badge in the centre.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  static const _shape = Color(0xFFF9F021);

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: AppColors.lime400,
          body: LayoutBuilder(builder: (context, c) {
            // Shapes are laid out on the 392x848 Figma frame and scaled.
            final sx = c.maxWidth / 392;
            final sy = c.maxHeight / 848;
            return Stack(children: [
              PositionedDirectional(
                start: -20 * sx,
                top: 300 * sy,
                child: Transform.rotate(
                  angle: -10 * math.pi / 180,
                  child: Container(
                    width: 110 * sx,
                    height: 230 * sy,
                    decoration: BoxDecoration(color: _shape, borderRadius: BorderRadius.circular(AppRadius.xs)),
                  ),
                ),
              ),
              PositionedDirectional(
                end: -40 * sx,
                top: 300 * sy,
                child: Transform.rotate(
                  angle: 30 * math.pi / 180,
                  child: ClipOval(child: Container(width: 130 * sx, height: 250 * sy, color: _shape)),
                ),
              ),
              Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const IlmiLogo(size: 120),
                  const SizedBox(height: 40),
                  Semantics(
                    label: context.tr('entry.loading'),
                    child: const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.navy500),
                    ),
                  ),
                ]),
              ),
            ]);
          }),
        ),
      );
}
