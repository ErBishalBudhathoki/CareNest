import 'dart:async';

import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/auth/views/change_password_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pinput/pinput.dart';

/// Dark Kinetic Terminal 6-digit OTP verification screen.
class VerifyOTPView extends ConsumerStatefulWidget {
  final String email;

  const VerifyOTPView({super.key, required this.email});

  @override
  ConsumerState<VerifyOTPView> createState() => _VerifyOTPViewState();
}

class _VerifyOTPViewState extends ConsumerState<VerifyOTPView> {
  static const int _initialCountdownSeconds = 300;

  final _pinController = TextEditingController();
  Timer? _countdownTimer;
  int _remainingSeconds = _initialCountdownSeconds;
  bool _isResending = false;
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _remainingSeconds = _initialCountdownSeconds;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        setState(() => _remainingSeconds = 0);
        timer.cancel();
      } else {
        setState(() => _remainingSeconds -= 1);
      }
    });
  }

  String _formatCountdown(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: l10n.verifyOtpTitle,
              centerTitle: false,
              onBack: () => Navigator.of(context).pop(),
              actions: [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Text(
                      'CARENEST',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.onPrimary,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: _buildFooter(context, t),
            body: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTelemetryCountdownPanel(t),
                            const SizedBox(height: 14),
                            _buildOtpInputPanel(t, l10n),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                TerminalBottomActionBar(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TerminalActionButton(
                            label: l10n.verifyCode,
                            icon: Icons.arrow_forward,
                            isLoading: _isVerifying,
                            height: 48,
                            onPressed: _isVerifying
                                ? null
                                : _continueToResetPassword,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.didntReceiveCode.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w600,
                              color: t.muted,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TerminalActionButton(
                            label: l10n.resend,
                            outlined: true,
                            borderColor: t.line,
                            foreground: t.text,
                            isLoading: _isResending,
                            height: 46,
                            onPressed: _isResending ? null : _resendOtp,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTelemetryCountdownPanel(TerminalThemeContext t) {
    final isUrgent = _remainingSeconds < 60;
    final timerColor = isUrgent ? t.orange : t.lime;
    final timerBg = isUrgent
        ? t.orange.withValues(alpha: t.isLight ? 0.12 : 0.16)
        : (t.isLight
              ? t.lime.withValues(alpha: 0.14)
              : TerminalTheme.darkPrimaryContainer);

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'OTP // 6-DIGIT VERIFICATION',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(width: 7, height: 7, color: timerColor),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DESTINATION',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.email.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: timerBg,
                  border: Border.all(color: timerColor, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _remainingSeconds == 0 ? 'EXPIRED' : 'EXPIRES',
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w800,
                        color: timerColor,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _formatCountdown(_remainingSeconds),
                      style: t
                          .mono(
                            size: 20,
                            weight: FontWeight.w800,
                            color: timerColor,
                            letterSpacing: 0.8,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                            height: 1.05,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOtpInputPanel(TerminalThemeContext t, AppLocalizations l10n) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ENTER SECURITY CODE',
            style: t.display(
              size: 21,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: -0.2,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.verifyOtpSubtitle(widget.email),
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 8.0;
              final boxSize = ((constraints.maxWidth - (gap * 5)) / 6).clamp(
                38.0,
                56.0,
              );
              final defaultPinTheme = PinTheme(
                width: boxSize,
                height: boxSize + 6,
                textStyle: t
                    .mono(size: 22, weight: FontWeight.w800, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                decoration: BoxDecoration(
                  color: t.card,
                  borderRadius: BorderRadius.zero,
                  border: Border.all(color: t.line, width: 1),
                ),
              );

              final focusedPinTheme = defaultPinTheme.copyWith(
                textStyle: t
                    .mono(size: 22, weight: FontWeight.w800, color: t.lime)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                decoration: defaultPinTheme.decoration!.copyWith(
                  color: t.panel,
                  borderRadius: BorderRadius.zero,
                  border: Border.all(color: t.lime, width: 2),
                ),
              );

              final submittedPinTheme = defaultPinTheme.copyWith(
                textStyle: t
                    .mono(
                      size: 22,
                      weight: FontWeight.w800,
                      color: terminalInkOn(t.lime),
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                decoration: defaultPinTheme.decoration!.copyWith(
                  color: t.lime,
                  borderRadius: BorderRadius.zero,
                  border: Border.all(color: t.lime, width: 2),
                ),
              );

              return Pinput(
                length: 6,
                controller: _pinController,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                defaultPinTheme: defaultPinTheme,
                focusedPinTheme: focusedPinTheme,
                submittedPinTheme: submittedPinTheme,
              );
            },
          ),
          const SizedBox(height: 16),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _pinController,
            builder: (context, value, _) {
              final filled = value.text.trim().length.clamp(0, 6);
              final ready = filled == 6;
              return Row(
                children: [
                  Expanded(
                    child: Text(
                      ready
                          ? 'STATUS: READY TO VERIFY'
                          : 'STATUS: AWAITING INPUT',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: ready ? t.lime : t.muted,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  Text(
                    '$filled/6 FILLED',
                    style: t
                        .mono(
                          size: 10,
                          weight: FontWeight.w800,
                          color: t.lime,
                          letterSpacing: 0.6,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context, TerminalThemeContext t) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14, 10, 14, 10 + bottomPad),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(top: BorderSide(color: t.line, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'NDIS-AUTH // TLS 1.3',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 9.5,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Text(
            'NODE: SYD-04',
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _continueToResetPassword() async {
    final enteredOtp = _pinController.text.trim();
    if (enteredOtp.length != 6) {
      if (!mounted) return;
      final t = TerminalTheme.forContext(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.pleaseEnterSixDigitCode),
          backgroundColor: t.error,
        ),
      );
      return;
    }

    setState(() => _isVerifying = true);
    try {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChangePasswordView(
            resetEmail: widget.email.trim(),
            resetOtp: enteredOtp,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isVerifying = false);
      }
    }
  }

  Future<void> _resendOtp() async {
    setState(() => _isResending = true);
    try {
      final response = await ref
          .read(apiMethodProvider)
          .sendOTP(widget.email.trim());
      if (!mounted) return;

      final l10n = AppLocalizations.of(context)!;
      final success =
          response['success'] == true || response['statusCode'] == 200;
      if (success) {
        _startCountdown();
      }
      showAppSnackBar(
        context,
        success
            ? l10n.verifyOtpResendSent(widget.email.trim())
            : (response['message']?.toString() ?? l10n.somethingWentWrong),
        type: success ? AppSnackType.success : AppSnackType.error,
      );
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(
        context,
        friendlyErrorMessage(
          e,
          fallback: AppLocalizations.of(context)!.failedToSendCode,
        ),
        type: AppSnackType.error,
      );
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }
}
