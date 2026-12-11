import 'package:material_ui/material_ui.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';

/// Placeholder for bottom tabs that exist in the Figma design but are outside
/// the Phase 1 SRS (Portfolio, Map, Tickets).
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.titleKey});
  final String titleKey;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr(titleKey)), automaticallyImplyLeading: false),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(color: AppColors.seablue100, shape: BoxShape.circle),
                child: const Icon(Icons.rocket_launch_outlined, size: 40, color: AppColors.navy500),
              ),
              const SizedBox(height: 20),
              Text(context.tr('soon.title'), style: AppFonts.heading(24)),
              const SizedBox(height: 8),
              Text(context.tr('soon.body'),
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppColors.textSecondary)),
            ]),
          ),
        ),
      );
}
