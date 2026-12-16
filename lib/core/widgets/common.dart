import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../config/app_config.dart';
import '../l10n/app_localizations.dart';
import '../network/api_exception.dart';
import '../services/read_aloud_service.dart';
import '../state/settings_controller.dart';
import '../theme/app_colors.dart';
import '../utils/lookups.dart';

/// Figma asset folder (exported from the "UI ilmi app (EXT)" file).
const figmaAsset = 'assets/images/figma';

/// Single-colour SVG icon from [figmaAsset] (Figma icons are white strokes or
/// fills; the colour filter keeps their alpha, so duotone icons stay duotone).
class SvgIcon extends StatelessWidget {
  const SvgIcon(this.name, {super.key, this.size = 20, this.color = Colors.white});
  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        '$figmaAsset/$name.svg',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      );
}

/// ilmi brand mark: the Figma "logo sygnet" on a navy badge, or bare
/// (white) when [onDark] is true, as in the home header.
class IlmiLogo extends StatelessWidget {
  const IlmiLogo({super.key, this.size = 56, this.onDark = false});
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final mark = SvgPicture.asset('$figmaAsset/logo.svg', width: onDark ? size * 56 / 38 : size * 0.62);
    if (onDark) return SizedBox(height: size, child: mark);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: AppColors.navy500, borderRadius: BorderRadius.circular(size * 0.25)),
      alignment: Alignment.center,
      child: mark,
    );
  }
}

/// Primary button with a loading state.
class LoadingButton extends StatelessWidget {
  const LoadingButton({super.key, required this.label, required this.onPressed, this.loading = false, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.navy700))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              ]),
      );
}

/// Pinned bottom action area used by form screens (wireframes: button at the bottom).
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.divider))),
          child: child,
        ),
      );
}

/// Header for multi-step flows: back, title/subtitle, "n/4" chip and progress bar.
class StepHeader extends StatelessWidget implements PreferredSizeWidget {
  const StepHeader({super.key, required this.title, this.subtitle, this.step, this.total = 4, this.onBack});
  final String title;
  final String? subtitle;
  final int? step;
  final int total;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(84);

  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
          decoration: const BoxDecoration(color: AppColors.surface, border: Border(bottom: BorderSide(color: AppColors.divider))),
          child: Column(children: [
            Row(children: [
              IconButton(icon: const BackButtonIcon(), onPressed: onBack ?? () => Navigator.maybePop(context)),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  if (subtitle != null)
                    Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ]),
              ),
              if (step != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                  child: Text('$step/$total', style: const TextStyle(fontSize: 12, color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
                ),
            ]),
            const SizedBox(height: 10),
            if (step != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: step! / total,
                    minHeight: 5,
                    backgroundColor: AppColors.divider,
                    color: AppColors.primary,
                  ),
                ),
              ),
            const SizedBox(height: 10),
          ]),
        ),
      );
}

/// White rounded card with optional title (profile sections).
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, this.icon, required this.child, this.padding = const EdgeInsets.all(16), this.trailing});
  final String? title;
  final IconData? icon;
  final Widget child;
  final EdgeInsets padding;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: padding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (title != null) ...[
              Row(children: [
                if (icon != null) ...[Icon(icon, size: 18, color: AppColors.primary), const SizedBox(width: 8)],
                Expanded(child: Text(title!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                if (trailing != null) trailing!,
              ]),
              const SizedBox(height: 12),
            ],
            child,
          ]),
        ),
      );
}

/// "Label ............ Value" row; locked fields show a lock icon.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.label, required this.value, this.locked = true, this.last = false});
  final String label;
  final String value;
  final bool locked;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: AppColors.divider))),
        child: Row(children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          if (locked) ...[const SizedBox(width: 4), const Icon(Icons.lock_outline, size: 13, color: AppColors.textHint)],
          const SizedBox(width: 12),
          Expanded(
            child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        ]),
      );
}

/// Static avatar (ASM05). Replace icons with images in assets/avatars/ once delivered.
class AvatarView extends StatelessWidget {
  const AvatarView({super.key, this.avatarId, this.size = 56, this.onEdit});
  final int? avatarId;
  final double size;
  final VoidCallback? onEdit;

  static const _colors = [Color(0xFFE6E0F5), Color(0xFF1F9D8F), Color(0xFFF2A93B), Color(0xFF4A5A6A), Color(0xFF3FA34D)];
  static const _icons = [Icons.explore, Icons.school, Icons.rocket_launch, Icons.smart_toy, Icons.lightbulb];

  @override
  Widget build(BuildContext context) {
    final i = avatarId == null ? -1 : (avatarId! - 1) % _icons.length;
    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: i < 0 ? AppColors.primaryLight : _colors[i],
        borderRadius: BorderRadius.circular(size * 0.28),
        border: i < 0 ? Border.all(color: AppColors.primaryBorder) : null,
      ),
      child: Icon(i < 0 ? Icons.person_outline : _icons[i],
          size: size * 0.5, color: i < 0 ? AppColors.primary : (i == 0 ? AppColors.primaryDark : Colors.white)),
    );
    if (onEdit == null) return circle;
    return Stack(clipBehavior: Clip.none, children: [
      circle,
      PositionedDirectional(
        end: -4,
        bottom: -4,
        child: Material(
          color: AppColors.primary,
          shape: const CircleBorder(side: BorderSide(color: Colors.white, width: 2)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onEdit,
            child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.edit, size: 14, color: Colors.white)),
          ),
        ),
      ),
    ]);
  }
}

/// Avatar picker bottom sheet ("Choose your avatar").
Future<int?> showAvatarPicker(BuildContext context, int? current) => showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(ctx.tr('profile.chooseAvatar'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
              IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close)),
            ]),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final a in Lookups.avatars)
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.pop(ctx, a.id),
                    child: Container(
                      width: 96,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: a.id == current ? AppColors.primary : AppColors.border, width: a.id == current ? 2 : 1),
                      ),
                      child: Column(children: [
                        AvatarView(avatarId: a.id, size: 56),
                        const SizedBox(height: 6),
                        Text(a.name(ctx.lang), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ]),
                    ),
                  ),
              ],
            ),
          ]),
        ),
      ),
    );

/// Network image with a branded placeholder (CMS media).
class NetImage extends StatelessWidget {
  const NetImage(this.url, {super.key, this.height, this.width, this.radius = 0});
  final String url;
  final double? height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      width: width,
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [AppColors.primaryLight, Color(0xFFE3E8F2)]),
      ),
      child: const Icon(Icons.image_outlined, color: AppColors.primaryBorder, size: 36),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url.isEmpty
          ? placeholder
          : url.startsWith('assets/')
          ? Image.asset(url, height: height, width: width, fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder)
          : Image.network(url, height: height, width: width, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder,
              loadingBuilder: (_, child, p) => p == null ? child : placeholder),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.color = AppColors.primaryLight, this.textColor = AppColors.primaryDark, this.icon});
  final String text;
  final Color color;
  final Color textColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppRadius.s)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: textColor), const SizedBox(width: 4)],
          Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: textColor)),
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.icon = Icons.inbox_outlined, this.action});
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
              child: Icon(icon, size: 36, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}

/// Renders an AsyncValue with loading / retry (INF005 by default) / data states.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.data, this.onRetry, this.errorKey = 'INF005'});
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;
  final String errorKey;

  @override
  Widget build(BuildContext context) => value.when(
        data: data,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: e is AppException && (e.messageKey != 'ERR009' || e.hasBackendMessage)
              ? e.display(context.tr)
              : context.tr(errorKey),
          action: onRetry == null ? null : OutlinedButton(onPressed: onRetry, child: Text(context.tr('common.retry'))),
        ),
      );
}

// ---------------------------------------------------------------------------
// Messages
// ---------------------------------------------------------------------------
enum MessageKind { success, error, info }

void showMessage(BuildContext context, String key, {MessageKind kind = MessageKind.success, Map<String, String>? args}) {
  final settings = ProviderScope.containerOf(context, listen: false).read(settingsControllerProvider);
  final a11y = settings.accessibility;
  // A message right after a mode change comes before app.dart rebuilds; use the new palette already.
  AppColors.colorSafe = a11y.colorSafe;
  final color = switch (kind) {
    MessageKind.success => AppColors.success,
    MessageKind.error => AppColors.danger,
    MessageKind.info => AppColors.dark,
  };
  final text = context.tr(key, args);
  // Colourblind mode: the icon tells success from error without relying on colour.
  final icon = switch (kind) {
    MessageKind.success => Icons.check_circle_outline,
    MessageKind.error => Icons.error_outline,
    MessageKind.info => Icons.info_outline,
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      backgroundColor: color,
      // Cognitive / ADHD / blindness: the message stays until the user closes it.
      duration: a11y.persistentMessages ? const Duration(days: 1) : const Duration(seconds: 4),
      showCloseIcon: a11y.persistentMessages,
      content: a11y.colorSafe
          ? Row(children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 12),
              Expanded(child: Text(text)),
            ])
          : Text(text),
    ));
  // Text to voice mode: messages are spoken as well.
  if (a11y.readAloud) ReadAloudService.instance.speak([text], settings.languageCode);
}

/// Reduced motion (UC001 epilepsy / ADHD / cognitive modes, or the system
/// "remove animations" setting): animations finish at once.
Duration motion(BuildContext context, Duration d) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;

/// Shows any error thrown by a repository (GSR015: ERR009 for failures).
void showError(BuildContext context, Object e) {
  if (e is AppException) {
    // tr() returns an unknown key verbatim, so the backend's own message passes through.
    showMessage(context, e.display(context.tr), kind: MessageKind.error);
  } else {
    showMessage(context, 'ERR009', kind: MessageKind.error);
  }
}

/// SRS confirmation dialog (CONxxx). Returns true when confirmed.
Future<bool> confirm(
  BuildContext context,
  String messageKey, {
  String? title,
  String? confirmKey,
  bool destructive = false,
  IconData? icon,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: icon == null
          ? null
          : Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: destructive ? AppColors.dangerLight : AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: destructive ? AppColors.danger : AppColors.primary),
            ),
      title: title == null ? null : Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      content: Text(ctx.tr(messageKey), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowDirection: VerticalDirection.down,
      actionsOverflowButtonSpacing: 8,
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: destructive ? FilledButton.styleFrom(backgroundColor: AppColors.danger) : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr(confirmKey ?? 'common.confirm')),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.textPrimary, side: const BorderSide(color: AppColors.border)),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('common.cancel')),
          ),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// 4-digit OTP boxes (GSR018).
class OtpInput extends StatefulWidget {
  const OtpInput({super.key, required this.onCompleted, this.onChanged, this.hasError = false});
  final ValueChanged<String> onCompleted;
  final ValueChanged<String>? onChanged;
  final bool hasError;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final _ctrls = List.generate(AppConfig.otpLength, (_) => TextEditingController());
  final _nodes = List.generate(AppConfig.otpLength, (_) => FocusNode());

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  String get _code => _ctrls.map((c) => c.text).join();

  void _onChanged(int i, String v) {
    if (v.length > 1) {
      // Pasted code
      final digits = v.replaceAll(RegExp(r'\D'), '');
      for (var k = 0; k < _ctrls.length; k++) {
        _ctrls[k].text = k < digits.length ? digits[k] : '';
      }
      _nodes.last.requestFocus();
    } else if (v.isNotEmpty && i < _nodes.length - 1) {
      _nodes[i + 1].requestFocus();
    } else if (v.isEmpty && i > 0) {
      _nodes[i - 1].requestFocus();
    }
    widget.onChanged?.call(_code);
    if (_code.length == AppConfig.otpLength) widget.onCompleted(_code);
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _ctrls.length; i++)
              Container(
                width: 60,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                child: TextField(
                  controller: _ctrls[i],
                  focusNode: _nodes[i],
                  autofocus: i == 0,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    counterText: '',
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: widget.hasError ? AppColors.danger : AppColors.border),
                    ),
                  ),
                  onChanged: (v) => _onChanged(i, v),
                ),
              ),
          ],
        ),
      );
}
