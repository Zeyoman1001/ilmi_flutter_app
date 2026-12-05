import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/providers.dart';
import '../../core/state/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_fields.dart';

/// UC014 Link a dependent via QR scan or manual code (10 chars, [0-9A-Z]).
class LinkProfileScreen extends ConsumerStatefulWidget {
  const LinkProfileScreen({super.key});
  @override
  ConsumerState<LinkProfileScreen> createState() => _LinkProfileScreenState();
}

class _LinkProfileScreenState extends ConsumerState<LinkProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  bool _scanning = false;
  bool _loading = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _link(String raw) async {
    final code = raw.trim().toUpperCase();
    final err = Validators.qrCode(code);
    if (err != null) return showMessage(context, err, kind: MessageKind.error); // ERR012
    setState(() {
      _loading = true;
      _scanning = false;
    });
    try {
      await ref.read(familyRepositoryProvider).linkByQrCode(code);
      await ref.read(authControllerProvider.notifier).refreshProfile();
      if (!mounted) return;
      showMessage(context, 'INF007');
      context.pop();
    } catch (e) {
      if (mounted) showError(context, e); // ERR012 / ERR013 / ERR014
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: Text(context.tr('family.linkTitle')),
            bottom: TabBar(tabs: [
              Tab(icon: const Icon(Icons.qr_code_scanner), text: context.tr('family.scanQr')),
              Tab(icon: const Icon(Icons.keyboard), text: context.tr('family.enterCode')),
            ]),
          ),
          body: Stack(children: [
            TabBarView(children: [_scanTab(), _codeTab()]),
            if (_loading) const ColoredBox(color: Colors.black26, child: Center(child: CircularProgressIndicator())),
          ]),
        ),
      );

  Widget _scanTab() => ListView(padding: const EdgeInsets.all(24), children: [
        Text(context.tr('family.linkSubtitle'), style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 16),
        AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: _scanning
                ? MobileScanner(
                    onDetect: (capture) {
                      final value = capture.barcodes.firstOrNull?.rawValue;
                      if (value != null && !_loading) {
                        HapticFeedback.mediumImpact();
                        _link(value);
                      }
                    },
                  )
                : Container(
                    color: AppColors.dark,
                    child: const Icon(Icons.qr_code_2, size: 120, color: Colors.white24),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Text(context.tr('family.scanHint'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 16),
        FilledButton.icon(
          icon: Icon(_scanning ? Icons.stop : Icons.camera_alt_outlined),
          label: Text(_scanning ? context.tr('common.cancel') : context.tr('family.startScanning')),
          onPressed: () => setState(() => _scanning = !_scanning),
        ),
      ]);

  Widget _codeTab() => SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            AppTextField(
              label: context.tr('family.enterCode'),
              controller: _code,
              required: true,
              hint: context.tr('family.codeHint'),
              maxLength: 10,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9A-Za-z]')),
                TextInputFormatter.withFunction((_, v) => v.copyWith(text: v.text.toUpperCase())),
              ],
              validator: Validators.qrCode,
            ),
            const SizedBox(height: 8),
            LoadingButton(
              label: context.tr('family.linkBtn'),
              loading: _loading,
              onPressed: () {
                if (_form.currentState!.validate()) _link(_code.text);
              },
            ),
          ]),
        ),
      );
}
