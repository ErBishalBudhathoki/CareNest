import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:image_picker/image_picker.dart';
import 'package:carenest/app/core/services/file_upload_service.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';

/// Organization Edit View
/// Allows users to edit organization details on the Dark Kinetic Terminal kit.
class OrganizationEditView extends StatelessWidget {
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;
  final String userEmail;

  const OrganizationEditView({
    super.key,
    this.organizationId,
    this.organizationName,
    this.organizationCode,
    required this.userEmail,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _OrganizationEditViewBody(
        organizationId: organizationId,
        organizationName: organizationName,
        organizationCode: organizationCode,
        userEmail: userEmail,
      ),
    );
  }
}

class _OrganizationEditViewBody extends ConsumerStatefulWidget {
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;
  final String userEmail;

  const _OrganizationEditViewBody({
    this.organizationId,
    this.organizationName,
    this.organizationCode,
    required this.userEmail,
  });

  @override
  ConsumerState<_OrganizationEditViewBody> createState() =>
      _OrganizationEditViewState();
}

class _OrganizationEditViewState
    extends ConsumerState<_OrganizationEditViewBody> {
  // Controllers
  final _nameController = TextEditingController();
  final _tradingNameController = TextEditingController();
  final _abnController = TextEditingController();

  // Contact
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _websiteController = TextEditingController();
  final _streetController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _postcodeController = TextEditingController();

  // Banking
  final _bankNameController = TextEditingController();
  final _accountNameController = TextEditingController();
  final _bsbController = TextEditingController();
  final _accountNumberController = TextEditingController();

  // NDIS
  final _registrationNumberController = TextEditingController();
  final _expiryDateController = TextEditingController();
  final _evidenceNoteController = TextEditingController();

  // Explicit registration state; 'applying' keeps unregistered pricing
  // rules in force until the status flips to 'registered'.
  String _ndisStatus = 'registered';
  bool _loading = false;
  Map<String, dynamic>? _organization;
  late final ApiMethod _api;
  late final FileUploadService _fileUploadService;

  File? _logoFile;
  String? _logoUrl;

  @override
  void initState() {
    super.initState();
    _api = ref.read(app_providers.apiMethodProvider);
    _fileUploadService = FileUploadService(api: _api);
    _nameController.text = widget.organizationName ?? '';
    if ((widget.organizationId ?? '').isNotEmpty) {
      _loadOrganization();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _tradingNameController.dispose();
    _abnController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postcodeController.dispose();
    _bankNameController.dispose();
    _accountNameController.dispose();
    _bsbController.dispose();
    _accountNumberController.dispose();
    _registrationNumberController.dispose();
    _expiryDateController.dispose();
    _evidenceNoteController.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final ImagePicker picker = ImagePicker();
    try {
      final XFile? image = await picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _logoFile = File(image.path);
        });
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.errorPickingImage(e.toString()),
            ),
            backgroundColor: TerminalTheme.errorFor(context),
          ),
        );
      }
    }
  }

  Future<void> _selectDate(
    BuildContext context,
    TextEditingController controller,
  ) async {
    final DateTime? picked = await showBauhausDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        controller.text = picked.toIso8601String().split('T')[0];
      });
    }
  }

  Future<void> _loadOrganization() async {
    if (widget.organizationId == null) return;
    setState(() => _loading = true);
    try {
      final resp = await _api.getOrganizationDetails(widget.organizationId!);
      final org =
          (resp['organization'] ?? resp['data']) as Map<String, dynamic>?;
      if (org != null) {
        _organization = org;
        _logoUrl = (org['logoUrl'] ?? org['logo'] ?? '').toString();
        if (_logoUrl == 'null') _logoUrl = null;
        if (_logoUrl?.isEmpty == true) _logoUrl = null;

        _nameController.text = (org['name'] ?? org['organizationName'] ?? '')
            .toString();
        _abnController.text = (org['abn'] ?? '').toString();

        final addr = org['address'] as Map<String, dynamic>? ?? {};
        _streetController.text = (addr['street'] ?? '').toString();
        _cityController.text = (addr['city'] ?? '').toString();
        _stateController.text = (addr['state'] ?? '').toString();
        _postcodeController.text = (addr['postcode'] ?? '').toString();

        final contact = org['contactDetails'] as Map<String, dynamic>? ?? {};
        _phoneController.text = (contact['phone'] ?? '').toString();
        _emailController.text = (contact['email'] ?? '').toString();
        _websiteController.text = (contact['website'] ?? '').toString();

        final bank = org['bankDetails'] as Map<String, dynamic>? ?? {};
        _bankNameController.text = (bank['bankName'] ?? '').toString();
        _accountNameController.text = (bank['accountName'] ?? '').toString();
        _bsbController.text = _formatBsb((bank['bsb'] ?? '').toString());
        _accountNumberController.text = _formatAccountNumber(
          (bank['accountNumber'] ?? '').toString(),
        );

        final ndis = org['ndisRegistration'] as Map<String, dynamic>? ?? {};
        _ndisStatus =
            (ndis['status'] as String?) ??
            ((ndis['isRegistered'] ?? false) == true
                ? 'registered'
                : 'unregistered');
        _evidenceNoteController.text = (ndis['evidenceNote'] ?? '').toString();
        _registrationNumberController.text = (ndis['registrationNumber'] ?? '')
            .toString()
            .replaceAll(RegExp(r'\D'), '');
        _expiryDateController.text =
            (ndis['expiryDate'] ?? ndis['renewalDate'] ?? '').toString().split(
              'T',
            )[0];

        _tradingNameController.text = (org['tradingName'] ?? org['name'] ?? '')
            .toString();
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, dynamic> _buildUpdatePayload() {
    final normalizedWebsite = _normalizeWebsiteForSave(_websiteController.text);
    final normalizedNdisRegistrationNumber = _registrationNumberController.text
        .replaceAll(RegExp(r'\D'), '');
    return {
      'name': _nameController.text.trim(),
      'tradingName': _tradingNameController.text.trim(),
      'abn': _abnController.text.trim(),
      'address': {
        'street': _streetController.text.trim(),
        'city': _cityController.text.trim(),
        'state': _stateController.text.trim(),
        'postcode': _postcodeController.text.trim(),
        'country': 'Australia',
      },
      'contactDetails': {
        'phone': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
        'website': normalizedWebsite,
      },
      'bankDetails': {
        'bankName': _bankNameController.text.trim(),
        'accountName': _accountNameController.text.trim(),
        'bsb': _bsbController.text.trim(),
        'accountNumber': _accountNumberController.text.trim(),
      },
      'ndisRegistration': {
        'isRegistered': _ndisStatus == 'registered',
        'status': _ndisStatus,
        'evidenceNote': _evidenceNoteController.text.trim(),
        'registrationNumber': _ndisStatus == 'registered'
            ? normalizedNdisRegistrationNumber
            : '',
        'renewalDate': _expiryDateController.text.trim(),
        'expiryDate': _expiryDateController.text.trim(),
      },
    };
  }

  Map<String, dynamic> _toStringDynamicMap(dynamic value) {
    if (value is Map<String, dynamic>) return Map<String, dynamic>.from(value);
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return <String, dynamic>{};
  }

  Map<String, dynamic> _mergeOrganizationData(
    Map<String, dynamic>? base,
    Map<String, dynamic> updates,
  ) {
    final merged = Map<String, dynamic>.from(base ?? const <String, dynamic>{});
    updates.forEach((key, value) {
      if (value is Map) {
        final existing = _toStringDynamicMap(merged[key]);
        merged[key] = {...existing, ..._toStringDynamicMap(value)};
      } else {
        merged[key] = value;
      }
    });
    return merged;
  }

  String _normalizeWebsiteForSave(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+\-.]*://').hasMatch(trimmed);
    return hasScheme ? trimmed : 'https://$trimmed';
  }

  String _formatBsb(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 3) return digits;
    final first = digits.substring(0, 3);
    final second = digits.substring(3, digits.length.clamp(3, 6));
    return '$first-$second';
  }

  String _formatAccountNumber(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 4) return digits;
    final first = digits.substring(0, 4);
    final second = digits.substring(4, digits.length.clamp(4, 8));
    return '$first $second';
  }

  bool _isValidBsb(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length == 6;
  }

  bool _isValidAccountNumber(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length == 8;
  }

  bool _isValidNdisRegistrationNumber(String value) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length == 8;
  }

  String? _validateAbnValue(String value) {
    final abn = value.trim();
    if (abn.isEmpty) {
      return AppLocalizations.of(context)!.abnInvalid;
    }
    if (abn.length != 11) {
      return 'ABN must be exactly 11 digits';
    }
    if (!RegExp(r'^\d{11}$').hasMatch(abn)) {
      return 'ABN must contain only numbers';
    }
    return null;
  }

  Future<void> _saveOrganization() async {
    if ((widget.organizationId ?? '').isEmpty) return;
    FocusScope.of(context).unfocus();

    final normalizedWebsite = _normalizeWebsiteForSave(_websiteController.text);
    if (normalizedWebsite != _websiteController.text.trim()) {
      _websiteController.text = normalizedWebsite;
    }

    final abnError = _validateAbnValue(_abnController.text);
    if (abnError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(abnError),
          backgroundColor: TerminalTheme.warningFor(context),
        ),
      );
      return;
    }

    if (!_isValidBsb(_bsbController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.bsbMustBeSixDigits),
          backgroundColor: TerminalTheme.warningFor(context),
        ),
      );
      return;
    }

    if (!_isValidAccountNumber(_accountNumberController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Account number must be exactly 8 digits (format: XXXX XXXX).',
          ),
          backgroundColor: TerminalTheme.warningFor(context),
        ),
      );
      return;
    }

    if (_ndisStatus == 'registered' &&
        !_isValidNdisRegistrationNumber(_registrationNumberController.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'NDIS registration number must be exactly 8 digits (numbers only).',
          ),
          backgroundColor: TerminalTheme.warningFor(context),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      String? uploadedLogoUrl = _logoUrl;

      if (_logoFile != null) {
        try {
          uploadedLogoUrl = await _fileUploadService.uploadLogoFile(_logoFile!);
        } catch (e) {
          debugPrint('Failed to upload logo: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(
                    context,
                  )!.errorUploadingLogo(e.toString()),
                ),
                backgroundColor: TerminalTheme.errorFor(context),
              ),
            );
          }
          setState(() => _loading = false);
          return;
        }
      }

      final updates = _buildUpdatePayload();
      if (uploadedLogoUrl != null) {
        updates['logoUrl'] = uploadedLogoUrl;
      }

      final resp = await _api.updateOrganizationDetails(
        widget.organizationId!,
        updates,
      );
      debugPrint('updateOrganizationDetails response: $resp');
      final ok = resp['success'] == true || resp['statusCode'] == 200;
      if (ok) {
        final updatedOrganization = _mergeOrganizationData(
          _organization,
          updates,
        );
        _organization = updatedOrganization;
        if (mounted) {
          Navigator.pop(context, {
            'updated': true,
            'organization': updatedOrganization,
          });
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                resp['message'] ??
                    AppLocalizations.of(context)!.failedToUpdateOrganization,
              ),
              backgroundColor: TerminalTheme.errorFor(context),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error saving organization: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(
                context,
              )!.errorSavingOrganization(e.toString()),
            ),
            backgroundColor: TerminalTheme.errorFor(context),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.editDetailsTitle,
        centerTitle: false,
        onBack: () => Navigator.pop(context),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'NDIS // ORG',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.onPrimary,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: BauhausLoadingState())
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
                child: Column(
                  children: [
                    _buildEditHeader(context),
                    const SizedBox(height: 16),
                    _buildSectionCard(
                      context,
                      title: '01 // ${l10n.generalInformation}',
                      icon: Icons.folder_outlined,
                      accentColor: t.lime,
                      badge: _buildSectionBadge('REQ'),
                      children: [
                        BauhausTextField(
                          label: l10n.organizationNameHint.toUpperCase(),
                          controller: _nameController,
                          hintText: l10n.organizationNameHint,
                        ),
                        const SizedBox(height: 14),
                        BauhausTextField(
                          label: l10n.tradingNameLabel.toUpperCase(),
                          controller: _tradingNameController,
                          hintText: l10n.enterTradingName,
                        ),
                        const SizedBox(height: 14),
                        BauhausTextField(
                          label: l10n.taxIdAbn.toUpperCase(),
                          controller: _abnController,
                          hintText: l10n.enterAbn,
                          onChanged: (_) => setState(() {}),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(11),
                          ],
                          suffixIcon: Padding(
                            padding: const EdgeInsets.all(8),
                            child: _buildAbnBadge(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildSectionCard(
                      context,
                      title: '02 // ${l10n.contactDetails}',
                      icon: Icons.contact_mail_outlined,
                      accentColor: t.cobalt,
                      badge: _buildSectionBadge('HQ'),
                      children: [
                        BauhausTextField(
                          label: l10n.emailAddressLabel.toUpperCase(),
                          controller: _emailController,
                          hintText: l10n.emailHint,
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: const Icon(
                            Icons.email_outlined,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 14),
                        BauhausTextField(
                          label: l10n.phoneNumber.toUpperCase(),
                          controller: _phoneController,
                          hintText: l10n.phoneNumber,
                          keyboardType: TextInputType.phone,
                          prefixIcon: const Icon(
                            Icons.phone_outlined,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 14),
                        BauhausTextField(
                          label: l10n.websiteLabel.toUpperCase(),
                          controller: _websiteController,
                          hintText: 'example.com',
                          keyboardType: TextInputType.url,
                          prefixIcon: const Icon(
                            Icons.public_outlined,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 14),
                        BauhausTextField(
                          label: l10n.addressLine1.toUpperCase(),
                          controller: _streetController,
                          hintText: l10n.enterStreetAddress,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: BauhausTextField(
                                label: l10n.city.toUpperCase(),
                                controller: _cityController,
                                hintText: l10n.city,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: BauhausTextField(
                                label: l10n.postcodeLabel.toUpperCase(),
                                controller: _postcodeController,
                                hintText: l10n.enterPostcode,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        BauhausTextField(
                          label: l10n.stateRegion.toUpperCase(),
                          controller: _stateController,
                          hintText: l10n.state,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildSectionCard(
                      context,
                      title: '03 // ${l10n.banking}',
                      icon: Icons.account_balance_outlined,
                      accentColor: t.orange,
                      badge: _buildSectionBadge('PAY'),
                      children: [
                        BauhausTextField(
                          label: l10n.bankNameLabel.toUpperCase(),
                          controller: _bankNameController,
                          hintText: l10n.enterBankName,
                        ),
                        const SizedBox(height: 14),
                        BauhausTextField(
                          label: 'ACCOUNT NAME',
                          controller: _accountNameController,
                          hintText: 'Enter account name',
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: BauhausTextField(
                                label: l10n.bsbLabel.toUpperCase(),
                                controller: _bsbController,
                                hintText: l10n.enterBsb,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: false,
                                      signed: false,
                                    ),
                                inputFormatters: [_BsbInputFormatter()],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: BauhausTextField(
                                label: l10n.accountNoLabel.toUpperCase(),
                                controller: _accountNumberController,
                                hintText: l10n.enterAccountNumber,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: false,
                                      signed: false,
                                    ),
                                inputFormatters: [
                                  _AccountNumberInputFormatter(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TerminalNoticeBanner(
                          message: l10n.bankingWarning,
                          isError: false,
                          label: 'WARN',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildSectionCard(
                      context,
                      title: '04 // ${l10n.ndisRegistration}',
                      icon: Icons.medical_services_outlined,
                      accentColor: t.lime,
                      badge: TerminalStatusChip(
                        label: _ndisStatus,
                        color: _ndisStatus == 'registered'
                            ? t.lime
                            : (_ndisStatus == 'applying' ? t.orange : t.muted),
                        fontSize: 9,
                      ),
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: t.panel,
                            border: Border.all(color: t.line, width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.registeredProvider.toUpperCase(),
                                style: t.mono(
                                  size: 10,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.isNdisRegistered,
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w500,
                                  color: t.muted,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'REGISTRATION STATUS',
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final entry in const [
                              ('registered', 'Registered'),
                              ('applying', 'Applying'),
                              ('unregistered', 'Unregistered'),
                            ])
                              BauhausChip(
                                label: entry.$2,
                                isSelected: _ndisStatus == entry.$1,
                                onTap: () =>
                                    setState(() => _ndisStatus = entry.$1),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        BauhausTextField(
                          label: 'EVIDENCE NOTE',
                          controller: _evidenceNoteController,
                          hintText:
                              'Why this status was set (e.g. NDIA letter received, application lodged)',
                          maxLines: 3,
                        ),
                        if (_ndisStatus == 'registered') ...[
                          const SizedBox(height: 14),
                          BauhausTextField(
                            label: l10n.registrationNumberLabel.toUpperCase(),
                            controller: _registrationNumberController,
                            hintText: l10n.registrationNumberEnter,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: false,
                              signed: false,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(8),
                            ],
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            onTap: () =>
                                _selectDate(context, _expiryDateController),
                            child: IgnorePointer(
                              child: BauhausTextField(
                                label: l10n.expiryDateLabel.toUpperCase(),
                                controller: _expiryDateController,
                                hintText: l10n.expiryDateHint,
                                suffixIcon: Icon(
                                  Icons.calendar_today,
                                  color: t.muted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: Row(
          children: [
            Expanded(
              child: TerminalActionButton(
                label: l10n.cancelButton,
                outlined: true,
                borderColor: t.line,
                foreground: t.text,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: TerminalActionButton(
                label: l10n.saveChanges,
                isLoading: _loading,
                background: t.lime,
                onPressed: _loading ? null : _saveOrganization,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditHeader(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final organizationName =
        (_organization?['name'] ?? widget.organizationName ?? l10n.organization)
            .toString();
    final organizationCode =
        (_organization?['code'] ?? widget.organizationCode ?? '...').toString();
    final id = (_organization?['id'] ?? '').toString();
    final shortId = id.isEmpty
        ? '------'
        : id.substring(0, id.length >= 6 ? 6 : id.length).toUpperCase();

    return TerminalPanel(
      borderColor: t.line,
      borderWidth: 1.5,
      stripeColor: t.lime,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    GestureDetector(
                      onTap: _pickLogo,
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: t.panel,
                          border: Border.all(color: t.lime, width: 2),
                          image: _logoFile != null
                              ? DecorationImage(
                                  image: FileImage(_logoFile!),
                                  fit: BoxFit.cover,
                                )
                              : (_logoUrl != null
                                    ? DecorationImage(
                                        image: NetworkImage(_logoUrl!),
                                        fit: BoxFit.cover,
                                      )
                                    : null),
                        ),
                        child: (_logoFile == null && _logoUrl == null)
                            ? Icon(
                                Icons.business_rounded,
                                size: 34,
                                color: t.lime,
                              )
                            : null,
                      ),
                    ),
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: t.lime,
                        border: Border.all(color: t.line, width: 1.5),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.camera_alt_outlined,
                        size: 13,
                        color: terminalInkOn(t.lime),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        organizationName.toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 17,
                          weight: FontWeight.w800,
                          color: t.text,
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.tapToChangeLogo,
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TerminalStatusChip(
                        label: 'ID: $shortId',
                        color: t.cobalt,
                        fontSize: 9.5,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: t.panel,
              border: Border(top: BorderSide(color: t.line, width: 1.5)),
            ),
            child: Row(
              children: [
                Icon(Icons.qr_code_2_outlined, color: t.lime, size: 18),
                const SizedBox(width: 8),
                Text(
                  '${l10n.organizationCode.toUpperCase()}: ',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
                Expanded(
                  child: Text(
                    organizationCode,
                    style: t.mono(
                      size: 13,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionBadge(String label) {
    final t = TerminalTheme.forContext(context);
    return TerminalStatusChip(
      label: label,
      color: t.muted,
      fontSize: 9,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
    required Color accentColor,
    Widget? badge,
  }) {
    final t = TerminalTheme.forContext(context);
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 3, width: double.infinity, color: accentColor),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(
                          alpha: t.isLight ? 0.12 : 0.14,
                        ),
                        border: Border.all(color: accentColor, width: 1),
                      ),
                      child: Icon(icon, color: accentColor, size: 17),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 13.5,
                          weight: FontWeight.w800,
                          color: t.text,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                    if (badge != null) ...[const SizedBox(width: 8), badge],
                  ],
                ),
                const SizedBox(height: 14),
                ...children,
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool get _isAbnLikelyValid {
    final digitsOnly = _abnController.text.replaceAll(RegExp(r'\D'), '');
    return digitsOnly.length == 11;
  }

  Widget _buildAbnBadge() {
    final t = TerminalTheme.forContext(context);
    final isValid = _isAbnLikelyValid;
    final accent = isValid ? t.lime : t.orange;
    return TerminalStatusChip(
      label: isValid ? AppLocalizations.of(context)!.validBadge : 'CHECK',
      color: accent,
      fontSize: 9,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    );
  }
}

class _BsbInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limitedDigits = digits.length > 6 ? digits.substring(0, 6) : digits;

    final buffer = StringBuffer();
    for (var i = 0; i < limitedDigits.length; i++) {
      if (i == 3) buffer.write('-');
      buffer.write(limitedDigits[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _AccountNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limitedDigits = digits.length > 8 ? digits.substring(0, 8) : digits;

    final buffer = StringBuffer();
    for (var i = 0; i < limitedDigits.length; i++) {
      if (i == 4) buffer.write(' ');
      buffer.write(limitedDigits[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
