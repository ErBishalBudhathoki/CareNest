import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/auth/widgets/auth_loading_indicator.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';

/// Dark Kinetic Terminal entry portal for CareNest authentication.
class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key});

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late AnimationController _enterController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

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
          ref.watch(loginViewModelProvider);
          final loginViewModel = ref.read(loginViewModelProvider.notifier);

          final overlayStyle = SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: t.isLight
                ? Brightness.dark
                : Brightness.light,
            statusBarBrightness: t.isLight ? Brightness.light : Brightness.dark,
            systemNavigationBarColor: t.panel,
            systemNavigationBarIconBrightness: t.isLight
                ? Brightness.dark
                : Brightness.light,
          );

          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: overlayStyle,
            child: Scaffold(
              backgroundColor: t.bg,
              body: AuthLoadingOverlay(
                isLoading: loginViewModel.isLoading,
                loadingMessage: l10n.signingIn,
                child: Column(
                  children: [
                    _buildStatusHeader(context, t),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth > 600;
                          final hPad = isWide ? 48.0 : 14.0;
                          return SingleChildScrollView(
                            physics: const ClampingScrollPhysics(),
                            padding: EdgeInsets.symmetric(
                              horizontal: hPad,
                              vertical: 20,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: (constraints.maxHeight - 40).clamp(
                                  0.0,
                                  double.infinity,
                                ),
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 420,
                                  ),
                                  child: FadeTransition(
                                    opacity: _fadeAnimation,
                                    child: SlideTransition(
                                      position: _slideAnimation,
                                      child: _buildMainContent(
                                        context,
                                        t,
                                        l10n,
                                        loginViewModel,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    _buildSecurityFooter(context, t, l10n),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusHeader(BuildContext context, TerminalThemeContext t) {
    final topPad = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14, topPad + 12, 14, 12),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: t.lime,
              border: Border.all(color: t.line, width: 1),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.shield_outlined,
              size: 14,
              color: terminalInkOn(t.lime),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'CARENEST // ACCESS TERMINAL',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 11,
                weight: FontWeight.w700,
                color: t.text,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: t.bg,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 6, height: 6, color: t.lime),
                const SizedBox(width: 6),
                Text(
                  'SYS_READY',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    dynamic loginViewModel,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Wordmark & Portal Subtitle
        Text(
          l10n.loginWelcome.toUpperCase(),
          style: t.mono(
            size: 10.5,
            weight: FontWeight.w700,
            color: t.lime,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.loginTitle.toUpperCase(),
          style: t.display(
            size: 32,
            weight: FontWeight.w800,
            color: t.text,
            letterSpacing: -0.4,
            height: 1.08,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'NDIS CARE MANAGEMENT PORTAL',
          style: t.mono(
            size: 11,
            weight: FontWeight.w600,
            color: t.muted,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 20),

        // Numbered Credential Terminal Panel
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1.5,
          stripeColor: t.lime,
          padding: const EdgeInsets.all(18),
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Theme(
                data: _recessedInputTheme(context, t),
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
                            'CREDENTIALS',
                            style: t.mono(
                              size: 10.5,
                              weight: FontWeight.w800,
                              color: t.text,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        Text(
                          'AUTH',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Divider(color: t.line, height: 1, thickness: 1),
                    const SizedBox(height: 16),

                    // Email Field
                    BauhausTextField(
                      controller: loginViewModel.model.emailController,
                      label: l10n.emailLabel.toUpperCase(),
                      hintText: l10n.emailHint,
                      prefixIcon: Icon(Iconsax.sms, color: t.muted, size: 18),
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value?.isEmpty ?? true) {
                          return l10n.emailRequired;
                        }
                        if (!RegExp(
                          r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                        ).hasMatch(value!)) {
                          return l10n.emailInvalid;
                        }
                        return null;
                      },
                      onChanged: (value) {
                        loginViewModel.model.validateEmail(value);
                      },
                    ),
                    const SizedBox(height: 14),

                    // Password Field
                    Consumer(
                      builder: (context, ref, child) {
                        ref.watch(loginViewModelProvider);
                        final viewModel = ref.read(
                          loginViewModelProvider.notifier,
                        );
                        return BauhausTextField(
                          controller: viewModel.model.passwordController,
                          label: l10n.passwordLabel.toUpperCase(),
                          hintText: l10n.passwordHint,
                          prefixIcon: Icon(
                            Iconsax.lock,
                            color: t.muted,
                            size: 18,
                          ),
                          obscureText: !viewModel.model.isVisible,
                          autofillHints: const [AutofillHints.password],
                          textInputAction: TextInputAction.done,
                          suffixIcon: IconButton(
                            tooltip: viewModel.model.isVisible
                                ? l10n.hidePassword
                                : l10n.showPassword,
                            icon: Icon(
                              viewModel.model.isVisible
                                  ? Iconsax.eye
                                  : Iconsax.eye_slash,
                              color: viewModel.model.isVisible
                                  ? t.lime
                                  : t.muted,
                              size: 18,
                            ),
                            onPressed: () {
                              viewModel.togglePasswordVisibility();
                            },
                          ),
                          validator: (value) {
                            if (value?.isEmpty ?? true) {
                              return l10n.passwordRequired;
                            }
                            return null;
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 12),

                    // Forgot Password Link
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.pushNamed(context, '/forgotPassword');
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          l10n.forgotPassword.toUpperCase(),
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: t.cobalt,
                            letterSpacing: 0.6,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Primary Authenticate CTA
                    TerminalActionButton(
                      label: l10n.signInButton,
                      icon: Icons.arrow_forward,
                      isLoading: loginViewModel.isLoading,
                      height: 48,
                      onPressed: () async {
                        if (_formKey.currentState!.validate()) {
                          await loginViewModel.login(context);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Crisp OR Divider
        Row(
          children: [
            Expanded(child: Container(height: 1, color: t.line)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                l10n.or.toUpperCase(),
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            Expanded(child: Container(height: 1, color: t.line)),
          ],
        ),
        const SizedBox(height: 16),

        // Secondary Create Account Panel CTA
        TerminalActionButton(
          label: l10n.createAccount,
          outlined: true,
          borderColor: t.line,
          foreground: t.text,
          height: 48,
          onPressed: () {
            Navigator.pushNamed(context, '/signup');
          },
        ),
      ],
    );
  }

  Widget _buildSecurityFooter(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14, 12, 14, 12 + bottomPad),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(top: BorderSide(color: t.line, width: 1.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: t.bg,
                  border: Border.all(color: t.lime, width: 1),
                ),
                alignment: Alignment.center,
                child: Icon(Iconsax.shield_tick, size: 11, color: t.lime),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l10n.securedWith256Bit.toUpperCase(),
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
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.copyright.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 9,
              weight: FontWeight.w500,
              color: t.muted.withValues(alpha: 0.8),
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
