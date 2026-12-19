import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/onboarding/utils/australian_validators.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';

enum _FundType { apra, smsf }

/// Employee-facing view/update of superannuation details after onboarding.
///
/// The details come from the employee's onboarding record (captured at the
/// Superannuation step) and are what payslips print under Superannuation
/// guarantee. Saving updates the same onboarding record.
class SuperannuationSettingsView extends ConsumerStatefulWidget {
  const SuperannuationSettingsView({super.key});

  @override
  ConsumerState<SuperannuationSettingsView> createState() =>
      _SuperannuationSettingsViewState();
}

class _SuperannuationSettingsViewState
    extends ConsumerState<SuperannuationSettingsView> {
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
  bool _loading = true;
  bool _saving = false;
  String? _loadError;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _load();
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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    final api = ref.read(app_providers.apiMethodProvider);
    final response = await api.getSuperannuationDetails();
    if (!mounted) return;
    if (response['success'] != true) {
      setState(() {
        _loading = false;
        _loadError =
            response['message']?.toString() ?? 'Could not load super details';
      });
      return;
    }
    final data = (response['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final steps = (data['steps'] as Map?)?.cast<String, dynamic>() ?? const {};
    final superStep =
        (steps['superannuation'] as Map?)?.cast<String, dynamic>() ?? const {};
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
    setState(() => _loading = false);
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
    final api = ref.read(app_providers.apiMethodProvider);
    final response = await api.updateSuperannuationDetails(data);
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
        backgroundColor: ok ? BauhausDesign.success : BauhausDesign.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'SUPERANNUATION',
          style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        centerTitle: true,
        backgroundColor: BauhausDesign.primary,
        foregroundColor: colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: colorScheme.onSurface, width: 2)),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(BauhausDesign.space6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _loadError!,
                      textAlign: TextAlign.center,
                      style: BauhausDesign.getTextTheme(context).bodyMedium,
                    ),
                    const SizedBox(height: BauhausDesign.space4),
                    BauhausActionButton(
                      text: 'RETRY',
                      icon: Icons.refresh_rounded,
                      onPressed: _load,
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(BauhausDesign.space5),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Superannuation details',
                      style: BauhausDesign.getTextTheme(context).headlineMedium,
                    ),
                    const SizedBox(height: BauhausDesign.space2),
                    Text(
                      'These details appear on your payslips under Superannuation guarantee. '
                      'Update them whenever you change funds.',
                      style: BauhausDesign.getTextTheme(context).bodyMedium,
                    ),
                    const SizedBox(height: BauhausDesign.space4),
                    Text(
                      'FUND TYPE',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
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
                    ...(_fundType == _FundType.apra
                        ? _apraFields()
                        : _smsfFields()),
                    if (_saveError != null) ...[
                      const SizedBox(height: BauhausDesign.space4),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(BauhausDesign.space3),
                        decoration: BoxDecoration(
                          color: BauhausDesign.error.withValues(alpha: 0.1),
                          border: Border.all(
                            color: BauhausDesign.error,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          _saveError!,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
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
                          backgroundColor: BauhausDesign.info,
                          foregroundColor: BauhausDesign.readableOnColor(
                            BauhausDesign.info,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              BauhausDesign.radiusSm,
                            ),
                            side: BorderSide(
                              color: colorScheme.outline,
                              width: 2,
                            ),
                          ),
                          elevation: 0,
                        ),
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? CircularProgressIndicator(
                                color: BauhausDesign.readableOnColor(
                                  BauhausDesign.info,
                                ),
                              )
                            : Text(
                                'SAVE SUPERANNUATION DETAILS',
                                style: GoogleFonts.oswald(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: BauhausDesign.space6),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _fundTypeChip(String label, _FundType type, IconData icon) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _fundType == type;
    final foreground = selected
        ? BauhausDesign.readableOnColor(BauhausDesign.primary)
        : colorScheme.onSurface;
    return Material(
      color: selected ? BauhausDesign.primary : colorScheme.surface,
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
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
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
      label: 'Fund Name',
      hintText: 'e.g. AustralianSuper',
      validator: _required,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-fund-abn'),
      controller: _fundAbnCtrl,
      label: 'Fund ABN',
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
      label: 'USI',
      hintText: 'Usually ABN + 3 digits',
      validator: _validateUsi,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-member-number'),
      controller: _memberNumberCtrl,
      label: 'Member / Account Number',
      hintText: 'Your fund member number',
      validator: _validateMemberNumber,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-employee-name'),
      controller: _employeeNameCtrl,
      label: 'Full Name (as on fund record)',
      hintText: 'Must match your fund record',
      validator: _required,
    ),
  ];

  List<Widget> _smsfFields() => [
    BauhausTextField(
      key: const Key('super-fund-name'),
      controller: _fundNameCtrl,
      label: 'SMSF Name',
      hintText: 'e.g. Smith Family Super Fund',
      validator: _required,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-fund-abn'),
      controller: _fundAbnCtrl,
      label: 'SMSF ABN',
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
      label: 'ESA (Electronic Service Address)',
      hintText: 'Alphanumeric, no spaces',
      validator: _validateEsa,
    ),
    const SizedBox(height: 16),
    BauhausTextField(
      key: const Key('super-smsf-bsb'),
      controller: _smsfBsbCtrl,
      label: 'BSB',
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
      label: 'Account Number',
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
