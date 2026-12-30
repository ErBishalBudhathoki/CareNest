import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';

import '../constants/onboarding_app_constants.dart';

class OnboardingAppSignup extends StatefulWidget {
  final VoidCallback onNext;

  const OnboardingAppSignup({super.key, required this.onNext});

  @override
  State<OnboardingAppSignup> createState() => _OnboardingAppSignupState();
}

class _OnboardingAppSignupState extends State<OnboardingAppSignup>
    with SingleTickerProviderStateMixin {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  String? _emailError;
  String? _passwordError;
  bool _obscurePassword = true;

  late final AnimationController _entryCtrl;
  late final Animation<double> _headlineOp;
  late final Animation<Offset> _headlineSlide;
  late final Animation<double> _formOp;
  late final Animation<double> _ctaOp;

  static const List<String> _capabilities = [
    'Automated NDIS rostering & live shift dispatch',
    'Instant compliance tracking & incident logging',
    'Real-time participant budget & claim sync',
  ];

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: OnboardingDurations.entryFadeSlide,
    );
    _headlineOp = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryCtrl,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );
    _headlineSlide =
        Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entryCtrl,
            curve: const Interval(0.0, 0.5, curve: Curves.easeOutCubic),
          ),
        );
    _formOp = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryCtrl,
        curve: const Interval(0.25, 0.8, curve: Curves.easeOut),
      ),
    );
    _ctaOp = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryCtrl,
        curve: const Interval(0.45, 1.0, curve: Curves.easeOut),
      ),
    );
    _entryCtrl.forward();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() {
      _emailError = null;
      _passwordError = null;
    });
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty) {
      setState(() => _emailError = 'Email is required');
      return;
    }
    if (!email.contains('@')) {
      setState(() => _emailError = 'Enter a valid email');
      return;
    }
    if (password.length < 8) {
      setState(() => _passwordError = 'At least 8 characters');
      return;
    }
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final badgeBg = t.isLight
        ? t.lime.withValues(alpha: 0.14)
        : t.primaryContainer;

    return Scaffold(
      backgroundColor: t.bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'LAUNCH ACCESS // 03 OF 03',
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                        Text(
                          'READY',
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: t.lime,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: Container(height: 6, color: t.lime)),
                        const SizedBox(width: 4),
                        Expanded(child: Container(height: 6, color: t.lime)),
                        const SizedBox(width: 4),
                        Expanded(child: Container(height: 6, color: t.lime)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SlideTransition(
                      position: _headlineSlide,
                      child: FadeTransition(
                        opacity: _headlineOp,
                        child: Container(
                          decoration: BoxDecoration(
                            color: t.panel,
                            border: Border.all(color: t.line, width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(height: 2, color: t.lime),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Container(
                                          width: 52,
                                          height: 52,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: badgeBg,
                                            border: Border.all(
                                              color: t.lime,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.admin_panel_settings,
                                            size: 28,
                                            color: t.lime,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: t.card,
                                            border: Border.all(
                                              color: t.line,
                                              width: 1,
                                            ),
                                          ),
                                          child: Text(
                                            'SYS.V4.9',
                                            style: t.mono(
                                              size: 10,
                                              weight: FontWeight.w700,
                                              color: t.muted,
                                              letterSpacing: 0.7,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      OnboardingContent.signupHeadline
                                          .replaceAll('\n', ' ')
                                          .toUpperCase(),
                                      style: t.display(
                                        size: 24,
                                        weight: FontWeight.w800,
                                        color: t.text,
                                        height: 1.15,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      OnboardingContent.signupSubtext,
                                      style: t.display(
                                        size: 13,
                                        weight: FontWeight.w500,
                                        color: t.muted,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Container(height: 1, color: t.line),
                                    const SizedBox(height: 12),
                                    for (
                                      var i = 0;
                                      i < _capabilities.length;
                                      i++
                                    ) ...[
                                      if (i > 0) const SizedBox(height: 10),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            margin: const EdgeInsets.only(
                                              top: 5,
                                            ),
                                            color: t.lime,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _capabilities[i],
                                              style: t.display(
                                                size: 13,
                                                weight: FontWeight.w600,
                                                color: t.text,
                                                height: 1.35,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FadeTransition(
                      opacity: _formOp,
                      child: TerminalPanel(
                        color: t.panel,
                        borderColor: t.line,
                        borderWidth: 1,
                        stripeColor: t.cobalt,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TerminalSectionBar(
                              title: 'Operator Credentials',
                              trailing: 'ENCRYPTED',
                              accent: t.cobalt,
                            ),
                            const SizedBox(height: 14),
                            _TerminalField(
                              controller: _emailCtrl,
                              focusNode: _emailFocus,
                              label: '01 // Email',
                              hint: 'you@example.com',
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              error: _emailError,
                              onChanged: (_) {
                                if (_emailError != null) {
                                  setState(() => _emailError = null);
                                }
                              },
                              onSubmitted: (_) => _passwordFocus.requestFocus(),
                            ),
                            const SizedBox(height: 14),
                            _TerminalField(
                              controller: _passwordCtrl,
                              focusNode: _passwordFocus,
                              label: '02 // Password',
                              hint: 'Min. 8 characters',
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              error: _passwordError,
                              suffix: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 18,
                                  color: t.muted,
                                ),
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () {
                                  setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  );
                                },
                              ),
                              onChanged: (_) {
                                if (_passwordError != null) {
                                  setState(() => _passwordError = null);
                                }
                              },
                              onSubmitted: (_) => _submit(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            FadeTransition(
              opacity: _ctaOp,
              child: TerminalBottomActionBar(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TerminalActionButton(
                      label: 'Create Account →',
                      onPressed: _submit,
                      height: 50,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'NDIS COMPLIANT • AUSTRALIAN HOSTED',
                      textAlign: TextAlign.center,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TerminalField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final String hint;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final String? error;
  final Widget? suffix;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  const _TerminalField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.hint,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.error,
    this.suffix,
    required this.onChanged,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    return AnimatedBuilder(
      animation: focusNode,
      builder: (context, _) {
        final hasError = error != null;
        final isFocused = focusNode.hasFocus;
        final borderColor = hasError ? t.error : (isFocused ? t.lime : t.line);
        final labelColor = hasError ? t.error : (isFocused ? t.lime : t.muted);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w700,
                color: labelColor,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(
                  color: borderColor,
                  width: isFocused || hasError ? 1.5 : 1,
                ),
              ),
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                obscureText: obscureText,
                keyboardType: keyboardType,
                textInputAction: textInputAction,
                onChanged: onChanged,
                onSubmitted: onSubmitted,
                style: t.mono(size: 13, weight: FontWeight.w600, color: t.text),
                decoration: InputDecoration(
                  filled: false,
                  hintText: hint,
                  hintStyle: t.mono(
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 13,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  suffixIcon: suffix,
                  isDense: true,
                ),
              ),
            ),
            if (hasError) ...[
              const SizedBox(height: 5),
              Row(
                children: [
                  Container(width: 5, height: 5, color: t.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      error!.toUpperCase(),
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.error,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
