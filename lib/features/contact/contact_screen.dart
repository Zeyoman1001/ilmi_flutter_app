import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/state/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/lookups.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';
import '../../data/models/support_models.dart';
import 'support_widgets.dart';

/// UC019 Contact us: submit a support ticket. Registered users get their
/// name, email and mobile auto-filled.
class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({super.key});
  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen> {
  final _form = GlobalKey<FormState>();
  final _t = TicketRequest();
  final _title = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _mobile = TextEditingController();
  final _description = TextEditingController();
  bool _loading = false;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    final p = ref.read(authControllerProvider).profile;
    if (p != null) {
      _first.text = p.firstName;
      _last.text = p.lastName;
      _email.text = p.email;
      final e164 = p.mobileE164;
      if (e164 != null) {
        // Longest calling code first so "+9665..." doesn't match a shorter code.
        final countries = [...Lookups.countries]..sort((a, b) => b.callingCode.length.compareTo(a.callingCode.length));
        final c = countries.where((c) => e164.startsWith(c.callingCode)).firstOrNull;
        if (c != null) {
          _t.mobileCountryId = c.id;
          _mobile.text = e164.substring(c.callingCode.length);
        }
      }
    }
  }

  @override
  void dispose() {
    for (final c in [_title, _first, _last, _email, _mobile, _description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _addFiles() async {
    if (_t.attachments.length >= AppConfig.maxAttachments) {
      return showMessage(context, 'validation.maxFiles', kind: MessageKind.error);
    }
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: AppConfig.allowedAttachmentExtensions,
    );
    if (result == null || !mounted) return;
    String? error;
    setState(() {
      for (final f in result.files) {
        final ext = (f.extension ?? '').toLowerCase();
        if (!AppConfig.allowedAttachmentExtensions.contains(ext) || f.size > AppConfig.maxAttachmentBytes) {
          error = 'validation.fileType';
        } else if (_t.attachments.any((a) => a.name == f.name && a.size == f.size)) {
          error = 'validation.duplicateFile';
        } else if (_t.attachments.length >= AppConfig.maxAttachments) {
          error = 'validation.maxFiles';
        } else {
          _t.attachments.add(TicketAttachment(name: f.name, path: f.path ?? '', size: f.size));
          _dirty = true;
        }
      }
    });
    if (error != null) showMessage(context, error!, kind: MessageKind.error);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) {
      showMessage(context, 'GSR06', kind: MessageKind.error);
      return;
    }
    _t
      ..title = _title.text.trim()
      ..firstName = _first.text.trim()
      ..lastName = _last.text.trim()
      ..email = _email.text.trim()
      ..mobileNationalNumber = _mobile.text.trim()
      ..description = _description.text.trim();
    setState(() => _loading = true);
    try {
      final number = await ref.read(supportRepositoryProvider).submit(_t);
      if (!mounted) return;
      await showSupportSheet<void>(
        context,
        title: context.tr('support.contact.sent'),
        body: (ctx) => Column(children: [
          Container(
            width: 120,
            height: 120,
            decoration: const BoxDecoration(color: AppColors.seablue100, shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, size: 64, color: AppColors.navy500),
          ),
          const SizedBox(height: 24),
          Text(ctx.tr('INF009', {'n': number}),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.5)),
        ]),
        footer: (ctx) => [
          SupportSheetButton(label: ctx.tr('common.done'), onPressed: () => Navigator.pop(ctx)),
        ],
      );
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _size(int bytes) =>
      bytes >= 1024 * 1024 ? '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB' : '${(bytes / 1024).ceil()} KB';

  @override
  Widget build(BuildContext context) {
    final registered = !ref.watch(authControllerProvider).isGuest;
    final lang = context.lang;
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await confirm(context, 'CON006') && context.mounted) context.pop(); // CON006
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: AppColors.surface,
          body: Column(children: [
            SupportHeader(title: context.tr('contact.title'), subtitle: context.tr('contact.subtitle')),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: Form(
                  key: _form,
                  onChanged: () => _dirty = true,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    FieldLabel(context.tr('contact.type'), required: true),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: DropdownButtonFormField<int>(
                        initialValue: _t.ticketTypeId,
                        hint: Text(context.tr('contact.typeHint')),
                        items: [
                          for (final t in ref.watch(ticketTypesProvider).valueOrNull ?? Lookups.ticketTypes)
                            DropdownMenuItem(value: t.id, child: Text(t.name(lang)))
                        ],
                        onChanged: (v) => setState(() => _t.ticketTypeId = v),
                        validator: (v) => v == null ? context.tr('GSR06') : null,
                      ),
                    ),
                    AppTextField(
                      label: context.tr('contact.titleField'),
                      controller: _title,
                      required: true,
                      hint: context.tr('contact.titleHint'),
                      maxLength: 100,
                      validator: Validators.required,
                    ),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: AppTextField(
                          label: context.tr('field.firstName'),
                          controller: _first,
                          required: true,
                          readOnly: registered,
                          maxLength: 250,
                          validator: Validators.name,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTextField(
                          label: context.tr('field.lastName'),
                          controller: _last,
                          required: true,
                          readOnly: registered,
                          maxLength: 250,
                          validator: Validators.name,
                        ),
                      ),
                    ]),
                    AppTextField(
                      label: context.tr('field.email'),
                      controller: _email,
                      required: true,
                      readOnly: registered,
                      keyboardType: TextInputType.emailAddress,
                      maxLength: 250,
                      validator: Validators.email,
                    ),
                    MobileField(
                      countryId: _t.mobileCountryId,
                      onCountryChanged: (id) => setState(() => _t.mobileCountryId = id),
                      controller: _mobile,
                      validator: (v) => Validators.mobile(v, _t.mobileCountryId),
                    ),
                    AppTextField(
                      label: context.tr('contact.description'),
                      controller: _description,
                      required: true,
                      hint: context.tr('contact.descriptionHint'),
                      maxLines: 6,
                      maxLength: 2500,
                      showCounter: true,
                      validator: Validators.required,
                    ),
                    FieldLabel(context.tr('contact.attachments')),
                    Text(context.tr('contact.attachmentsHint'),
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                    const SizedBox(height: 12),
                    for (final a in _t.attachments)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(AppRadius.s),
                        ),
                        child: Row(children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                                color: AppColors.seablue100, borderRadius: BorderRadius.circular(AppRadius.xs)),
                            child: const Icon(Icons.insert_drive_file_outlined, size: 20, color: AppColors.navy500),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(a.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppFonts.heading(14, color: AppColors.navy500)),
                              const SizedBox(height: 2),
                              Text(_size(a.size), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ]),
                          ),
                          IconButton(
                            tooltip: context.tr('common.delete'),
                            icon: const Icon(Icons.close, size: 20, color: AppColors.navy500),
                            onPressed: () => setState(() => _t.attachments.remove(a)),
                          ),
                        ]),
                      ),
                    const SizedBox(height: 4),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: AppColors.navy500,
                        side: const BorderSide(color: AppColors.navy500),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.s)),
                        textStyle: AppFonts.heading(14),
                      ),
                      icon: const Icon(Icons.attach_file, size: 20),
                      label: Text(
                          '${context.tr('contact.addAttachment').toUpperCase()} (${_t.attachments.length}/${AppConfig.maxAttachments})'),
                      onPressed: _t.attachments.length >= AppConfig.maxAttachments ? null : _addFiles,
                    ),
                  ]),
                ),
              ),
            ),
          ]),
          bottomNavigationBar: BottomAction(
            child:
                LoadingButton(label: context.tr('contact.submit').toUpperCase(), loading: _loading, onPressed: _submit),
          ),
        ),
      ),
    );
  }
}
