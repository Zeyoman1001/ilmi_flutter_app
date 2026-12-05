import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/state/auth_controller.dart';

/// Bottom navigation: Home, Updates, Explore, Family (adults only), Account.
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _familyBranch = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showFamily = ref.watch(authControllerProvider.select((s) => s.profile?.canManageFamily ?? false));
    // Visible tab index <-> shell branch index.
    final branches = [0, 1, 2, if (showFamily) _familyBranch, 4];
    final selected = branches.indexOf(shell.currentIndex).clamp(0, branches.length - 1);

    final items = <NavigationDestination>[
      NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: context.tr('nav.home')),
      NavigationDestination(icon: const Icon(Icons.campaign_outlined), selectedIcon: const Icon(Icons.campaign), label: context.tr('nav.updates')),
      NavigationDestination(icon: const Icon(Icons.explore_outlined), selectedIcon: const Icon(Icons.explore), label: context.tr('nav.explore')),
      if (showFamily)
        NavigationDestination(icon: const Icon(Icons.family_restroom_outlined), selectedIcon: const Icon(Icons.family_restroom), label: context.tr('nav.family')),
      NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: context.tr('nav.account')),
    ];

    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selected,
        destinations: items,
        onDestinationSelected: (i) {
          final branch = branches[i];
          shell.goBranch(branch, initialLocation: branch == shell.currentIndex);
        },
      ),
    );
  }
}
