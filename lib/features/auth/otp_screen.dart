import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/common.dart';
import '../../data/models/auth_models.dart';

/// Arguments for the standalone OTP screen.
class OtpArgs {
  const OtpArgs({
    required this.email,
    required this.onVerify,
    required this.onResend,
    this.initial,
    this.titleKey = 'otp.title',
  });
  final String email;
  final OtpRequested? initial;
  final String titleKey;

  /// Verifies the code; throws AppException on failure. Navigation after
  /// success is the callback's responsibility.
  final Future<void> Function(BuildContext context, String code) onVerify;
  final Future<OtpRequested> Function() onResend;
}

class OtpScreen extends StatelessWidget {
  const OtpScreen({super.key, required this.args});
  final OtpArgs args;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: OtpPanel(
              email: args.email,
              titleKey: args.titleKey,
              initial: args.initial,
              onVerify: (code) => args.onVerify(context, code),
              onResend: args.onResend,
            ),
          ),
        ),
      );
}

/// OTP entry with countdown + resend (GSR018: 4 digits, 3 min expiry,
/// resend allowed; backend allows 3 resends and locks after 5 wrong attempts).
class OtpPanel extends StatefulWidget {
  const OtpPanel({
    super.key,
    required this.email,
    required this.onVerify,
    required this.onResend,
    this.initial,
    this.titleKey = 'otp.title',
    this.showTitle = true,
  });

  final String email;
  final Future<void> Function(String code) onVerify;
  final Future<OtpRequested> Function() onResend;
  final OtpRequested? initial;
  final String titleKey;
  final bool showTitle;

  @override
  State<OtpPanel> createState() => _OtpPanelState();
}

class _OtpPanelState extends State<OtpPanel> {
  String _code = '';
  bool _loading = false;
  bool _error = false;
  late int _resendsLeft;
  late DateTime _expiresAt;
  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    _resendsLeft = widget.initial?.resendsRemaining ?? 3;
    _expiresAt = widget.initial?.expiresAt ?? DateTime.now().add(AppConfig.otpExpiry);
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final s = _expiresAt.difference(DateTime.now()).inSeconds;
    setState(() => _secondsLeft = s < 0 ? 0 : s);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _verify() async {
    if (Validators.otp(_code) != null) {
      setState(() => _error = true);
      return;
    }
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      await widget.onVerify(_code);
    } catch (e) {
      if (mounted) {
        setState(() => _error = true);
        showError(context, e);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    try {
      final r = await widget.onResend();
      setState(() {
        _resendsLeft = r.resendsRemaining;
        _expiresAt = r.expiresAt;
        _error = false;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canResend = _secondsLeft == 0 && _resendsLeft > 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.showTitle) ...[
        Container(
          alignment: Alignment.center,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
            child: const Icon(Icons.mark_email_read_outlined, size: 40, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 20),
        Text(context.tr(widget.titleKey), textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
      ],
      Text(context.tr('otp.subtitle', {'email': widget.email}), textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary)),
      const SizedBox(height: 28),
      OtpInput(
        hasError: _error,
        onChanged: (c) => _code = c,
        onCompleted: (c) {
          _code = c;
          _verify();
        },
      ),
      const SizedBox(height: 20),
      Center(
        child: TextButton(
          onPressed: canResend ? _resend : null,
          child: Text(_secondsLeft > 0
              ? context.tr('otp.resendIn', {'s': '$_secondsLeft'})
              : context.tr('otp.resend')),
        ),
      ),
      Text(context.tr('otp.resendsLeft', {'n': '$_resendsLeft'}), textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
      const SizedBox(height: 24),
      LoadingButton(label: context.tr('otp.verify'), loading: _loading, onPressed: _verify),
    ]);
  }
}
