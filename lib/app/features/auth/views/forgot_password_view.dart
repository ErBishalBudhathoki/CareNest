import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/auth/viewmodels/forgot_password_viewmodel.dart';
import 'package:carenest/app/features/auth/views/verify_otp_view.dart';
import 'package:carenest/app/features/auth/widgets/enhanced_auth_dialog.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';

/// Dark Kinetic Terminal password recovery screen.
class ForgotPasswordView extends ConsumerStatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  ConsumerState<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends ConsumerState<ForgotPasswordView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  ThemeData _recessedInputTheme(BuildContext context, TerminalThemeContext t) {
    final base = Theme.of(context);
    OutlineInputBorder border(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: color, width: width),
        );
    return base.copyWith(
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: t.bg,
        border: border(t.line, 1),
        enabledBorder: border(t.line, 1),
        focusedBorder: border(t.lime, 2),
        errorBorder: border(t.error, 1.5),
        focusedErrorBorder: border(t.error, 2),
        hintStyle: t.mono(
          size: 12,
          weight: FontWeight.w500,
          color: t.muted.withValues(alpha: 0.7),
        ),
        errorStyle: t.mono(size: 10.5, weight: FontWeight.w600, color: t.error),
      ),
    );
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
              title: l10n.forgotPasswordTitle,
              centerTitle: false,
              onBack: () => Navigator.of(context).pop(),
              actions: [
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Text(
                      'CN-AUTH',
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
            bottomNavigationBar: _buildBackToLoginBar(context, t, l10n),
            body: Column(
              children: [
                _buildTelemetryStrip(t),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 24,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (constraints.maxHeight - 48).clamp(
                              0.0,
                              double.infinity,
                            ),
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: Consumer(
                                builder: (context, ref, child) {
                                  // Keep the autoDispose view model alive for as
                                  // long as this screen is mounted so keyboard
                                  // rebuilds never dispose and clear the email
                                  // controller.
                                  ref.watch(forgotPasswordViewModelProvider);
                                  final viewModel = ref.read(
                                    forgotPasswordViewModelProvider.notifier,
                                  );
                                  return _buildRecoveryPanel(
                                    context,
                                    t,
                                    l10n,
                                    viewModel,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTelemetryStrip(TerminalThemeContext t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 1)),
      ),
      child: Row(
        children: [
          Icon(Iconsax.key, size: 15, color: t.lime),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'AUTH // RECOVERY PROTOCOL',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w700,
                color: t.text,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'TLS 1.3',
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecoveryPanel(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    ForgotPasswordViewModel viewModel,
  ) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1.5,
      stripeColor: t.cobalt,
      padding: const EdgeInsets.all(18),
      child: Form(
        key: _formKey,
        child: Theme(
          data: _recessedInputTheme(context, t),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'STEP 01 // VERIFY IDENTITY',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.cobalt,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Text(
                    'NDIS-SEC',
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.forgotPasswordHeader.toUpperCase(),
                style: t.display(
                  size: 24,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: -0.2,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.forgotPasswordSubtitle,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              BauhausTextField(
                controller: viewModel.model.emailController,
                label: l10n.emailAddressLabel.toUpperCase(),
                hintText: l10n.enterEmailHint,
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icon(Iconsax.sms, color: t.muted, size: 18),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return l10n.emailRequired;
                  }
                  if (!RegExp(
                    r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                  ).hasMatch(value)) {
                    return l10n.emailInvalid;
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              // Keep uppercase: false so exact button text 'Send Verification Code' stays intact.
              TerminalActionButton(
                label: l10n.sendVerificationCode,
                uppercase: false,
                icon: Icons.arrow_forward,
                isLoading: viewModel.isLoading,
                height: 48,
                onPressed: () => _sendVerificationCode(context, viewModel),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBackToLoginBar(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14, 14, 14, 14 + bottomPad),
      decoration: BoxDecoration(
        color: t.bg,
        border: Border(top: BorderSide(color: t.line, width: 1)),
      ),
      child: Center(
        heightFactor: 1,
        child: TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: RichText(
            text: TextSpan(
              text: '${l10n.rememberPassword.toUpperCase()} ',
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w600,
                color: t.muted,
                letterSpacing: 0.5,
              ),
              children: [
                TextSpan(
                  text: l10n.loginLink.toUpperCase(),
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.6,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _sendVerificationCode(
    BuildContext context,
    ForgotPasswordViewModel viewModel,
  ) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    await viewModel.resetPassword(context, (response) async {
      if (!mounted) return;

      final email = viewModel.model.emailController.text.trim();
      final message =
          response['message']?.toString() ??
          'If an account with this email exists, a password reset code has been sent.';

      await EnhancedAuthDialog.showSuccessDialog(
        context,
        title: 'Check your email',
        message: message,
        actionLabel: 'Enter code',
        onAction: () {
          if (!mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => VerifyOTPView(email: email)),
          );
        },
      );
    });
  }
}
