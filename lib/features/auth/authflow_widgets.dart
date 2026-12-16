import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/lookups.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart' show KeyValidator;

/// Building blocks for the Figma "Registration | Login | Onboarding" flows
/// (Create account, Reset password, OTP, Enable quick login).

// Figma tokens used by the auth flow.
const _fieldBorder = Color(0xFFBAC6CF); // border/bordersecondarydefault
const _textSecondary = Color(0xFF42596B); // colors/text/textsecondary
const _actionSecondary = Color(0x14022B4B); // surface/actionsecondarydefault
const _progressOff = Color(0x14022B4B); // alphablack/10

/// Top bar: round back / close buttons, centred uppercase title and an
/// optional segmented progress bar (lavender).
class AuthFlowHeader extends StatelessWidget implements PreferredSizeWidget {
  const AuthFlowHeader({
    super.key,
    this.title,
    this.step,
    this.total = 4,
    this.onBack,
    this.onClose,
    this.showBack = true,
  });

  final String? title;
  final int? step;
  final int total;
  final VoidCallback? onBack;
  final VoidCallback? onClose;
  final bool showBack;

  @override
  Size get preferredSize => Size.fromHeight(step == null ? 56 : 82);

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return SafeArea(
      bottom: false,
      child: ColoredBox(
        color: AppColors.surface,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                SizedBox(
                  width: tapSize(context),
                  child: showBack
                      ? _RoundButton(
                          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                          onTap: onBack ?? () => Navigator.maybePop(context),
                          child: Transform.flip(flipX: rtl, child: const SvgIcon('auth_arrow_left', color: AppColors.navy500)),
                        )
                      : null,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      (title ?? '').toUpperCase(),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.heading(14, color: AppColors.navy500, height: 20 / 14),
                    ),
                  ),
                ),
                SizedBox(
                  width: tapSize(context),
                  child: onClose == null
                      ? null
                      : _RoundButton(
                          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                          onTap: onClose!,
                          child: const SvgIcon('auth_close', color: AppColors.navy500),
                        ),
                ),
              ]),
            ),
          ),
          if (step != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Row(children: [
                for (var i = 0; i < total; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: AnimatedContainer(
                      duration: motion(context, const Duration(milliseconds: 250)),
                      height: 6,
                      decoration: BoxDecoration(
                        color: i < step! ? AppColors.lavender400 : _progressOff,
                        borderRadius: BorderRadius.circular(200),
                      ),
                    ),
                  ),
                ],
              ]),
            ),
        ]),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.child, required this.onTap, required this.tooltip});
  final Widget child;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: _actionSecondary,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox.square(dimension: tapSize(context), child: Center(child: child)),
          ),
        ),
      );
}

/// Centred heading + description ("Question Container").
class AuthQuestion extends StatelessWidget {
  const AuthQuestion({super.key, required this.title, this.subtitle, this.extra});
  final String title;
  final String? subtitle;
  final Widget? extra;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title,
              textAlign: TextAlign.center,
              style: AppFonts.heading(24, color: AppColors.navy500, height: 1.1).copyWith(letterSpacing: -0.5)),
          if (subtitle != null) ...[
            const SizedBox(height: 12),
            Text(subtitle!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.5, color: _textSecondary)),
          ],
          if (extra != null) extra!,
        ]),
      );
}

/// Pinned bottom CTA area (Figma "bottomBar": no divider, 16px sides).
class AuthBottomBar extends StatelessWidget {
  const AuthBottomBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: child),
      );
}

/// Outlined Figma input decoration with a floating label (red * when required).
InputDecoration authDecoration(
  BuildContext context, {
  String? label,
  bool required = false,
  String? hint,
  String? helper,
  String? error,
  Widget? suffix,
  Widget? prefix,
  bool alwaysFloat = false,
}) {
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.s),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    label: label == null
        ? null
        : Text.rich(TextSpan(text: label, children: [
            if (required) TextSpan(text: ' *', style: TextStyle(color: AppColors.requiredMark)),
          ])),
    floatingLabelBehavior: alwaysFloat ? FloatingLabelBehavior.always : FloatingLabelBehavior.auto,
    labelStyle: const TextStyle(fontSize: 16, color: _textSecondary),
    floatingLabelStyle: WidgetStateTextStyle.resolveWith((s) => TextStyle(
          fontSize: 14,
          color: s.contains(WidgetState.error) ? AppColors.danger : _textSecondary,
        )),
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 16, color: _textSecondary),
    helperText: helper,
    helperMaxLines: 2,
    helperStyle: const TextStyle(fontSize: 12, color: _textSecondary),
    errorText: error,
    errorMaxLines: 3,
    counterText: '',
    suffixIcon: suffix,
    prefixIcon: prefix,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: border(_fieldBorder),
    enabledBorder: border(_fieldBorder),
    disabledBorder: border(AppColors.divider),
    focusedBorder: border(AppColors.navy500, 1.5),
  );
}

/// Text field with the Figma look; [validator] returns a localization key.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.label,
    this.controller,
    this.required = false,
    this.helper,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.maxLength = 250, // GSR04
    this.enabled = true,
    this.readOnly = false,
    this.obscure = false,
    this.suffix,
  });

  final String label;
  final TextEditingController? controller;
  final bool required;
  final String? helper;
  final KeyValidator? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLength;
  final bool enabled;
  final bool readOnly;
  final bool obscure;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          controller: controller,
          enabled: enabled,
          readOnly: readOnly,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          maxLength: maxLength,
          style: TextStyle(fontSize: 16, color: enabled ? AppColors.navy500 : AppColors.textSecondary),
          validator: validator == null
              ? null
              : (v) {
                  final key = validator!(v);
                  return key == null ? null : context.tr(key);
                },
          decoration: authDecoration(context, label: label, required: required, helper: helper, suffix: suffix),
        ),
      );
}

class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({super.key, required this.label, required this.controller, this.validator, this.helper});
  final String label;
  final TextEditingController controller;
  final KeyValidator? validator;
  final String? helper;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => AuthTextField(
        label: widget.label,
        controller: widget.controller,
        required: true,
        obscure: _hidden,
        helper: widget.helper,
        validator: widget.validator,
        suffix: IconButton(
          tooltip: context.tr(_hidden ? 'password.show' : 'password.hide'),
          icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 22, color: AppColors.iconSecondary),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      );
}

/// Date of birth (Gregorian only - GSR08) with the Figma field look.
class AuthDateField extends FormField<DateTime> {
  AuthDateField({
    super.key,
    required String label,
    required DateTime? value,
    required ValueChanged<DateTime> onChanged,
    String? Function(DateTime?)? validatorKey,
    bool required = true,
    DateTime? lastDate,
  }) : super(
          initialValue: value,
          validator: validatorKey,
          builder: (state) {
            final context = state.context;
            final err = state.errorText;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.s),
                onTap: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: state.value ?? DateTime(now.year - 18),
                    firstDate: DateTime(1900),
                    lastDate: lastDate ?? now,
                  );
                  if (picked != null) {
                    state.didChange(picked);
                    onChanged(picked);
                  }
                },
                child: InputDecorator(
                  isEmpty: state.value == null,
                  decoration: authDecoration(
                    context,
                    label: label,
                    required: required,
                    error: err == null ? null : context.tr(err),
                    suffix: const Icon(Icons.calendar_today_outlined, size: 20, color: AppColors.iconSecondary),
                  ),
                  child: Text(
                    state.value == null ? '' : DateFormat('dd/MM/yyyy').format(state.value!),
                    style: const TextStyle(fontSize: 16, color: AppColors.navy500),
                  ),
                ),
              ),
            );
          },
        );
}

/// GSR017: country code (DDL03) dropdown + national number, Figma layout.
class AuthMobileField extends StatelessWidget {
  const AuthMobileField({
    super.key,
    required this.countryId,
    required this.onCountryChanged,
    required this.controller,
    this.validator,
  });

  final int countryId;
  final ValueChanged<int> onCountryChanged;
  final TextEditingController controller;
  final KeyValidator? validator;

  @override
  Widget build(BuildContext context) {
    final c = Lookups.countryById(countryId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 133,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.s),
              onTap: () async {
                final picked = await showModalBottomSheet<int>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => _CountrySheet(selected: countryId),
                );
                if (picked != null) onCountryChanged(picked);
              },
              child: InputDecorator(
                decoration: authDecoration(context, label: context.tr('field.countryCode'), alwaysFloat: true),
                child: Row(children: [
                  Expanded(
                    child: Text(c.callingCode,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(fontSize: 16, color: AppColors.navy500)),
                  ),
                  const SvgIcon('auth_arrow_down', size: 24, color: AppColors.iconSecondary),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextFormField(
              controller: controller,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontSize: 16, color: AppColors.navy500),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(c.maxLength)],
              validator: validator == null
                  ? null
                  : (v) {
                      final key = validator!(v);
                      return key == null ? null : context.tr(key);
                    },
              decoration: authDecoration(context, label: context.tr('field.mobile'), required: true),
            ),
          ),
        ]),
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 4, start: 16),
          child: Text(context.tr('field.mobileHelp', {'example': '${c.callingCode} ${c.example}'}),
              style: const TextStyle(fontSize: 12, color: _textSecondary)),
        ),
      ]),
    );
  }
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet({required this.selected});
  final int selected;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final items = Lookups.countries
        .where((c) => _q.isEmpty || c.name(lang).toLowerCase().contains(_q) || c.callingCode.contains(_q))
        .toList();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              autofocus: true,
              decoration: authDecoration(
                context,
                hint: context.tr('field.countryCode'),
                prefix: const Icon(Icons.search, color: AppColors.iconSecondary),
              ),
              onChanged: (v) => setState(() => _q = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, i) {
                final c = items[i];
                final selected = c.id == widget.selected;
                return ListTile(
                  title: Text(c.name(lang),
                      style: TextStyle(fontSize: 16, color: AppColors.navy500, fontWeight: selected ? FontWeight.w700 : FontWeight.w400)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(c.callingCode, textDirection: TextDirection.ltr, style: const TextStyle(color: _textSecondary)),
                    if (selected) ...[const SizedBox(width: 8), const Icon(Icons.check, size: 20, color: AppColors.navy500)],
                  ]),
                  onTap: () => Navigator.pop(context, c.id),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

/// Optional gender (GSR010) as two Figma tiles with radios; tapping the
/// selected tile clears it again (= not selected).
class AuthGenderTiles extends StatelessWidget {
  const AuthGenderTiles({super.key, required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
            child: Text('${context.tr('field.gender')} (${context.tr('common.optional')})',
                style: const TextStyle(fontSize: 14, color: _textSecondary)),
          ),
          Row(children: [
            Expanded(child: _tile(context, 'Male', 'auth_male', 'common.male')),
            const SizedBox(width: 8),
            Expanded(child: _tile(context, 'Female', 'auth_female', 'common.female')),
          ]),
        ]),
      );

  Widget _tile(BuildContext context, String v, String icon, String labelKey) {
    final selected = value == v;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.s),
          side: BorderSide(color: selected ? AppColors.navy500 : _fieldBorder, width: selected ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(selected ? null : v),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SvgIcon(icon, size: 24, color: AppColors.navy700),
                  const SizedBox(height: 4),
                  Text(context.tr(labelKey), style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.navy500)),
                ]),
              ),
              AuthRadioDot(selected: selected),
            ]),
          ),
        ),
      ),
    );
  }
}

class AuthRadioDot extends StatelessWidget {
  const AuthRadioDot({super.key, required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: motion(context, const Duration(milliseconds: 150)),
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: selected ? AppColors.navy500 : AppColors.iconSecondary, width: selected ? 6 : 1.5),
        ),
      );
}

/// Checkbox + text row (Figma "Checkbox and Text container").
class AuthCheckRow extends StatelessWidget {
  const AuthCheckRow({
    super.key,
    required this.value,
    required this.onChanged,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.required = false,
    this.error = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? title;
  final Widget? titleWidget;
  final String? subtitle;
  final bool required;
  final bool error;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xs),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.xxs)),
                side: BorderSide(color: error ? AppColors.danger : AppColors.iconSecondary, width: 1.5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  titleWidget ??
                      Text.rich(TextSpan(
                        text: title,
                        style: const TextStyle(fontSize: 14, height: 20 / 14, color: _textSecondary),
                        children: [
                          if (required) TextSpan(text: ' *', style: TextStyle(color: AppColors.requiredMark)),
                        ],
                      )),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                    ),
                ]),
              ),
            ),
          ]),
        ),
      );
}

/// Bordered white panel used for grouped options (accessibility).
class AuthPanel extends StatelessWidget {
  const AuthPanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.s),
          border: Border.all(color: _fieldBorder),
        ),
        child: child,
      );
}

/// Underlined uppercase text link (Figma "RESEND CODE", "SKIP", ...).
class AuthTextLink extends StatelessWidget {
  const AuthTextLink({super.key, required this.label, required this.onTap, this.size = 12});
  final String label;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null ? AppColors.iconSecondary : AppColors.navy500;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Center(
            widthFactor: 1,
            child: Text(
              label.toUpperCase(),
              style: AppFonts.heading(size, color: color, height: 20 / 12).copyWith(
                decoration: TextDecoration.underline,
                decorationColor: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 4-digit OTP boxes (GSR018) in the Figma size (80 x 90). Same input
/// behaviour as [OtpInput]: auto-advance, backspace to previous, paste.
class AuthOtpBoxes extends StatefulWidget {
  const AuthOtpBoxes({super.key, required this.onCompleted, this.onChanged, this.hasError = false});
  final ValueChanged<String> onCompleted;
  final ValueChanged<String>? onChanged;
  final bool hasError;

  @override
  State<AuthOtpBoxes> createState() => _AuthOtpBoxesState();
}

class _AuthOtpBoxesState extends State<AuthOtpBoxes> {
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
  Widget build(BuildContext context) {
    final border = widget.hasError ? AppColors.danger : _fieldBorder;
    OutlineInputBorder outline(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.s),
          borderSide: BorderSide(color: c, width: w),
        );
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(children: [
        for (var i = 0; i < _ctrls.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 90,
              child: TextField(
                controller: _ctrls[i],
                focusNode: _nodes[i],
                autofocus: i == 0,
                expands: true,
                maxLines: null,
                textAlign: TextAlign.center,
                textAlignVertical: TextAlignVertical.center,
                keyboardType: TextInputType.number,
                style: AppFonts.heading(20, color: AppColors.navy500),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                  border: outline(border),
                  enabledBorder: outline(border),
                  focusedBorder: outline(widget.hasError ? AppColors.danger : AppColors.navy500, 1.5),
                ),
                onChanged: (v) => _onChanged(i, v),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}
