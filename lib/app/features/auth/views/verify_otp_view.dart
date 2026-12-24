import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:iconsax/iconsax.dart';
import 'package:pinput/pinput.dart';
import 'package:carenest/app/features/auth/views/change_password_view.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class VerifyOTPView extends ConsumerStatefulWidget {
  final String email;

  const VerifyOTPView({super.key, required this.email});

  @override
  ConsumerState<VerifyOTPView> createState() => _VerifyOTPViewState();
}

class _VerifyOTPViewState extends ConsumerState<VerifyOTPView> {
  final _pinController = TextEditingController();
  bool _isResending = false;
  bool _isVerifying = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: colorScheme.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: BauhausIconButton(
            icon: Icons.arrow_back,
            onPressed: () => Navigator.of(context).pop(),
            variant: BauhausActionVariant.neutral,
            isSmall: true,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              _buildHeader(context),
              const SizedBox(height: 60),
              _buildOTPSection(context),
              const SizedBox(height: 40),
              _buildVerifyButton(context),
              const SizedBox(height: 24),
              _buildResendSection(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: TerminalTheme.accent.withValues(alpha: 0.1),
            border: Border.all(
              color: TerminalTheme.accent.withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: TerminalTheme.accent.withValues(alpha: 0.15),
                offset: const Offset(3, 3),
              ),
            ],
          ),
          child: Icon(
            Iconsax.shield_tick,
            size: 60,
            color: TerminalTheme.accent,
          ),
        ),
        const SizedBox(height: 32),
        Text(
          AppLocalizations.of(context)!.verifyOtpTitle,
          style: TerminalTheme.textTheme(context).displaySmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          AppLocalizations.of(context)!.verifyOtpSubtitle(widget.email),
          style: TerminalTheme.textTheme(context).bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildOTPSection(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final defaultPinTheme = PinTheme(
      width: 50,
      height: 60,
      textStyle: TerminalTheme.textTheme(context).headlineSmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: colorScheme.onSurface,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
        border: Border.all(color: colorScheme.outline, width: 1),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: defaultPinTheme.decoration!.copyWith(
        color: colorScheme.surface,
        border: Border.all(color: TerminalTheme.primary, width: 2),
        boxShadow: [
          BoxShadow(
            color: TerminalTheme.primary.withValues(alpha: 0.1),
            offset: const Offset(2, 2),
          ),
        ],
      ),
    );

    final submittedPinTheme = defaultPinTheme.copyWith(
      textStyle: TerminalTheme.textTheme(context).headlineSmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: colorScheme.onPrimary,
      ),
      decoration: defaultPinTheme.decoration!.copyWith(
        color: TerminalTheme.primary,
        border: Border.all(color: TerminalTheme.primary, width: 2),
      ),
    );

    return BauhausCard(
      child: Column(
        children: [
          Pinput(
            length: 6,
            controller: _pinController,
            defaultPinTheme: defaultPinTheme,
            focusedPinTheme: focusedPinTheme,
            submittedPinTheme: submittedPinTheme,
          ),
        ],
      ),
    );
  }

  Widget _buildVerifyButton(BuildContext context) {
    return BauhausActionButton(
      text: AppLocalizations.of(context)!.verifyCode,
      icon: Iconsax.tick_circle,
      isLoading: _isVerifying,
      isFullWidth: true,
      onPressed: _isVerifying ? null : _continueToResetPassword,
    );
  }

  Widget _buildResendSection(BuildContext context) {
    return Column(
      children: [
        Text(
          AppLocalizations.of(context)!.didntReceiveCode,
          style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _isResending ? null : _resendOtp,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
          child: Text(
            AppLocalizations.of(context)!.resend,
            style: TerminalTheme.textTheme(context).bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: TerminalTheme.primary,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _continueToResetPassword() async {
    final enteredOtp = _pinController.text.trim();
    if (enteredOtp.length != 6) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.pleaseEnterSixDigitCode),
          backgroundColor: TerminalTheme.error,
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
