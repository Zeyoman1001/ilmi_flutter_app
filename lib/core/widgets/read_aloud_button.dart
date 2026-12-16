import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../services/read_aloud_service.dart';
import '../theme/app_colors.dart';

/// Floating "Read aloud" button shown on every screen in Text to voice mode
/// (UC001). Tap to hear the screen; tap again to stop.
class ReadAloudButton extends StatelessWidget {
  const ReadAloudButton({super.key, required this.languageCode});
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final service = ReadAloudService.instance;
    return ValueListenableBuilder<bool>(
      valueListenable: service.speaking,
      builder: (context, speaking, _) {
        final label = context.tr(speaking ? 'a11y.stopReading' : 'a11y.readAloud');
        return Semantics(
          // Own node: without it the label merges into the full-screen root node.
          container: true,
          button: true,
          label: label,
          excludeSemantics: true,
          child: Material(
            color: AppColors.navy500,
            shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 2)),
            elevation: 6,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => speaking ? service.stop() : service.readScreen(languageCode),
              child: SizedBox(
                width: 56,
                height: 56,
                child: Icon(speaking ? Icons.stop_rounded : Icons.volume_up_rounded, color: Colors.white, size: 28),
              ),
            ),
          ),
        );
      },
    );
  }
}
