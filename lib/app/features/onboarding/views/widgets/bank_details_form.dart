import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import '../../../../shared/widgets/bauhaus_widgets.dart';
import '../../../../shared/widgets/terminal_kit.dart';
import '../../providers/onboarding_providers.dart';

class BankDetailsForm extends ConsumerStatefulWidget {
  final String status;
  final String? bankName;
  final String? accountName;
  final String? bsb;
  final String? accountNumber;
  final VoidCallback onComplete;
  final bool showInlineActions;
  final Listenable? submitTrigger;

  const BankDetailsForm({
    super.key,
    required this.status,
    this.bankName,
    this.accountName,
    this.bsb,
    this.accountNumber,
    required this.onComplete,
    this.showInlineActions = true,
    this.submitTrigger,
  });

  @override
  ConsumerState<BankDetailsForm> createState() => _BankDetailsFormState();
}

class _BankDetailsFormState extends ConsumerState<BankDetailsForm> {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _bankNameController;
  late final TextEditingController _accountNameController;
  late final TextEditingController _bsbController;
  late final TextEditingController _accountNumberController;

  @override
  void initState() {
    super.initState();
    _bankNameController = TextEditingController(text: widget.bankName);
    _accountNameController = TextEditingController(text: widget.accountName);
    _bsbController = TextEditingController(text: widget.bsb);
    _accountNumberController = TextEditingController(
      text: widget.accountNumber,
    );
    widget.submitTrigger?.addListener(_onExternalSubmit);
  }

  @override
  void didUpdateWidget(covariant BankDetailsForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.submitTrigger != widget.submitTrigger) {
      oldWidget.submitTrigger?.removeListener(_onExternalSubmit);
      widget.submitTrigger?.addListener(_onExternalSubmit);
    }
  }

  @override
  void dispose() {
    widget.submitTrigger?.removeListener(_onExternalSubmit);
    _bankNameController.dispose();
    _accountNameController.dispose();
    _bsbController.dispose();
    _accountNumberController.dispose();
    super.dispose();
  }

  void _onExternalSubmit() {
    if (!mounted || ref.read(onboardingViewModelProvider).isLoading) return;
    _submit();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(onboardingViewModelProvider).isLoading;
    final bsbDigits = _bsbController.text.replaceAll('-', '');
    final accountDigits = _accountNumberController.text.replaceAll(' ', '');
    final hasValidBsb = bsbDigits.length == 6;
    final hasValidAccount = accountDigits.length == 8;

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
                    horizontal: 14,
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
                          '02 // PAYOUT ACCOUNT',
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
                        label: 'ENCRYPTED',
                        color: t.cobalt,
                        filled: true,
                        fontSize: 9,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TerminalNoticeBanner(
                        isError: false,
                        label: (hasValidBsb && hasValidAccount)
                            ? 'READY'
                            : 'PAYROLL',
                        message: (hasValidBsb && hasValidAccount)
                            ? 'BSB & account format ready for direct credit payroll.'
                            : 'Payroll disbursement occurs fortnightly via direct credit.',
                      ),
                      const SizedBox(height: 14),
                      BauhausTextField(
                        controller: _bankNameController,
                        label: 'BANK NAME',
                        hintText: 'e.g. Commonwealth Bank',
                        textInputAction: TextInputAction.next,
                        prefixIcon: const Icon(
                          Icons.account_balance_outlined,
                          size: 18,
                        ),
                        validator: _requiredValidator,
                      ),
                      const SizedBox(height: 14),
                      BauhausTextField(
                        controller: _accountNameController,
                        label: 'ACCOUNT NAME',
                        hintText: 'Full name on the account',
                        textInputAction: TextInputAction.next,
                        prefixIcon: const Icon(Icons.badge_outlined, size: 18),
                        validator: _requiredValidator,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: BauhausTextField(
                              controller: _bsbController,
                              label: 'BSB',
                              hintText: 'XXX-XXX',
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              validator: _bsbValidator,
                              onChanged: (_) => setState(() {}),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                                _BSBFormatter(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 7,
                            child: BauhausTextField(
                              controller: _accountNumberController,
                              label: 'ACCOUNT NUMBER',
                              hintText: '1234 5678',
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              validator: _accountNumberValidator,
                              onChanged: (_) => setState(() {}),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(8),
                                _AccountNumberFormatter(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        hasValidBsb
                            ? '✓ VALID AUSTRALIAN BSB FORMAT (6 DIGITS)'
                            : 'ENTER 6-DIGIT AUSTRALIAN BSB (XXX-XXX)',
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: hasValidBsb ? t.lime : t.muted,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: t.bg,
                    border: Border(top: BorderSide(color: t.line, width: 1)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lock_outline, size: 14, color: t.lime),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '256-BIT ENCRYPTED • NDIS PAYROLL SECURE',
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

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Required';
    }
    return null;
  }

  String? _bsbValidator(String? value) {
    final digits = (value ?? '').replaceAll('-', '');
    if (digits.isEmpty) return 'Required';
    if (digits.length != 6) return 'BSB must be 6 digits';
    return null;
  }

  String? _accountNumberValidator(String? value) {
    final digits = (value ?? '').replaceAll(' ', '');
    if (digits.isEmpty) return 'Required';
    if (digits.length != 8) return 'Must be exactly 8 digits';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    await ref
        .read(onboardingViewModelProvider.notifier)
        .updateStep('bankDetails', {
          'bankName': _bankNameController.text.trim(),
          'accountName': _accountNameController.text.trim(),
          'bsb': _bsbController.text.trim(),
          'accountNumber': _accountNumberController.text.trim(),
          'currentStep': 3,
        });

    if (mounted) {
      widget.onComplete();
    }
  }
}

class _BSBFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll('-', '');
    final buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && i % 3 == 0) {
        buffer.write('-');
      }
      buffer.write(digits[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _AccountNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(' ', '');
    if (digits.length <= 4) {
      return TextEditingValue(
        text: digits,
        selection: TextSelection.collapsed(offset: digits.length),
      );
    }
    final formatted = '${digits.substring(0, 4)} ${digits.substring(4)}';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
