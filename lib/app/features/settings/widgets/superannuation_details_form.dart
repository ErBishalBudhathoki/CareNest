import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carenest/app/features/onboarding/utils/australian_validators.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

enum _FundType { apra, smsf }

/// Shared superannuation details editor (APRA fund / SMSF).
///
/// Used by the employee's own Superannuation screen and by the admin's
/// employee superannuation editor. [initialData] is the onboarding
/// `steps.superannuation` map; [onSave] receives the payload with the same
/// keys the onboarding step uses (without `currentStep`).
class SuperannuationDetailsForm extends StatefulWidget {
  final Map<String, dynamic> initialData;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> data) onSave;
  final String saveLabel;
  final VoidCallback? onSaved;

  const SuperannuationDetailsForm({
    super.key,
    required this.initialData,
    required this.onSave,
    this.saveLabel = 'SAVE SUPERANNUATION DETAILS',
    this.onSaved,
  });

  @override
  State<SuperannuationDetailsForm> createState() =>
      _SuperannuationDetailsFormState();
}

class _SuperannuationDetailsFormState extends State<SuperannuationDetailsForm> {
  final _formKey = GlobalKey<FormState>();
  final _fundNameCtrl = TextEditingController();
  final _fundAbnCtrl = TextEditingController();
  final _usiCtrl = TextEditingController();
  final _memberNumberCtrl = TextEditingController();
  final _employeeNameCtrl = TextEditingController();
  final _smsfEsaCtrl = TextEditingController();
  final _smsfBsbCtrl = TextEditingController();
  final _smsfAccountCtrl = TextEditingController();

  _FundType _fundType = _FundType.apra;
  bool _saving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _applyInitialData(widget.initialData);
  }

  @override
  void didUpdateWidget(covariant SuperannuationDetailsForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.initialData, widget.initialData)) {
      _applyInitialData(widget.initialData);
    }
  }

  void _applyInitialData(Map<String, dynamic> data) {
    final superStep = data;
    _fundType = superStep['fundType']?.toString().toLowerCase() == 'smsf'
        ? _FundType.smsf
        : _FundType.apra;
    _fundNameCtrl.text = (superStep['fundName'] ?? '').toString();
    _fundAbnCtrl.text = (superStep['fundAbn'] ?? '').toString();
    _usiCtrl.text = (superStep['usi'] ?? '').toString();
    _memberNumberCtrl.text = (superStep['memberNumber'] ?? '').toString();
    _employeeNameCtrl.text = (superStep['employeeName'] ?? '').toString();
    _smsfEsaCtrl.text = (superStep['smsfEsa'] ?? '').toString();
    _smsfBsbCtrl.text = (superStep['smsfBsb'] ?? '').toString();
    _smsfAccountCtrl.text = (superStep['smsfAccountNumber'] ?? '').toString();
  }

  @override
  void dispose() {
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
    if (s.length < 5 || s.length > 20) return 'Must be 5 to 20 characters';
    return null;
  }

  String? _validateEsa(String? v) {
    final clean = stripNonAlphaNumeric(v ?? '');
    if (clean.isEmpty) return 'Required';
    if (clean.length > 16) return 'ESA must be 16 characters or fewer';
    if ((v ?? '').contains(' ')) return 'ESA must not contain spaces';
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
    if (digits.length > 9) return 'Account number must be 9 digits or fewer';
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    final isApra = _fundType == _FundType.apra;
    final data = <String, dynamic>{
      'fundType': isApra ? 'apra' : 'smsf',
      'fundName': _fundNameCtrl.text.trim(),
      'fundAbn': _fundAbnCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
      'skipped': false,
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

    Map<String, dynamic> response;
    try {
      response = await widget.onSave(data);
    } catch (e) {
      response = {'success': false, 'message': e.toString()};
    }
    if (!mounted) return;
    final ok = response['success'] == true;
    setState(() {
      _saving = false;
      _saveError = ok
          ? null
          : response['message']?.toString() ??
                'Could not save superannuation details';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Superannuation details updated'
              : (_saveError ?? 'Could not save superannuation details'),
        ),
        backgroundColor: ok
            ? TerminalTheme.successFor(context)
            : TerminalTheme.errorFor(context),
      ),
    );
    if (ok) widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FUND TYPE',
            style: TerminalTheme.display(
              size: 11,
              weight: FontWeight.w800,
              letterSpacing: 0.6,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Row(
            children: [
              Expanded(
                child: _fundTypeChip(
                  'APRA Fund',
                  _FundType.apra,
                  Icons.account_balance_rounded,
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Expanded(
                child: _fundTypeChip(
                  'SMSF',
                  _FundType.smsf,
                  Icons.savings_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space4),
          ...(_fundType == _FundType.apra ? _apraFields() : _smsfFields()),
          if (_saveError != null) ...[
            const SizedBox(height: BauhausDesign.space4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(BauhausDesign.space3),
              decoration: BoxDecoration(
                color: TerminalTheme.errorFor(context).withValues(alpha: 0.1),
                border: Border.all(
                  color: TerminalTheme.errorFor(context),
                  width: 1.5,
                ),
              ),
              child: Text(
                _saveError!,
                style: TerminalTheme.display(
                  size: 11,
                  weight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
          const SizedBox(height: BauhausDesign.space5),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: TerminalTheme.infoFor(context),
                foregroundColor: BauhausDesign.readableOnColor(
                  TerminalTheme.infoFor(context),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                  side: BorderSide(color: colorScheme.outline, width: 2),
                ),
                elevation: 0,
              ),
              onPressed: _saving ? null : _save,
              child: _saving
                  ? CircularProgressIndicator(
                      color: BauhausDesign.readableOnColor(
                        TerminalTheme.infoFor(context),
                      ),
                    )
                  : Text(
                      widget.saveLabel,
                      style: TerminalTheme.display(
                        size: 16,
                        weight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fundTypeChip(String label, _FundType type, IconData icon) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _fundType == type;
    final foreground = selected
        ? BauhausDesign.readableOnColor(TerminalTheme.primaryFor(context))
        : colorScheme.onSurface;
    return Material(
      color: selected ? TerminalTheme.primaryFor(context) : colorScheme.surface,
      child: InkWell(
        onTap: _saving ? null : () => setState(() => _fundType = type),
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            border: Border.all(color: colorScheme.outline, width: 2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: 8),
              Text(
                label,
                style: TerminalTheme.display(
                  size: 12,
                  weight: FontWeight.w800,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _apraFields() => [
    BauhausTextField(
      key: const Key('super-fund-name'),
      controller: _fundNameCtrl,
      label: 'Fund Name *',
      hintText: 'Any super fund name',
      validator: _required,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-fund-abn'),
      controller: _fundAbnCtrl,
      label: 'Fund ABN *',
      hintText: '12 345 678 901',
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(11),
      ],
      validator: _validateAbn,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-usi'),
      controller: _usiCtrl,
      label: 'USI *',
      hintText: 'Usually ABN + 3 digits',
      validator: _validateUsi,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-member-number'),
      controller: _memberNumberCtrl,
      label: 'Member / Account Number *',
      hintText: 'Your fund member number',
      validator: _validateMemberNumber,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-employee-name'),
      controller: _employeeNameCtrl,
      label: 'Full Name (as on fund record) *',
      hintText: 'Must match your fund record',
      validator: _required,
    ),
  ];

  List<Widget> _smsfFields() => [
    BauhausTextField(
      key: const Key('super-fund-name'),
      controller: _fundNameCtrl,
      label: 'SMSF Name *',
      hintText: 'e.g. Smith Family Super Fund',
      validator: _required,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-fund-abn'),
      controller: _fundAbnCtrl,
      label: 'SMSF ABN *',
      hintText: '12 345 678 901',
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(11),
      ],
      validator: _validateAbn,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-smsf-esa'),
      controller: _smsfEsaCtrl,
      label: 'ESA (Electronic Service Address) *',
      hintText: 'Alphanumeric, no spaces',
      validator: _validateEsa,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-smsf-bsb'),
      controller: _smsfBsbCtrl,
      label: 'BSB *',
      hintText: 'XXX-XXX',
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      validator: _validateBsb,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-smsf-account'),
      controller: _smsfAccountCtrl,
      label: 'Account Number *',
      hintText: 'Up to 9 digits',
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(9),
      ],
      validator: _validateSmsfAccount,
    ),
  ];
}
