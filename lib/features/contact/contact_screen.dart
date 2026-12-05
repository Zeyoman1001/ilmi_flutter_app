import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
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
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: AppColors.success, size: 48),
          content: Text(ctx.tr('INF009', {'n': number}), textAlign: TextAlign.center),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.tr('common.done')))],
        ),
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
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 76,
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(context.tr('contact.title'), style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(context.tr('contact.subtitle'), style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ]),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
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
                    items: [for (final t in Lookups.ticketTypes) DropdownMenuItem(value: t.id, child: Text(t.name(lang)))],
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
                Text(context.tr('contact.attachmentsHint'), style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                const SizedBox(height: 8),
                for (final a in _t.attachments)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      dense: true,
                      leading: const Icon(Icons.insert_drive_file_outlined, color: AppColors.primary),
                      title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(_size(a.size)),
                      trailing: IconButton(
                        tooltip: context.tr('common.delete'),
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _t.attachments.remove(a)),
                      ),
                    ),
                  ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.attach_file),
                  label: Text('${context.tr('contact.addAttachment')} (${_t.attachments.length}/${AppConfig.maxAttachments})'),
                  onPressed: _t.attachments.length >= AppConfig.maxAttachments ? null : _addFiles,
                ),
              ]),
            ),
          ),
        ),
        bottomNavigationBar: BottomAction(
          child: LoadingButton(label: context.tr('contact.submit'), loading: _loading, onPressed: _submit),
        ),
      ),
    );
  }
}
