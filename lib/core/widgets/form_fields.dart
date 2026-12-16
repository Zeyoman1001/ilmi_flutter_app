import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../utils/lookups.dart';

/// Field label; mandatory fields get a (*) (GSR03).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.required = false, this.trailing});
  final String text;
  final bool required;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Expanded(
            child: Text.rich(TextSpan(
              text: text,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary),
              children: [
                if (required) const TextSpan(text: ' *', style: TextStyle(color: AppColors.primary)),
              ],
            )),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Validator returning a localization key; translated for display.
typedef KeyValidator = String? Function(String? value);

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.required = false,
    this.validator,
    this.keyboardType,
    this.obscure = false,
    this.suffix,
    this.prefixIcon,
    this.maxLength,
    this.maxLines = 1,
    this.enabled = true,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.inputFormatters,
    this.textInputAction,
    this.showCounter = false,
    this.initialValue,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final bool required;
  final KeyValidator? validator;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? suffix;
  final IconData? prefixIcon;
  final int? maxLength;
  final int maxLines;
  final bool enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final bool showCounter;
  final String? initialValue;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FieldLabel(label, required: required),
        TextFormField(
          controller: controller,
          initialValue: initialValue,
          obscureText: obscure,
          keyboardType: keyboardType,
          maxLength: maxLength ?? (maxLines > 1 ? 2500 : 250), // GSR04 / GSR05
          maxLines: obscure ? 1 : maxLines,
          enabled: enabled,
          readOnly: readOnly,
          onTap: onTap,
          onChanged: onChanged,
          inputFormatters: inputFormatters,
          textInputAction: textInputAction,
          validator: validator == null
              ? null
              : (v) {
                  final key = validator!(v);
                  return key == null ? null : l.t(key);
                },
          decoration: InputDecoration(
            hintText: hint,
            helperText: helper,
            helperMaxLines: 2,
            errorMaxLines: 3,
            counterText: showCounter ? null : '',
            suffixIcon: suffix,
            prefixIcon: prefixIcon == null ? null : Icon(prefixIcon, size: 20, color: AppColors.textHint),
          ),
        ),
      ]),
    );
  }
}

class PasswordField extends StatefulWidget {
  const PasswordField({super.key, required this.label, required this.controller, this.validator, this.helper, this.required = true});
  final String label;
  final TextEditingController controller;
  final KeyValidator? validator;
  final String? helper;
  final bool required;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => AppTextField(
        label: widget.label,
        controller: widget.controller,
        required: widget.required,
        obscure: _hidden,
        helper: widget.helper,
        validator: widget.validator,
        prefixIcon: Icons.lock_outline,
        suffix: IconButton(
          tooltip: context.tr(_hidden ? 'password.show' : 'password.hide'),
          icon: Icon(_hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      );
}

/// GSR017: country code from DDL03 + national number validated per country.
class MobileField extends StatelessWidget {
  const MobileField({
    super.key,
    required this.countryId,
    required this.onCountryChanged,
    required this.controller,
    this.validator,
    this.required = true,
  });

  final int countryId;
  final ValueChanged<int> onCountryChanged;
  final TextEditingController controller;
  final KeyValidator? validator;
  final bool required;

  @override
  Widget build(BuildContext context) {
    final c = Lookups.countryById(countryId);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      FieldLabel(context.tr('field.mobile'), required: required),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 118,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              final picked = await showModalBottomSheet<int>(
                context: context,
                isScrollControlled: true,
                builder: (_) => _CountryPicker(selected: countryId),
              );
              if (picked != null) onCountryChanged(picked);
            },
            child: InputDecorator(
              decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 15)),
              child: Row(children: [
                Expanded(child: Text(c.callingCode, textDirection: TextDirection.ltr)),
                const Icon(Icons.expand_more, size: 18, color: AppColors.textSecondary),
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
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(c.maxLength)],
            validator: validator == null ? null : (v) => _tr(context, validator!(v)),
            decoration: InputDecoration(hintText: c.example, errorMaxLines: 3),
          ),
        ),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 16),
        child: Text(context.tr('field.mobileHelp', {'example': '${c.callingCode} ${c.example}'}),
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ),
    ]);
  }

  String? _tr(BuildContext context, String? key) => key == null ? null : context.tr(key);
}

class _CountryPicker extends StatefulWidget {
  const _CountryPicker({required this.selected});
  final int selected;
  @override
  State<_CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends State<_CountryPicker> {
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
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: context.tr('field.countryCode')),
              onChanged: (v) => setState(() => _q = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, i) {
                final c = items[i];
                return ListTile(
                  title: Text(c.name(lang)),
                  trailing: Text(c.callingCode, textDirection: TextDirection.ltr),
                  selected: c.id == widget.selected,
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

/// Date of birth picker (Gregorian only - GSR08).
class DateField extends FormField<DateTime> {
  DateField({
    super.key,
    required String label,
    required DateTime? value,
    required ValueChanged<DateTime> onChanged,
    String? Function(DateTime?)? validatorKey,
    String? helper,
    bool required = true,
    DateTime? firstDate,
    DateTime? lastDate,
  }) : super(
          initialValue: value,
          validator: validatorKey,
          builder: (state) {
            final context = state.context;
            final err = state.errorText;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FieldLabel(label, required: required),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: state.value ?? DateTime(now.year - 18),
                      firstDate: firstDate ?? DateTime(1900),
                      lastDate: lastDate ?? now,
                    );
                    if (picked != null) {
                      state.didChange(picked);
                      onChanged(picked);
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      errorText: err == null ? null : context.tr(err),
                      errorMaxLines: 3,
                      helperText: helper,
                      helperMaxLines: 2,
                      suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                    child: Text(
                      state.value == null ? 'dd/mm/yyyy' : DateFormat('dd/MM/yyyy').format(state.value!),
                      style: TextStyle(color: state.value == null ? AppColors.textHint : AppColors.textPrimary),
                    ),
                  ),
                ),
              ]),
            );
          },
        );
}

/// Optional gender list: (Not Selected) / Male / Female (GSR010).
class GenderField extends StatelessWidget {
  const GenderField({super.key, required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FieldLabel(context.tr('field.gender')),
          DropdownButtonFormField<String?>(
            initialValue: value,
            onChanged: onChanged,
            items: [
              DropdownMenuItem(value: null, child: Text(context.tr('common.preferNotToSay'))),
              DropdownMenuItem(value: 'Male', child: Text(context.tr('common.male'))),
              DropdownMenuItem(value: 'Female', child: Text(context.tr('common.female'))),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(context.tr('common.optional'), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ),
        ]),
      );
}

/// Checkbox tile used in registration (terms, newsletter, accessibility).
class CheckTile extends StatelessWidget {
  const CheckTile({super.key, required this.value, required this.onChanged, required this.title, this.subtitle, this.required = false, this.error = false});
  final bool value;
  final ValueChanged<bool> onChanged;
  final String title;
  final String? subtitle;
  final bool required;
  final bool error;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 24,
              width: 24,
              child: Checkbox(
                value: value,
                onChanged: (v) => onChanged(v ?? false),
                side: BorderSide(color: error ? AppColors.danger : AppColors.border, width: 1.5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text.rich(TextSpan(text: title, children: [
                  if (required) const TextSpan(text: ' *', style: TextStyle(color: AppColors.primary)),
                ])),
                if (subtitle != null)
                  Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ]),
            ),
          ]),
        ),
      );
}
