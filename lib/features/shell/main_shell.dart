import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/state/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';
import '../account/account_widgets.dart' show showAcctQrSheet;

/// Floating navy bottom bar from the Figma design:
/// Home, Portfolio, Explore, Map, Tickets (branch order in app_router.dart),
/// plus the floating bottom-right QR button (signed-in visitors only).
class MainShell extends ConsumerWidget {
  const MainShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _tabs = [
    (icon: 'nav_home', label: 'nav.home'),
    (icon: 'nav_portfolio', label: 'nav.portfolio'),
    (icon: 'nav_explore', label: 'nav.explore'),
    (icon: 'nav_map', label: 'nav.map'),
    (icon: 'nav_tickets', label: 'nav.tickets'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qr = ref.watch(authControllerProvider.select((s) => s.isGuest ? null : s.profile?.qrCode));
    return Scaffold(
      body: shell,
      floatingActionButton: qr == null ? null : _QrButton(code: qr),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.navy500,
            borderRadius: BorderRadius.circular(AppRadius.m),
            boxShadow: [BoxShadow(color: AppColors.navy500.withValues(alpha: 0.24), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Row(children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: _NavItem(
                  icon: _tabs[i].icon,
                  label: context.tr(_tabs[i].label),
                  selected: shell.currentIndex == i,
                  onTap: () => shell.goBranch(i, initialLocation: i == shell.currentIndex),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Round navy QR button (Figma home variant with the bottom-right QR).
class _QrButton extends StatelessWidget {
  const _QrButton({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: context.tr('profile.qr'),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: AppColors.navy700.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Material(
            color: AppColors.navy500,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => showAcctQrSheet(context, code),
              child: const SizedBox(width: 64, height: 64, child: Center(child: SvgIcon('ic_qr', size: 28))),
            ),
          ),
        ),
      );
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onTap});
  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : Colors.white.withValues(alpha: 0.8);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.navy400 : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.s),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.s),
          onTap: onTap,
          child: SizedBox(
            height: 60,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              SvgIcon(icon, size: 24, color: selected ? Colors.white : Colors.white.withValues(alpha: 0.64)),
              const SizedBox(height: 4),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: color)),
            ]),
          ),
        ),
      ),
    );
  }
}
