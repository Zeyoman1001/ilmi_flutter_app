import 'package:material_ui/material_ui.dart';

import '../../core/widgets/common.dart';

/// Shown while the stored session is restored; the router redirects away.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          IlmiLogo(size: 96),
          SizedBox(height: 32),
          SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5)),
        ])),
      );
}
