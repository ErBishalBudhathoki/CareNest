import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import '../../../../shared/widgets/bauhaus_widgets.dart';
import '../../../../shared/widgets/terminal_kit.dart';
import '../../providers/onboarding_providers.dart';
import '../../utils/australian_validators.dart';

enum _FundType { apra, smsf }

class SuperannuationForm extends ConsumerStatefulWidget {
  final String superStatus;
  final String? fundName;
  final String? memberNumber;
  final String? usi;
  final VoidCallback onComplete;
  final bool showInlineActions;
  final Listenable? submitTrigger;

  const SuperannuationForm({
    super.key,
    required this.superStatus,
    required this.onComplete,
    this.fundName,
    this.memberNumber,
    this.usi,
    this.showInlineActions = true,
    this.submitTrigger,
  });

  @override
  ConsumerState<SuperannuationForm> createState() => _SuperannuationFormState();
}

class _SuperannuationFormState extends ConsumerState<SuperannuationForm> {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  final _formKey = GlobalKey<FormState>();
  _FundType _fundType = _FundType.apra;

  late final TextEditingController _fundNameCtrl;
  late final TextEditingController _fundAbnCtrl;
  late final TextEditingController _usiCtrl;
  late final TextEditingController _memberNumberCtrl;
  late final TextEditingController _employeeNameCtrl;
  late final TextEditingController _smsfEsaCtrl;
  late final TextEditingController _smsfBsbCtrl;
  late final TextEditingController _smsfAccountCtrl;

  @override
  void initState() {
    super.initState();
    _fundNameCtrl = TextEditingController(text: widget.fundName ?? '');
    _fundAbnCtrl = TextEditingController();
    _usiCtrl = TextEditingController(text: widget.usi ?? '');
    _memberNumberCtrl = TextEditingController(text: widget.memberNumber ?? '');
    _employeeNameCtrl = TextEditingController();
    _smsfEsaCtrl = TextEditingController();
    _smsfBsbCtrl = TextEditingController();
    _smsfAccountCtrl = TextEditingController();
    widget.submitTrigger?.addListener(_onExternalSubmit);
  }

  @override
  void didUpdateWidget(covariant SuperannuationForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.submitTrigger != widget.submitTrigger) {
      oldWidget.submitTrigger?.removeListener(_onExternalSubmit);
      widget.submitTrigger?.addListener(_onExternalSubmit);
    }
  }

  @override
  void dispose() {
    widget.submitTrigger?.removeListener(_onExternalSubmit);
    _fundNameCtrl.dispose();
    _fundAbnCtrl.dispose();
    _usiCtrl.dispose();
    _memberNumberCtrl.dispose();
    _employeeNameCtrl.dispose();
    _smsfEsaCtrl.dispose();
    _smsfBsbCtrl.dispose();
    _smsfAccountCtrl.dispose();
    super.dispose();
  }

  void _onExternalSubmit() {
    if (!mounted || ref.read(onboardingViewModelProvider).isLoading) return;
    _submit();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(onboardingViewModelProvider).isLoading;
    final isApra = _fundType == _FundType.apra;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            borderWidth: 1.5,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border(bottom: BorderSide(color: t.line, width: 1)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '04 // SUPERANNUATION',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TerminalStatusChip(
                        label: 'ATO-COMPLIANT',
                        color: t.lime,
                        fontSize: 8.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'FUND SELECTION MODE',
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _FundTypeToggle(
                        selected: _fundType,
                        onChanged: (v) => setState(() => _fundType = v),
                      ),
                      const SizedBox(height: 14),
                      TerminalPanel(
                        color: t.bg,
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
                                    isApra
                                        ? 'APRA FUND DETAILS'
                                        : 'SMSF FUND DETAILS',
                                    style: t.mono(
                                      size: 10,
                                      weight: FontWeight.w800,
                                      color: t.lime,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                                Text(
                                  isApra ? 'APRA VERIFIED' : 'SELF-MANAGED',
                                  style: t.mono(
                                    size: 9.5,
                                    weight: FontWeight.w700,
                                    color: t.muted,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (isApra) ..._apraFields() else ..._smsfFields(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const TerminalNoticeBanner(
                        isError: false,
                        label: 'ATO',
                        message:
                            'You can skip superannuation now and update fund details later from your profile.',
                      ),
                      const SizedBox(height: 12),
                      TerminalActionButton(
                        label: 'Skip for now',
                        outlined: true,
                        height: 44,
                        icon: Icons.skip_next,
                        onPressed: isLoading ? null : _skip,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (widget.showInlineActions) ...[
            const SizedBox(height: 18),
            TerminalActionButton(
              label: 'Save & Continue',
              icon: Icons.arrow_forward,
              isLoading: isLoading,
              onPressed: isLoading ? null : _submit,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _apraFields() {
    return [
      BauhausTextField(
        controller: _fundNameCtrl,
        label: 'FUND NAME',
        hintText: 'e.g. AustralianSuper',
        textInputAction: TextInputAction.next,
        validator: _required,
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: BauhausTextField(
              controller: _usiCtrl,
              label: 'USI',
              hintText: 'ABN + 3 digits',
              textInputAction: TextInputAction.next,
              validator: _validateUsi,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: BauhausTextField(
              controller: _fundAbnCtrl,
              label: 'FUND ABN',
              hintText: '11 digits',
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              validator: _validateAbn,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      BauhausTextField(
        controller: _memberNumberCtrl,
        label: 'MEMBER / ACCOUNT NUMBER',
        hintText: 'Your fund member number',
        textInputAction: TextInputAction.next,
        validator: _validateMemberNumber,
      ),
      const SizedBox(height: 12),
      BauhausTextField(
        controller: _employeeNameCtrl,
        label: 'FULL NAME (AS ON FUND RECORD)',
        hintText: 'Must match your fund record',
        textInputAction: TextInputAction.done,
        validator: _required,
      ),
    ];
  }

  List<Widget> _smsfFields() {
    return [
      BauhausTextField(
        controller: _fundNameCtrl,
        label: 'SMSF NAME',
        hintText: 'e.g. Smith Family Super Fund',
        textInputAction: TextInputAction.next,
        validator: _required,
      ),
      const SizedBox(height: 12),
      BauhausTextField(
        controller: _fundAbnCtrl,
        label: 'SMSF ABN',
        hintText: '12 345 678 901',
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(11),
        ],
        validator: _validateAbn,
      ),
      const SizedBox(height: 12),
      BauhausTextField(
        controller: _smsfEsaCtrl,
        label: 'ESA (ELECTRONIC SERVICE ADDRESS)',
        hintText: 'Alphanumeric, no spaces',
        textInputAction: TextInputAction.next,
        validator: _validateEsa,
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: BauhausTextField(
              controller: _smsfBsbCtrl,
              label: 'BSB',
              hintText: 'XXX-XXX',
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              validator: _validateBsb,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 7,
            child: BauhausTextField(
              controller: _smsfAccountCtrl,
              label: 'ACCOUNT NUMBER',
              hintText: 'Up to 9 digits',
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              validator: _validateSmsfAccount,
            ),
          ),
        ],
      ),
    ];
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  String? _validateAbn(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 'Required';
    if (digits.length != 11) return 'ABN must be 11 digits';
    if (!isValidAbn(digits)) return 'Invalid ABN (checksum failed)';
    return null;
  }

  String? _validateUsi(String? v) {
    final clean = stripNonAlphaNumeric(v ?? '');
    if (clean.isEmpty) return 'Required';
    if (clean.length < 9 || clean.length > 14) {
      return 'USI must be 9 to 14 characters';
    }
    return null;
  }

  String? _validateMemberNumber(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Required';
    if (s.length < 5 || s.length > 20) {
      return 'Must be 5 to 20 characters';
    }
    return null;
  }

  String? _validateEsa(String? v) {
    final clean = stripNonAlphaNumeric(v ?? '');
    if (clean.isEmpty) return 'Required';
    if (clean.length > 16) {
      return 'ESA must be 16 characters or fewer';
    }
    if ((v ?? '').contains(' ')) {
      return 'ESA must not contain spaces';
    }
    return null;
  }

  String? _validateBsb(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 'Required';
    if (digits.length != 6) return 'BSB must be 6 digits';
    return null;
  }

  String? _validateSmsfAccount(String? v) {
    final digits = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 'Required';
    if (digits.length > 9) {
      return 'Account number must be 9 digits or fewer';
    }
    return null;
  }

  Future<void> _skip() async {
    await ref.read(onboardingViewModelProvider.notifier).updateStep(
      'superannuation',
      {
        'fundType': 'apra',
        'fundName': '',
        'fundAbn': '',
        'currentStep': 4,
        'skipped': true,
      },
    );
    if (mounted) {
      widget.onComplete();
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final isApra = _fundType == _FundType.apra;
    final data = <String, dynamic>{
      'fundType': isApra ? 'apra' : 'smsf',
      'fundName': _fundNameCtrl.text.trim(),
      'fundAbn': _fundAbnCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
      'currentStep': 4,
    };

    if (isApra) {
      data['usi'] = _usiCtrl.text.trim().toUpperCase();
      data['memberNumber'] = _memberNumberCtrl.text.trim();
      data['employeeName'] = _employeeNameCtrl.text.trim();
    } else {
      data['smsfEsa'] = _smsfEsaCtrl.text.trim();
      data['smsfBsb'] = _smsfBsbCtrl.text.trim();
      data['smsfAccountNumber'] = _smsfAccountCtrl.text.trim();
    }

    await ref
        .read(onboardingViewModelProvider.notifier)
        .updateStep('superannuation', data);

    if (mounted) {
      widget.onComplete();
    }
  }
}

class _FundTypeToggle extends StatelessWidget {
  final _FundType selected;
  final ValueChanged<_FundType> onChanged;

  const _FundTypeToggle({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    return Container(
      decoration: BoxDecoration(border: Border.all(color: t.line, width: 1.5)),
      child: Row(
        children: [
          Expanded(
            child: _Option(
              label: 'STANDARD FUND\n(APRA)',
              isSelected: selected == _FundType.apra,
              showRightBorder: true,
              onTap: () => onChanged(_FundType.apra),
            ),
          ),
          Expanded(
            child: _Option(
              label: 'SELF-MANAGED\n(SMSF)',
              isSelected: selected == _FundType.smsf,
              showRightBorder: false,
              onTap: () => onChanged(_FundType.smsf),
            ),
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool showRightBorder;
  final VoidCallback onTap;

  const _Option({
    required this.label,
    required this.isSelected,
    required this.showRightBorder,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label.replaceAll('\n', ' '),
      child: Material(
        color: isSelected ? t.lime : t.card,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              border: showRightBorder
                  ? Border(right: BorderSide(color: t.line, width: 1))
                  : null,
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w800,
                color: isSelected ? t.onPrimary : t.muted,
                letterSpacing: 0.5,
                height: 1.25,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
