import 'package:flutter/material.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/core/providers/firebase_auth_provider.dart';
import 'package:carenest/app/features/auth/services/session_timeout_service.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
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
  ConsumerState<_ChangePasswordViewBody> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends ConsumerState<_ChangePasswordViewBody> {
  ColorScheme get _colorScheme => Theme.of(context).colorScheme;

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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final newPassword = _newController.text.trim();
    if (!_meetsAllPasswordRules(newPassword)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.pleaseSatisfyAllPasswordRequirements,
          ),
          backgroundColor: TerminalTheme.warning,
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
            backgroundColor: TerminalTheme.success,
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
              backgroundColor: TerminalTheme.error,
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
            backgroundColor: TerminalTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pageTitle = widget.isResetFlow
        ? l10n.resetPassword
        : l10n.changePassword;
    final pageSubtitle = widget.isResetFlow
        ? l10n.resetPasswordDesc
        : l10n.changePasswordSubtitle;

    return Scaffold(
      backgroundColor: _colorScheme.surface,
      appBar: AppBar(
        foregroundColor: _colorScheme.onSecondary,
        systemOverlayStyle: BauhausDesign.appBarOverlayStyle,
        backgroundColor: _colorScheme.secondary,
        elevation: 0,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: Icon(Icons.arrow_back, color: _colorScheme.surface),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
        title: Text(
          pageTitle.toUpperCase(),
          style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
            color: _colorScheme.onSecondary,
            letterSpacing: 1.0,
            fontWeight: FontWeight.w900,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _colorScheme.outline),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              BauhausDesign.space4,
              BauhausDesign.space4,
              BauhausDesign.space4,
              BauhausDesign.space8,
            ),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeaderCard(title: pageTitle, subtitle: pageSubtitle),
                  const SizedBox(height: BauhausDesign.space4),
                  _buildSectionCard(
                    title: l10n.passwordDetailsSection.toUpperCase(),
                    accentColor: TerminalTheme.primary,
                    children: [
                      if (!widget.isResetFlow) ...[
                        BauhausTextField(
                          controller: _currentController,
                          label: l10n.changePasswordCurrentField.toUpperCase(),
                          hintText: l10n.changePasswordCurrentField,
                          obscureText: !_showCurrentPassword,
                          validator: _validateCurrentPassword,
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            size: 20,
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
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(height: BauhausDesign.space4),
                      ],
                      BauhausTextField(
                        controller: _newController,
                        label: l10n.changePasswordNewField.toUpperCase(),
                        hintText: l10n.changePasswordNewField,
                        obscureText: !_showNewPassword,
                        validator: _validateNewPassword,
                        prefixIcon: const Icon(Icons.key_outlined, size: 20),
                        suffixIcon: IconButton(
                          tooltip: _showNewPassword
                              ? l10n.hidePassword
                              : l10n.showPassword,
                          onPressed: () {
                            setState(() {
                              _showNewPassword = !_showNewPassword;
                            });
                          },
                          icon: Icon(
                            _showNewPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(height: BauhausDesign.space4),
                      BauhausTextField(
                        controller: _confirmController,
                        label: l10n.changePasswordConfirmField.toUpperCase(),
                        hintText: l10n.reenterNewPassword,
                        obscureText: !_showConfirmPassword,
                        validator: _validateConfirmPassword,
                        prefixIcon: const Icon(
                          Icons.verified_user_outlined,
                          size: 20,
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
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: BauhausDesign.space4),
                  _buildSectionCard(
                    title: l10n.passwordRulesSection.toUpperCase(),
                    accentColor: TerminalTheme.secondary,
                    children: [
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _newController,
                        builder: (context, value, _) {
                          final rules = _passwordRuleState(value.text);
                          return Column(
                            children: [
                              _buildRuleRow(
                                text: l10n.passwordRuleMinLength,
                                isMet: rules['minLength'] ?? false,
                              ),
                              const SizedBox(height: BauhausDesign.space2),
                              _buildRuleRow(
                                text: l10n.passwordRuleUppercase,
                                isMet: rules['uppercase'] ?? false,
                              ),
                              const SizedBox(height: BauhausDesign.space2),
                              _buildRuleRow(
                                text: l10n.passwordRuleDigit,
                                isMet: rules['number'] ?? false,
                              ),
                              const SizedBox(height: BauhausDesign.space2),
                              _buildRuleRow(
                                text: l10n.passwordRuleSpecial,
                                isMet: rules['special'] ?? false,
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: BauhausDesign.space6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BauhausActionButton(
                        text: pageTitle.toUpperCase(),
                        isLoading: _isLoading,
                        onPressed: _isLoading ? null : _submit,
                        isFullWidth: true,
                      ),
                      const SizedBox(height: BauhausDesign.space3),
                      BauhausActionButton(
                        text: l10n.cancelButton.toUpperCase(),
                        isOutlined: true,
                        onPressed: _isLoading
                            ? null
                            : () => Navigator.of(context).maybePop(),
                        isFullWidth: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard({required String title, required String subtitle}) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: TerminalTheme.secondary,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
        border: Border.all(color: _colorScheme.outline, width: 2),
        boxShadow: const [BauhausDesign.shadowHard],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _colorScheme.onSecondary,
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                    border: Border.all(color: _colorScheme.outline, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.security_rounded,
                    color: TerminalTheme.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: BauhausDesign.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: TerminalTheme.textTheme(context).titleLarge
                            ?.copyWith(
                              color: _colorScheme.onSecondary,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                      ),
                      const SizedBox(height: BauhausDesign.space1),
                      Text(
                        subtitle,
                        style: TerminalTheme.textTheme(context).bodySmall
                            ?.copyWith(
                              color: _colorScheme.onSecondary.withValues(
                                alpha: 0.92,
                              ),
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space4,
              vertical: BauhausDesign.space3,
            ),
            decoration: BoxDecoration(
              color: _colorScheme.surface,
              border: Border(
                top: BorderSide(color: _colorScheme.outline, width: 2),
              ),
            ),
            child: Text(
              AppLocalizations.of(context)!.securePasswordUpdate.toUpperCase(),
              style: TerminalTheme.textTheme(context).labelMedium?.copyWith(
                color: TerminalTheme.secondary,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required Color accentColor,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _colorScheme.surface,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
        border: Border.all(color: _colorScheme.outline, width: 2),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 9,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(BauhausDesign.radiusLg - 2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TerminalTheme.textTheme(context).labelLarge
                      ?.copyWith(
                        letterSpacing: 1.0,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: BauhausDesign.space4),
                ...children,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleRow({required String text, required bool isMet}) {
    final color = isMet
        ? _colorScheme.secondary
        : _colorScheme.onSurfaceVariant;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: BauhausDesign.space3,
        vertical: BauhausDesign.space2,
      ),
      decoration: BoxDecoration(
        color: _colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        border: Border.all(color: _colorScheme.outline),
      ),
      child: Row(
        children: [
          Icon(
            isMet ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: color,
          ),
          const SizedBox(width: BauhausDesign.space2),
          Expanded(
            child: Text(
              text,
              style: TerminalTheme.textTheme(
                context,
              ).bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}


/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [ChangePasswordView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class ChangePasswordView extends StatelessWidget {
  final String? resetEmail;
  final String? resetOtp;
  final String? firebaseOobCode;

  const ChangePasswordView({super.key, this.resetEmail, this.resetOtp, this.firebaseOobCode});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ChangePasswordViewBody(resetEmail: resetEmail, resetOtp: resetOtp, firebaseOobCode: firebaseOobCode),
    );
  }
}
