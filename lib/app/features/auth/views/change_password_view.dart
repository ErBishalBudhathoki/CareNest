import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/core/providers/firebase_auth_provider.dart';
import 'package:carenest/app/features/auth/services/session_timeout_service.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class _ChangePasswordViewBody extends ConsumerStatefulWidget {
  final String? resetEmail;
  final String? resetOtp;
  final String? firebaseOobCode;

  const _ChangePasswordViewBody({
    this.resetEmail,
    this.resetOtp,
    this.firebaseOobCode,
  });

  bool get isOtpResetFlow =>
      resetEmail != null &&
      resetEmail!.isNotEmpty &&
      resetOtp != null &&
      resetOtp!.isNotEmpty;
  bool get isFirebaseResetFlow =>
      firebaseOobCode != null && firebaseOobCode!.isNotEmpty;
  bool get isResetFlow => isOtpResetFlow || isFirebaseResetFlow;

  @override
  ConsumerState<_ChangePasswordViewBody> createState() =>
      _ChangePasswordViewState();
}

class _ChangePasswordViewState extends ConsumerState<_ChangePasswordViewBody> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isLoading = false;
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showConfirmPassword = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Map<String, bool> _passwordRuleState(String password) {
    final normalized = password.trim();
    return {
      'minLength': normalized.length >= 8,
      'uppercase': RegExp(r'[A-Z]').hasMatch(normalized),
      'number': RegExp(r'[0-9]').hasMatch(normalized),
      'special': RegExp(r'[^A-Za-z0-9]').hasMatch(normalized),
    };
  }

  bool _meetsAllPasswordRules(String password) {
    final rules = _passwordRuleState(password);
    return rules.values.every((isMet) => isMet);
  }

  String? _validateCurrentPassword(String? value) {
    if (widget.isResetFlow) return null;
    if (value == null || value.trim().isEmpty) {
      return AppLocalizations.of(context)!.required;
    }
    return null;
  }

  String? _validateNewPassword(String? value) {
    final password = value?.trim() ?? '';
    if (password.isEmpty) {
      return AppLocalizations.of(context)!.required;
    }
    final l10n = AppLocalizations.of(context)!;
    if (password.length < 8) {
      return l10n.passwordRuleMinLength;
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return l10n.passwordRuleUppercase;
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return l10n.passwordRuleDigit;
    }
    if (!RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
      return l10n.passwordRuleSpecial;
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    final confirm = value?.trim() ?? '';
    if (confirm.isEmpty) {
      return AppLocalizations.of(context)!.required;
    }
    if (confirm != _newController.text.trim()) {
      return AppLocalizations.of(context)!.passwordsDoNotMatch;
    }
    return null;
  }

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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final t = TerminalTheme.forContext(context);
    final newPassword = _newController.text.trim();
    if (!_meetsAllPasswordRules(newPassword)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.pleaseSatisfyAllPasswordRequirements,
          ),
          backgroundColor: t.warning,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final l10n = AppLocalizations.of(context)!;
      final api = ref.read(apiMethodProvider);
      late final Map<String, dynamic> response;

      if (widget.isOtpResetFlow) {
        response = await api.resetForgotPassword(
          email: widget.resetEmail!.trim(),
          otp: widget.resetOtp!.trim(),
          newPassword: newPassword,
          confirmPassword: _confirmController.text.trim(),
        );
      } else if (widget.isFirebaseResetFlow) {
        final authService = ref.read(firebaseAuthServiceProvider);
        final code = widget.firebaseOobCode!.trim();

        await authService.verifyPasswordResetCode(code: code);
        await authService.confirmPasswordReset(
          code: code,
          newPassword: newPassword,
        );

        response = {
          'success': true,
          'statusCode': 200,
          'message': l10n.passwordUpdatedSuccess,
        };
      } else {
        response = await api.changeAuthenticatedPassword(
          currentPassword: _currentController.text.trim(),
          newPassword: newPassword,
        );
      }

      final isSuccess =
          response['success'] == true || response['statusCode'] == 200;
      if (isSuccess) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.passwordUpdatedSuccess),
            backgroundColor: t.success,
          ),
        );

        // Authenticated password change revokes Firebase refresh tokens on backend.
        // Force clean sign-out so user re-authenticates with the new password.
        if (!widget.isResetFlow) {
          await SessionTimeoutService().logoutAndClearSession(
            reason: 'password_changed',
          );
          if (!mounted) return;
        }

        Navigator.pushNamedAndRemoveUntil(
          context,
          Routes.login,
          (route) => false,
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                response['message']?.toString() ?? l10n.somethingWentWrong,
              ),
              backgroundColor: t.error,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              friendlyErrorMessage(
                e,
                fallback: AppLocalizations.of(context)!.somethingWentWrong,
              ),
            ),
            backgroundColor: t.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final pageTitle = widget.isResetFlow
        ? l10n.resetPassword
        : l10n.changePassword;
    final pageSubtitle = widget.isResetFlow
        ? l10n.resetPasswordDesc
        : l10n.changePasswordSubtitle;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: pageTitle,
        centerTitle: false,
        showBack: Navigator.of(context).canPop(),
        onBack: () => Navigator.of(context).pop(),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text(
                'NDIS-AUTH',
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
      bottomNavigationBar: TerminalBottomActionBar(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TerminalActionButton(
                  label: pageTitle,
                  icon: Icons.arrow_forward,
                  isLoading: _isLoading,
                  height: 48,
                  onPressed: _isLoading ? null : _submit,
                ),
                if (Navigator.of(context).canPop()) ...[
                  const SizedBox(height: 8),
                  TerminalActionButton(
                    label: l10n.cancelButton,
                    outlined: true,
                    borderColor: t.line,
                    foreground: t.text,
                    height: 42,
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.of(context).maybePop(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Column(
          children: [
            _buildTelemetryBanner(t),
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Theme(
                        data: _recessedInputTheme(context, t),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildPasswordFormPanel(t, l10n, pageSubtitle),
                            const SizedBox(height: 14),
                            _buildRequirementsPanel(t, l10n),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTelemetryBanner(TerminalThemeContext t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 1)),
      ),
      child: Row(
        children: [
          Container(width: 7, height: 7, color: t.lime),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.isResetFlow
                  ? 'SECURITY // RESET CREDENTIAL'
                  : 'SECURITY // ROTATE CREDENTIAL',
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

  Widget _buildPasswordFormPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
    String subtitle,
  ) {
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
              Text(
                '01 //',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: t.lime,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.passwordDetailsSection.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Text(
                'REQ',
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 14),
          if (!widget.isResetFlow) ...[
            BauhausTextField(
              controller: _currentController,
              label: l10n.changePasswordCurrentField.toUpperCase(),
              hintText: l10n.changePasswordCurrentField,
              obscureText: !_showCurrentPassword,
              validator: _validateCurrentPassword,
              prefixIcon: Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: t.muted,
              ),
              suffixIcon: IconButton(
                tooltip: _showCurrentPassword
                    ? l10n.hidePassword
                    : l10n.showPassword,
                onPressed: () {
                  setState(() {
                    _showCurrentPassword = !_showCurrentPassword;
                  });
                },
                icon: Icon(
                  _showCurrentPassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 19,
                  color: _showCurrentPassword ? t.lime : t.muted,
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          BauhausTextField(
            controller: _newController,
            label: l10n.changePasswordNewField.toUpperCase(),
            hintText: l10n.changePasswordNewField,
            obscureText: !_showNewPassword,
            validator: _validateNewPassword,
            prefixIcon: Icon(Icons.key_outlined, size: 18, color: t.muted),
            suffixIcon: IconButton(
              tooltip: _showNewPassword ? l10n.hidePassword : l10n.showPassword,
              onPressed: () {
                setState(() {
                  _showNewPassword = !_showNewPassword;
                });
              },
              icon: Icon(
                _showNewPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 19,
                color: _showNewPassword ? t.lime : t.muted,
              ),
            ),
          ),
          const SizedBox(height: 14),
          BauhausTextField(
            controller: _confirmController,
            label: l10n.changePasswordConfirmField.toUpperCase(),
            hintText: l10n.reenterNewPassword,
            obscureText: !_showConfirmPassword,
            validator: _validateConfirmPassword,
            prefixIcon: Icon(
              Icons.verified_user_outlined,
              size: 18,
              color: t.muted,
            ),
            suffixIcon: IconButton(
              tooltip: _showConfirmPassword
                  ? l10n.hidePassword
                  : l10n.showPassword,
              onPressed: () {
                setState(() {
                  _showConfirmPassword = !_showConfirmPassword;
                });
              },
              icon: Icon(
                _showConfirmPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 19,
                color: _showConfirmPassword ? t.lime : t.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementsPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _newController,
        builder: (context, value, _) {
          final rules = _passwordRuleState(value.text);
          final minLength = rules['minLength'] ?? false;
          final uppercase = rules['uppercase'] ?? false;
          final number = rules['number'] ?? false;
          final special = rules['special'] ?? false;
          final metCount = rules.values.where((met) => met).length;
          final strengthPercent = metCount * 25;
          final strengthLabel = switch (metCount) {
            0 => '0% // CRITICAL',
            1 => '25% // WEAK',
            2 => '50% // FAIR',
            3 => '75% // STRONG',
            _ => '100% // OPTIMAL',
          };
          final meterColor = switch (metCount) {
            0 => t.muted,
            1 => t.error,
            2 => t.orange,
            _ => t.lime,
          };

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    '02 //',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.passwordRulesSection.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Text(
                    '$metCount / 4 MET',
                    style: t
                        .mono(
                          size: 10,
                          weight: FontWeight.w800,
                          color: meterColor,
                          letterSpacing: 0.7,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 12),

              // 2x2 Compact Square Checklist Grid
              Row(
                children: [
                  Expanded(
                    child: _buildRuleTile(
                      t: t,
                      label: '8+ CHARS',
                      semanticLabel: l10n.passwordRuleMinLength,
                      isMet: minLength,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildRuleTile(
                      t: t,
                      label: 'UPPERCASE',
                      semanticLabel: l10n.passwordRuleUppercase,
                      isMet: uppercase,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildRuleTile(
                      t: t,
                      label: 'NUMBER',
                      semanticLabel: l10n.passwordRuleDigit,
                      isMet: number,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildRuleTile(
                      t: t,
                      label: 'SYMBOL',
                      semanticLabel: l10n.passwordRuleSpecial,
                      isMet: special,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 10),

              // 4-Segment Sharp Strength Meter Bar
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'ENTROPY STRENGTH',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Text(
                    strengthLabel,
                    semanticsLabel: '$strengthPercent percent',
                    style: t
                        .mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: meterColor,
                          letterSpacing: 0.7,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (var i = 0; i < 4; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Expanded(
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: i < metCount ? meterColor : t.bg,
                          border: Border.all(
                            color: i < metCount ? meterColor : t.line,
                            width: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRuleTile({
    required TerminalThemeContext t,
    required String label,
    required String semanticLabel,
    required bool isMet,
  }) {
    final checkInk = terminalInkOn(t.lime);
    return Semantics(
      label: semanticLabel,
      checked: isMet,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isMet ? t.card : t.bg,
          border: Border.all(
            color: isMet ? t.lime.withValues(alpha: 0.65) : t.line,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: isMet ? t.lime : t.bg,
                border: Border.all(color: isMet ? t.lime : t.line, width: 1),
              ),
              alignment: Alignment.center,
              child: isMet
                  ? Icon(Icons.check, size: 12, color: checkInk)
                  : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: isMet ? t.text : t.muted,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the terminal theme above
/// [ChangePasswordView] so the screen and dialogs render in the active palette.
class ChangePasswordView extends StatelessWidget {
  final String? resetEmail;
  final String? resetOtp;
  final String? firebaseOobCode;

  const ChangePasswordView({
    super.key,
    this.resetEmail,
    this.resetOtp,
    this.firebaseOobCode,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ChangePasswordViewBody(
        resetEmail: resetEmail,
        resetOtp: resetOtp,
        firebaseOobCode: firebaseOobCode,
      ),
    );
  }
}
