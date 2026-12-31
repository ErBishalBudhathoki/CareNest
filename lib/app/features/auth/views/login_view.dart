import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/auth/widgets/auth_loading_indicator.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_liquid_animation.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax/iconsax.dart';

class LoginView extends StatelessWidget {
  const LoginView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _LoginViewBody(),
    );
  }
}

class _LoginViewBody extends ConsumerStatefulWidget {
  const _LoginViewBody();

  @override
  ConsumerState<_LoginViewBody> createState() => _LoginViewBodyState();
}

class _LoginViewBodyState extends ConsumerState<_LoginViewBody>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.16), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(loginViewModelProvider);
    final loginViewModel = ref.read(loginViewModelProvider.notifier);
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final size = MediaQuery.of(context).size;
    final bool isSmallScreen = size.height < 700;
    final double waveBaseHeight = isSmallScreen
        ? size.height * 0.26
        : size.height * 0.28;
    // The dual sine wave extends up to ~21px below waveBaseHeight.
    final double formTop = waveBaseHeight + (isSmallScreen ? 40 : 50);
    final waveFrontColor = t.isLight ? t.lime : TerminalTheme.lime;
    final waveIconBrightness =
        ThemeData.estimateBrightnessForColor(waveFrontColor) == Brightness.dark
        ? Brightness.light
        : Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: waveIconBrightness,
        systemNavigationBarColor: t.bg,
        systemNavigationBarIconBrightness: t.isLight
            ? Brightness.dark
            : Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: t.bg,
        body: AuthLoadingOverlay(
          isLoading: loginViewModel.isLoading,
          loadingMessage: l10n.signingIn,
          child: Stack(
            children: [
              Container(color: t.bg),

              // Dual-layer animated wave header
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: BauhausLiquidAnimation(
                  height: waveBaseHeight + 28,
                  yOffset: waveBaseHeight - 4,
                  backColor: t.cobalt,
                  frontColor: waveFrontColor,
                  strokeColor: t.line,
                ),
              ),

              // Clean sharp identity card over the wave
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: waveBaseHeight,
                child: _buildHeaderCard(context, t, l10n, isSmallScreen, size),
              ),

              // Main scrollable login panel with clear separation below wave
              Positioned(
                top: formTop,
                left: 0,
                right: 0,
                bottom: 0,
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: size.width > 600 ? 64 : 20,
                        right: size.width > 600 ? 64 : 20,
                        top: 0,
                        bottom: MediaQuery.of(context).padding.bottom + 24,
                      ),
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: _buildLoginForm(
                            context,
                            t,
                            l10n,
                            loginViewModel,
                            isSmallScreen,
                            size,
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
      ),
    );
  }

  Widget _buildHeaderCard(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    bool isSmallScreen,
    Size size,
  ) {
    final topPad = MediaQuery.of(context).padding.top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        size.width > 600 ? 64 : 20,
        topPad + (isSmallScreen ? 8 : 14),
        size.width > 600 ? 64 : 20,
        isSmallScreen ? 16 : 22,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: size.width > 600 ? 440 : double.infinity,
          ),
          child: SizedBox(
            width: double.infinity,
            child: TerminalPanel(
              color: t.panel,
              borderColor: t.line,
              borderWidth: 2,
              padding: EdgeInsets.symmetric(
                vertical: isSmallScreen ? 16 : 20,
                horizontal: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.loginWelcome.toUpperCase(),
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.loginTitle.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: isSmallScreen ? 28 : 32,
                      weight: FontWeight.w900,
                      color: t.text,
                      letterSpacing: 1.8,
                      height: 1.05,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    dynamic loginViewModel,
    bool isSmallScreen,
    Size size,
  ) {
    final linkColor = t.isLight ? t.cobalt : t.lime;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: size.width > 600 ? 440 : double.infinity,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TerminalPanel(
            color: t.card,
            borderColor: t.line,
            borderWidth: 2,
            padding: EdgeInsets.all(isSmallScreen ? 18 : 22),
            child: Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Email field
                    BauhausTextField(
                      controller: loginViewModel.model.emailController,
                      label: l10n.emailLabel,
                      hintText: l10n.emailHint,
                      prefixIcon: Icon(Iconsax.sms, color: t.muted, size: 19),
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

                    SizedBox(height: isSmallScreen ? 14 : 16),

                    // Password field
                    Consumer(
                      builder: (context, ref, child) {
                        ref.watch(loginViewModelProvider);
                        final viewModel = ref.read(
                          loginViewModelProvider.notifier,
                        );
                        return BauhausTextField(
                          controller: viewModel.model.passwordController,
                          label: l10n.passwordLabel,
                          hintText: l10n.passwordHint,
                          prefixIcon: Icon(
                            Iconsax.lock,
                            color: t.muted,
                            size: 19,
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
                              color: t.muted,
                              size: 19,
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

                    SizedBox(height: isSmallScreen ? 10 : 12),

                    // Forgot password link
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.pushNamed(context, '/forgotPassword');
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          l10n.forgotPassword,
                          style: t.mono(
                            size: 11.5,
                            weight: FontWeight.w700,
                            color: linkColor,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: isSmallScreen ? 14 : 18),

                    // Primary sign-in CTA
                    TerminalActionButton(
                      label: l10n.signInButton,
                      icon: Iconsax.login,
                      background: t.isLight ? t.lime : TerminalTheme.lime,
                      foreground: terminalInkOn(
                        t.isLight ? t.lime : TerminalTheme.lime,
                      ),
                      isLoading: loginViewModel.isLoading,
                      uppercase: false,
                      height: 48,
                      onPressed: () async {
                        if (_formKey.currentState!.validate()) {
                          await loginViewModel.login(context);
                        }
                      },
                    ),

                    SizedBox(height: isSmallScreen ? 16 : 18),

                    // Divider
                    Row(
                      children: [
                        Expanded(child: Container(height: 1.5, color: t.line)),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: t.panel,
                            border: Border.all(color: t.line, width: 1.5),
                          ),
                          child: Text(
                            l10n.or.toUpperCase(),
                            style: t.mono(
                              size: 10,
                              weight: FontWeight.w800,
                              color: t.muted,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                        Expanded(child: Container(height: 1.5, color: t.line)),
                      ],
                    ),

                    SizedBox(height: isSmallScreen ? 16 : 18),

                    // Secondary create account button
                    TerminalActionButton(
                      label: l10n.createAccount,
                      icon: Iconsax.user_add,
                      outlined: true,
                      uppercase: false,
                      borderColor: t.line,
                      foreground: t.text,
                      height: 46,
                      onPressed: () {
                        Navigator.pushNamed(context, '/signup');
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          SizedBox(height: isSmallScreen ? 14 : 18),

          // Security footer
          _buildTrustFooter(context, t, l10n),
        ],
      ),
    );
  }

  Widget _buildTrustFooter(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1.5,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.cobalt,
              border: Border.all(color: t.line, width: 1.5),
            ),
            child: Icon(
              Iconsax.shield_tick,
              size: 17,
              color: terminalInkOn(t.cobalt),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.securedWith256Bit,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.text,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.copyright,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
