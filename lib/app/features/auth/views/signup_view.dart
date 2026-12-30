import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/alert_dialog_widget.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/flushbar_widget.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';

/// Dark Kinetic Terminal registration screen for new CareNest operators.
class SignUpView extends ConsumerStatefulWidget {
  final String? prefilledOrgCode;

  const SignUpView({super.key, this.prefilledOrgCode});

  @override
  ConsumerState<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends ConsumerState<SignUpView>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>(
    debugLabel: 'signup_scaffold_key',
  );
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>(
    debugLabel: 'signup_form_key',
  );

  late AnimationController _enterController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      duration: TerminalTheme.hudEnter,
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _enterController, curve: TerminalTheme.hudCurve),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _enterController,
            curve: TerminalTheme.hudCurve,
          ),
        );
    _enterController.forward();

    if (widget.prefilledOrgCode != null &&
        widget.prefilledOrgCode!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(signupViewModelProvider.notifier)
            .prefillOrganizationCode(widget.prefilledOrgCode!);
      });
    }
  }

  @override
  void dispose() {
    _enterController.dispose();
    super.dispose();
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
          size: 11.5,
          weight: FontWeight.w500,
          color: t.muted.withValues(alpha: 0.7),
        ),
        errorStyle: t.mono(size: 10.5, weight: FontWeight.w600, color: t.error),
      ),
    );
  }

  int _passwordStrengthScore(String password) {
    var score = 0;
    if (password.length >= 4) score++;
    if (password.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[0-9]').hasMatch(password)) {
      score++;
    }
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;
    return score;
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;
          final flushBarWidget = FlushBarWidget();

          // Watch the int revision counter so notifier mutations trigger rebuilds.
          ref.watch(signupViewModelProvider);
          final signupViewModel = ref.read(signupViewModelProvider.notifier);
          final isLoading = signupViewModel.isLoading ?? false;

          return Scaffold(
            key: _scaffoldKey,
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: l10n.signupTitle,
              centerTitle: false,
              onBack: () => Navigator.pop(context),
              actions: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(right: 14),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: t.onPrimary, width: 1),
                    ),
                    child: Text(
                      'NDIS // V4.2',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.onPrimary,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: TerminalBottomActionBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Keep uppercase: false so exact label 'Create Account' is present.
                  TerminalActionButton(
                    label: l10n.signupTitle,
                    uppercase: false,
                    isLoading: isLoading,
                    height: 48,
                    onPressed: () =>
                        _handleSignup(signupViewModel, flushBarWidget),
                  ),
                  const SizedBox(height: 10),
                  _buildLoginLink(t, l10n),
                ],
              ),
            ),
            body: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Form(
                  key: _formKey,
                  child: Theme(
                    data: _recessedInputTheme(context, t),
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildProgressHeader(t, l10n, signupViewModel),
                              const SizedBox(height: 12),
                              _buildPersonalInfoPanel(t, l10n, signupViewModel),
                              const SizedBox(height: 12),
                              _buildAccountTypePanel(t, l10n, signupViewModel),
                              const SizedBox(height: 12),
                              _buildSecurityPanel(t, l10n, signupViewModel),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressHeader(
    TerminalThemeContext t,
    AppLocalizations l10n,
    dynamic signupViewModel,
  ) {
    final model = signupViewModel.model;
    final hasIdentity =
        model.firstNameController.text.isNotEmpty &&
        model.lastNameController.text.isNotEmpty &&
        model.emailController.text.contains('@') &&
        model.abnController.text.length == 11;
    final hasRole = model.selectedRole.isNotEmpty;
    final hasSecurity =
        model.passwordController.text.length >= 8 &&
        model.confirmPasswordController.text == model.passwordController.text;

    final completedSteps = [
      hasIdentity,
      hasRole,
      hasSecurity,
    ].where((done) => done).length;

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'SYS.REG // STEP 01-03',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Text(
                completedSteps == 3 ? 'STATUS: COMPLETE' : 'STATUS: READY',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'NEW OPERATOR REGISTRATION',
            style: t.display(
              size: 20,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: -0.2,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.signupSubtitle,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Container(height: 5, color: t.lime)),
              const SizedBox(width: 4),
              Expanded(
                child: Container(
                  height: 5,
                  color: hasIdentity ? t.lime : t.line,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Container(
                  height: 5,
                  color: hasSecurity ? t.lime : t.line,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPanelHeader({
    required TerminalThemeContext t,
    required String number,
    required String title,
    required String trailing,
    Color? trailingColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              '$number //',
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w800,
                color: t.lime,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(width: 6),
            // Separate Text widget preserves exact localized section title for tests.
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.display(
                  size: 13,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.4,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              trailing.toUpperCase(),
              style: t.mono(
                size: 9.5,
                weight: FontWeight.w800,
                color: trailingColor ?? t.muted,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Divider(color: t.line, height: 1, thickness: 1),
      ],
    );
  }

  Widget _buildPersonalInfoPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
    dynamic signupViewModel,
  ) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPanelHeader(
            t: t,
            number: '01',
            title: l10n.personalInfoSection,
            trailing: 'REQ',
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: BauhausTextField(
                  controller: signupViewModel.model.firstNameController,
                  label: l10n.firstNameHint,
                  hintText: 'John',
                  prefixIcon: Icon(Iconsax.user, color: t.muted, size: 17),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return l10n.firstNameRequired;
                    }
                    return null;
                  },
                  onChanged: (value) {
                    signupViewModel.model.firstNameController.text = value;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: BauhausTextField(
                  controller: signupViewModel.model.lastNameController,
                  label: l10n.lastNameHint,
                  hintText: 'Doe',
                  prefixIcon: Icon(Iconsax.user, color: t.muted, size: 17),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return l10n.lastNameRequired;
                    }
                    return null;
                  },
                  onChanged: (value) {
                    signupViewModel.model.lastNameController.text = value;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          BauhausTextField(
            controller: signupViewModel.model.emailController,
            label: l10n.emailLabel,
            hintText: 'john@example.com',
            prefixIcon: Icon(Iconsax.sms, color: t.muted, size: 17),
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null ||
                  value.isEmpty ||
                  !value.contains('@') ||
                  !value.contains('.')) {
                return l10n.emailInvalid;
              }
              return null;
            },
            onChanged: (value) {
              signupViewModel.model.isValidEmail(value);
            },
          ),
          const SizedBox(height: 14),
          Stack(
            children: [
              BauhausTextField(
                controller: signupViewModel.model.abnController,
                label: l10n.abnHint,
                hintText: '11 digits (numbers only)',
                prefixIcon: Icon(Iconsax.building_4, color: t.muted, size: 17),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(11),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return l10n.abnInvalid;
                  }
                  if (value.length != 11) {
                    return 'ABN must be exactly 11 digits';
                  }
                  if (!RegExp(r'^\d{11}$').hasMatch(value)) {
                    return 'ABN must contain only numbers';
                  }
                  return null;
                },
                onChanged: (value) {
                  signupViewModel.model.abnController.text = value;
                },
              ),
              Positioned(
                top: 0,
                right: 0,
                child: Text(
                  'AU-NDIS',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.cobalt,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccountTypePanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
    dynamic signupViewModel,
  ) {
    final isAdmin = signupViewModel.model.selectedRole == 'admin';

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPanelHeader(
            t: t,
            number: '02',
            title: l10n.accountTypeSection,
            trailing: 'ROLE',
            trailingColor: t.lime,
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _buildRoleCard(
                    t: t,
                    signupViewModel: signupViewModel,
                    value: 'normal',
                    levelTag: 'LVL 01',
                    title: l10n.normalUser,
                    subtitle: l10n.normalUserDesc,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildRoleCard(
                    t: t,
                    signupViewModel: signupViewModel,
                    value: 'admin',
                    levelTag: isAdmin ? 'LVL 09 // ACTIVE' : 'LVL 09',
                    title: l10n.administrator,
                    subtitle: l10n.administratorDesc,
                  ),
                ),
              ],
            ),
          ),
          if (isAdmin) ...[
            const SizedBox(height: 12),
            _buildOrganizationCreationPanel(t, l10n, signupViewModel),
          ],
          const SizedBox(height: 12),
          _buildOrganizationJoinPanel(t, l10n, signupViewModel),
        ],
      ),
    );
  }

  Widget _buildRoleCard({
    required TerminalThemeContext t,
    required dynamic signupViewModel,
    required String value,
    required String levelTag,
    required String title,
    required String subtitle,
  }) {
    final isSelected = signupViewModel.model.selectedRole == value;
    final selectedBg = t.isLight
        ? t.lime.withValues(alpha: 0.12)
        : TerminalTheme.darkPrimaryContainer;

    return Material(
      color: isSelected ? selectedBg : t.card,
      child: InkWell(
        onTap: () {
          signupViewModel.model.selectedRole = value;
          signupViewModel.notifyListeners();
        },
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? t.lime : t.line,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      levelTag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: isSelected ? t.lime : t.muted,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: isSelected ? t.lime : t.bg,
                      border: Border.all(
                        color: isSelected ? t.lime : t.line,
                        width: 1,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: t.display(
                  size: 14,
                  weight: FontWeight.w800,
                  color: isSelected ? t.lime : t.text,
                  letterSpacing: 0.1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w500,
                  color: isSelected ? t.text : t.muted,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrganizationCreationPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
    dynamic signupViewModel,
  ) {
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.organizationSetupSection,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Text(
                'NESTED',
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
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.createNewOrg,
                      style: t.display(
                        size: 13,
                        weight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.createNewOrgDesc,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              BauhausSwitch(
                value: signupViewModel.model.isCreatingOrganization,
                onChanged: (value) {
                  signupViewModel.model.isCreatingOrganization = value;
                  signupViewModel.notifyListeners();
                },
                variant: BauhausSwitchVariant.primary,
              ),
            ],
          ),
          if (signupViewModel.model.isCreatingOrganization) ...[
            const SizedBox(height: 12),
            BauhausTextField(
              controller: signupViewModel.model.organizationNameController,
              label: l10n.organizationNameHint,
              hintText: l10n.organizationNameHint,
              prefixIcon: Icon(Iconsax.building_4, color: t.muted, size: 17),
              validator: (value) {
                if (signupViewModel.model.isCreatingOrganization &&
                    (value == null || value.isEmpty)) {
                  return l10n.organizationNameRequired;
                }
                return null;
              },
              onChanged: (value) {
                signupViewModel.model.organizationNameController.text = value;
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOrganizationJoinPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
    dynamic signupViewModel,
  ) {
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.joinOrgSection,
                      style: t.display(
                        size: 13,
                        weight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.joinExistingOrgDesc,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              BauhausSwitch(
                value: signupViewModel.model.isJoiningOrganization,
                onChanged: (value) {
                  signupViewModel.model.isJoiningOrganization = value;
                  signupViewModel.notifyListeners();
                },
                variant: BauhausSwitchVariant.primary,
              ),
            ],
          ),
          if (signupViewModel.model.isJoiningOrganization) ...[
            const SizedBox(height: 12),
            BauhausTextField(
              controller: signupViewModel.model.organizationCodeController,
              label: l10n.organizationCodeHint,
              hintText: 'Enter code',
              prefixIcon: Icon(Iconsax.key, color: t.muted, size: 17),
              validator: (value) {
                if (signupViewModel.model.isJoiningOrganization &&
                    (value == null || value.isEmpty)) {
                  return l10n.organizationCodeRequired;
                }
                return null;
              },
              onChanged: (value) {
                signupViewModel.model.organizationCodeController.text = value;
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSecurityPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
    dynamic signupViewModel,
  ) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildPanelHeader(
            t: t,
            number: '03',
            title: l10n.securitySection,
            trailing: 'ENCRYPTED',
            trailingColor: t.orange,
          ),
          const SizedBox(height: 14),
          BauhausTextField(
            controller: signupViewModel.model.passwordController,
            label: l10n.passwordLabel,
            hintText: l10n.passwordMinLength,
            prefixIcon: Icon(Iconsax.lock, color: t.muted, size: 17),
            obscureText: !_isPasswordVisible,
            suffixIcon: IconButton(
              tooltip: _isPasswordVisible
                  ? l10n.hidePassword
                  : l10n.showPassword,
              icon: Icon(
                _isPasswordVisible ? Iconsax.eye : Iconsax.eye_slash,
                color: _isPasswordVisible ? t.lime : t.muted,
                size: 18,
              ),
              onPressed: () {
                setState(() {
                  _isPasswordVisible = !_isPasswordVisible;
                });
              },
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return l10n.passwordRequired;
              }
              if (value.length < 8) {
                return l10n.passwordRuleMinLength;
              }
              if (!RegExp(r'[A-Z]').hasMatch(value)) {
                return l10n.passwordRuleUppercase;
              }
              if (!RegExp(r'[0-9]').hasMatch(value)) {
                return l10n.passwordRuleDigit;
              }
              if (!RegExp(r'[^A-Za-z0-9]').hasMatch(value)) {
                return l10n.passwordRuleSpecial;
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          BauhausTextField(
            controller: signupViewModel.model.confirmPasswordController,
            label: l10n.confirmPasswordHint,
            hintText: l10n.reenterPassword,
            prefixIcon: Icon(Iconsax.lock, color: t.muted, size: 17),
            obscureText: !_isConfirmPasswordVisible,
            suffixIcon: IconButton(
              tooltip: _isConfirmPasswordVisible
                  ? l10n.hidePassword
                  : l10n.showPassword,
              icon: Icon(
                _isConfirmPasswordVisible ? Iconsax.eye : Iconsax.eye_slash,
                color: _isConfirmPasswordVisible ? t.lime : t.muted,
                size: 18,
              ),
              onPressed: () {
                setState(() {
                  _isConfirmPasswordVisible = !_isConfirmPasswordVisible;
                });
              },
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return l10n.confirmPasswordRequired;
              }
              if (value != signupViewModel.model.passwordController.text) {
                return l10n.passwordsDoNotMatch;
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: signupViewModel.model.passwordController,
            builder: (context, value, _) {
              final score = _passwordStrengthScore(value.text);
              final label = switch (score) {
                0 => 'STRENGTH: NONE',
                1 || 2 => 'STRENGTH: WEAK',
                3 => 'STRENGTH: GOOD',
                _ => 'STRENGTH: OPTIMAL',
              };
              final accent = score == 0
                  ? t.muted
                  : (score <= 2 ? t.orange : t.lime);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'ENTROPY METER',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      Text(
                        label,
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: accent,
                          letterSpacing: 0.7,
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
                              color: i < score ? accent : t.bg,
                              border: Border.all(
                                color: i < score ? accent : t.line,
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
        ],
      ),
    );
  }

  Future<void> _handleSignup(
    dynamic signupViewModel,
    FlushBarWidget flushBarWidget,
  ) async {
    if (_formKey.currentState!.validate()) {
      signupViewModel.model.validateFields();
      if (signupViewModel.model.isValid) {
        try {
          final signupRoute = ModalRoute.of(context);
          showAlertDialog(context);
          final response = await signupViewModel.signup(context, _formKey);
          if (!mounted) return;
          Navigator.pop(context);

          if (response.success) {
            flushBarWidget.flushBar(
              title: response.title,
              message: response.message,
              backgroundColor: response.surfaceColor,
              context: context,
            );

            Future.delayed(const Duration(milliseconds: 1200), () {
              if (!mounted) return;
              if (ModalRoute.of(context) != signupRoute) return;
              Navigator.of(context).pop();
            });
          } else {
            flushBarWidget.flushBar(
              title: response.title,
              message: response.message,
              backgroundColor: response.surfaceColor,
              context: context,
            );
          }
        } catch (e, stackTrace) {
          debugPrint("Exception caught in _handleSignup: $e");
          debugPrint("Stack trace: $stackTrace");
          if (!mounted) return;
          Navigator.pop(context);
          final l10n = AppLocalizations.of(context)!;
          final t = TerminalTheme.forContext(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.anErrorOccurredTryAgain),
              backgroundColor: t.error,
            ),
          );
        }
      } else {
        final l10n = AppLocalizations.of(context)!;
        final t = TerminalTheme.forContext(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.pleaseFillAllFields),
            backgroundColor: t.warning,
          ),
        );
      }
    }
  }

  Widget _buildLoginLink(TerminalThemeContext t, AppLocalizations l10n) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          l10n.alreadyHaveAccount,
          style: t.mono(size: 10.5, weight: FontWeight.w600, color: t.muted),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Text(
            l10n.loginLink.toUpperCase(),
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: t.lime,
              letterSpacing: 0.6,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}
