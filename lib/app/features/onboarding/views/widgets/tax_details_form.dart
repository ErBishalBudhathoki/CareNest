import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import '../../../../shared/widgets/bauhaus_widgets.dart';
import '../../../../shared/widgets/terminal_kit.dart';
import '../../providers/onboarding_providers.dart';
import '../../utils/australian_validators.dart';

class TaxDetailsForm extends ConsumerStatefulWidget {
  final String taxStatus;
  final String? tfn;
  final String? taxScale;
  final VoidCallback onComplete;
  final bool showInlineActions;
  final Listenable? submitTrigger;

  const TaxDetailsForm({
    super.key,
    required this.taxStatus,
    required this.onComplete,
    this.tfn,
    this.taxScale,
    this.showInlineActions = true,
    this.submitTrigger,
  });

  @override
  ConsumerState<TaxDetailsForm> createState() => _TaxDetailsFormState();
}

class _TaxDetailsFormState extends ConsumerState<TaxDetailsForm> {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tfnController;
  late String _taxScale;
  bool _obscureTfn = true;

  @override
  void initState() {
    super.initState();
    _tfnController = TextEditingController(text: widget.tfn ?? '');
    _taxScale = widget.taxScale ?? 'tax-free-threshold';
    widget.submitTrigger?.addListener(_onExternalSubmit);
  }

  @override
  void didUpdateWidget(covariant TaxDetailsForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.submitTrigger != widget.submitTrigger) {
      oldWidget.submitTrigger?.removeListener(_onExternalSubmit);
      widget.submitTrigger?.addListener(_onExternalSubmit);
    }
  }

  @override
  void dispose() {
    widget.submitTrigger?.removeListener(_onExternalSubmit);
    _tfnController.dispose();
    super.dispose();
  }

  void _onExternalSubmit() {
    if (!mounted || ref.read(onboardingViewModelProvider).isLoading) return;
    _submit();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(onboardingViewModelProvider).isLoading;
    final tfnDigits = _tfnController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final tfnComplete = tfnDigits.length == 9;
    final tfnValid = tfnComplete && isValidTfn(tfnDigits);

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
                          '03 // TAX DECLARATION',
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
                        label: 'ATO-TFN',
                        color: t.lime,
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'TAX FILE NUMBER (TFN)',
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                          TerminalStatusChip(
                            label: 'ENCRYPTED',
                            color: t.cobalt,
                            filled: true,
                            fontSize: 8.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      BauhausTextField(
                        controller: _tfnController,
                        hintText: 'Enter 9 digit TFN',
                        obscureText: _obscureTfn,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => setState(() {}),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(9),
                        ],
                        suffixIcon: IconButton(
                          tooltip: _obscureTfn ? 'Show TFN' : 'Hide TFN',
                          icon: Icon(
                            _obscureTfn
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 19,
                            color: t.muted,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureTfn = !_obscureTfn;
                            });
                          },
                        ),
                        validator: _validateTfn,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        tfnComplete
                            ? (tfnValid
                                  ? '✓ VALID 9-DIGIT TFN (CHECKSUM PASSED)'
                                  : '✗ INVALID TFN (CHECKSUM FAILED)')
                            : '${tfnDigits.length} / 9 DIGITS ENTERED',
                        style: t
                            .mono(
                              size: 10,
                              weight: FontWeight.w700,
                              color: tfnComplete
                                  ? (tfnValid ? t.lime : t.error)
                                  : t.muted,
                              letterSpacing: 0.4,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'TAX SCALE',
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _TaxScaleOptionCard(
                        title: 'Claim Tax-Free Threshold',
                        subtitle: 'PRIMARY EMPLOYMENT SOURCE',
                        selected: _taxScale == 'tax-free-threshold',
                        onTap: () => setState(() {
                          _taxScale = 'tax-free-threshold';
                        }),
                      ),
                      const SizedBox(height: 8),
                      _TaxScaleOptionCard(
                        title: 'No Tax-Free Threshold',
                        subtitle: 'SECONDARY JOB OR NON-RESIDENT WITHHOLDING',
                        selected: _taxScale == 'no-tax-free-threshold',
                        onTap: () => setState(() {
                          _taxScale = 'no-tax-free-threshold';
                        }),
                      ),
                      const SizedBox(height: 14),
                      const TerminalNoticeBanner(
                        isError: false,
                        label: 'ATO',
                        message:
                            'Without a valid TFN, super and withholding may be taxed at up to 47%. Your TFN is encrypted for payroll use only.',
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

  String? _validateTfn(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return 'Required — without a TFN, super is taxed at 47%';
    }
    if (digits.length != 9) return 'TFN must be exactly 9 digits';
    if (!isValidTfn(digits)) return 'Invalid TFN (checksum failed)';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    await ref.read(onboardingViewModelProvider.notifier).updateStep(
      'taxDetails',
      {'tfn': _tfnController.text.trim(), 'taxScale': _taxScale},
    );

    if (mounted) {
      widget.onComplete();
    }
  }
}

class _TaxScaleOptionCard extends StatelessWidget {
  const _TaxScaleOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final bg = selected
        ? t.lime.withValues(alpha: t.isLight ? 0.12 : 0.14)
        : t.card;
    final borderColor = selected ? t.lime : t.line;

    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: bg,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: t.display(
                          size: 14,
                          weight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: selected ? t.lime : t.muted,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? t.lime : t.bg,
                    border: Border.all(
                      color: selected ? t.lime : t.line,
                      width: 1.5,
                    ),
                  ),
                  child: selected
                      ? Container(width: 8, height: 8, color: t.onPrimary)
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
