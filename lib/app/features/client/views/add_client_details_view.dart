import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/business_name_dropdown_widget.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AddClientDetails extends ConsumerStatefulWidget {
  const AddClientDetails({super.key});

  @override
  ConsumerState<AddClientDetails> createState() => _AddClientDetailsState();
}

class _AddClientDetailsState extends ConsumerState<AddClientDetails> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>(
    debugLabel: 'add_client_details_scaffold_key',
  );
  final _formKey = GlobalKey<FormState>(
    debugLabel: 'add_client_details_form_key',
  );

  final _clientFirstNameController = TextEditingController();
  final _clientLastNameController = TextEditingController();
  final _clientEmailController = TextEditingController();
  final _clientPhoneController = TextEditingController();
  final _clientAddressController = TextEditingController();
  final _clientCityController = TextEditingController();
  final _clientStateController = TextEditingController();
  final _clientZipController = TextEditingController();
  final _clientBusinessNameController = TextEditingController();
  final _ndisNumberController = TextEditingController();
  String _fundingType = 'plan_managed';
  bool _isSubmitting = false;

  static const _fundingTypes = <String, String>{
    'ndia_managed': 'NDIA Managed',
    'plan_managed': 'Plan Managed',
    'self_managed': 'Self Managed',
    'combination': 'Combination',
  };

  bool _isCompactLayout(BuildContext context) {
    return MediaQuery.of(context).size.width < 390;
  }

  @override
  void dispose() {
    _clientFirstNameController.dispose();
    _clientLastNameController.dispose();
    _clientEmailController.dispose();
    _clientPhoneController.dispose();
    _clientAddressController.dispose();
    _clientCityController.dispose();
    _clientStateController.dispose();
    _clientZipController.dispose();
    _clientBusinessNameController.dispose();
    _ndisNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final isCompact = _isCompactLayout(context);
    final hPad = isCompact ? BauhausDesign.space3 : BauhausDesign.space4;
    final gap = isCompact ? BauhausDesign.space3 : BauhausDesign.space4;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.addClient,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: t.bg,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Text(
                  'NDIS // NEW',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              hPad,
              hPad,
              hPad,
              BauhausDesign.space6,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildPersonalInfoSection(context, l10n, isCompact: isCompact),
                SizedBox(height: gap),
                _buildNdisSection(context, isCompact: isCompact),
                SizedBox(height: gap),
                _buildContactAndAddressSection(
                  context,
                  l10n,
                  isCompact: isCompact,
                ),
                SizedBox(height: gap),
                _buildBusinessInfoSection(context, l10n, isCompact: isCompact),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: _buildActionButtons(context, l10n, isCompact: isCompact),
      ),
    );
  }

  Widget _buildTerminalSection(
    BuildContext context, {
    required String index,
    required String title,
    required String tag,
    required List<Widget> children,
    bool accentHeader = false,
  }) {
    final t = TerminalTheme.forContext(context);
    final headerBg = accentHeader ? t.primaryContainer : t.panel;
    final headerFg = accentHeader ? t.onPrimaryContainer : t.text;
    final tagFg = accentHeader ? t.onPrimaryContainer : t.muted;

    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: headerBg,
              border: Border(bottom: BorderSide(color: t.line, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '$index // ${title.toUpperCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: headerFg,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  tag.toUpperCase(),
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: tagFg,
                    letterSpacing: 0.9,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoSection(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isCompact,
  }) {
    final t = TerminalTheme.forContext(context);

    return _buildTerminalSection(
      context,
      index: '01',
      title: l10n.personalInfoSection,
      tag: 'REQ',
      accentHeader: true,
      children: [
        Text(
          l10n.addClientDesc,
          style: t.mono(
            size: 10.5,
            weight: FontWeight.w500,
            color: t.muted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        if (isCompact) ...[
          BauhausTextField(
            label: l10n.firstNameHint.toUpperCase(),
            hintText: l10n.firstNameHint,
            controller: _clientFirstNameController,
            prefixIcon: const Icon(Icons.person_outline, size: 18),
            validator: (value) {
              if ((value ?? '').trim().isEmpty) return l10n.firstNameRequired;
              return null;
            },
          ),
          const SizedBox(height: 12),
          BauhausTextField(
            label: l10n.lastNameHint.toUpperCase(),
            hintText: l10n.lastNameHint,
            controller: _clientLastNameController,
            prefixIcon: const Icon(Icons.badge_outlined, size: 18),
            validator: (value) {
              if ((value ?? '').trim().isEmpty) return l10n.lastNameRequired;
              return null;
            },
          ),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: BauhausTextField(
                  label: l10n.firstNameHint.toUpperCase(),
                  hintText: l10n.firstNameHint,
                  controller: _clientFirstNameController,
                  prefixIcon: const Icon(Icons.person_outline, size: 18),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return l10n.firstNameRequired;
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: BauhausTextField(
                  label: l10n.lastNameHint.toUpperCase(),
                  hintText: l10n.lastNameHint,
                  controller: _clientLastNameController,
                  prefixIcon: const Icon(Icons.badge_outlined, size: 18),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return l10n.lastNameRequired;
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildNdisSection(BuildContext context, {required bool isCompact}) {
    final t = TerminalTheme.forContext(context);

    return _buildTerminalSection(
      context,
      index: '02',
      title: 'NDIS Number & Funding',
      tag: 'NDIS',
      children: [
        BauhausTextField(
          label: 'NDIS PARTICIPANT NUMBER',
          hintText: '430 891 204',
          keyboardType: TextInputType.number,
          controller: _ndisNumberController,
          prefixIcon: Icon(
            Icons.verified_user_outlined,
            size: 18,
            color: t.lime,
          ),
        ),
        const SizedBox(height: 12),
        BauhausDropdownField<String>(
          label: 'FUNDING TYPE',
          initialValue: _fundingType,
          items: _fundingTypes.entries
              .map(
                (entry) => DropdownMenuItem<String>(
                  value: entry.key,
                  child: Text(
                    entry.value,
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (value) =>
              setState(() => _fundingType = value ?? 'plan_managed'),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: t.card,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Row(
            children: [
              Container(width: 6, height: 6, color: t.cobalt),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Configure plan start/end dates and category budgets from the Clients list after registration.',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContactAndAddressSection(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isCompact,
  }) {
    return _buildTerminalSection(
      context,
      index: '03',
      title: l10n.addressInformation,
      tag: 'AU',
      children: [
        BauhausTextField(
          label: l10n.addressLine1.toUpperCase(),
          hintText: l10n.streetAddressHint,
          controller: _clientAddressController,
          prefixIcon: const Icon(Icons.home_outlined, size: 18),
          validator: (value) {
            if ((value ?? '').trim().isEmpty) {
              return l10n.streetAddressRequired;
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        if (isCompact) ...[
          BauhausTextField(
            label: l10n.phoneNumber.toUpperCase(),
            hintText: l10n.phoneNumber,
            keyboardType: TextInputType.phone,
            controller: _clientPhoneController,
            prefixIcon: const Icon(Icons.phone_outlined, size: 18),
            validator: (value) {
              if ((value ?? '').trim().isEmpty) return l10n.phoneRequired;
              return null;
            },
          ),
          const SizedBox(height: 12),
          BauhausTextField(
            label: l10n.emailAddressLabel.toUpperCase(),
            hintText: l10n.emailAddress,
            keyboardType: TextInputType.emailAddress,
            controller: _clientEmailController,
            prefixIcon: const Icon(Icons.email_outlined, size: 18),
            validator: (value) {
              final email = (value ?? '').trim();
              if (email.isEmpty) return l10n.emailRequired;
              if (!RegExp(
                r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$',
              ).hasMatch(email)) {
                return l10n.emailInvalid;
              }
              return null;
            },
          ),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: BauhausTextField(
                  label: l10n.phoneNumber.toUpperCase(),
                  hintText: l10n.phoneNumber,
                  keyboardType: TextInputType.phone,
                  controller: _clientPhoneController,
                  prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) return l10n.phoneRequired;
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: BauhausTextField(
                  label: l10n.emailAddressLabel.toUpperCase(),
                  hintText: l10n.emailAddress,
                  keyboardType: TextInputType.emailAddress,
                  controller: _clientEmailController,
                  prefixIcon: const Icon(Icons.email_outlined, size: 18),
                  validator: (value) {
                    final email = (value ?? '').trim();
                    if (email.isEmpty) return l10n.emailRequired;
                    if (!RegExp(
                      r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$',
                    ).hasMatch(email)) {
                      return l10n.emailInvalid;
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        const SizedBox(height: 12),
        if (isCompact) ...[
          BauhausTextField(
            label: l10n.city.toUpperCase(),
            hintText: l10n.city,
            controller: _clientCityController,
            prefixIcon: const Icon(Icons.location_city_outlined, size: 18),
            validator: (value) {
              if ((value ?? '').trim().isEmpty) return l10n.cityRequired;
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: BauhausTextField(
                  label: l10n.state.toUpperCase(),
                  hintText: l10n.state,
                  controller: _clientStateController,
                  prefixIcon: const Icon(Icons.map_outlined, size: 18),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) return l10n.stateRequired;
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: BauhausTextField(
                  label: l10n.postcodeLabel.toUpperCase(),
                  hintText: l10n.zipCodeHint,
                  keyboardType: TextInputType.number,
                  controller: _clientZipController,
                  prefixIcon: const Icon(Icons.pin_drop_outlined, size: 18),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return l10n.zipCodeRequired;
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: BauhausTextField(
                  label: l10n.city.toUpperCase(),
                  hintText: l10n.city,
                  controller: _clientCityController,
                  prefixIcon: const Icon(
                    Icons.location_city_outlined,
                    size: 18,
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) return l10n.cityRequired;
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: BauhausTextField(
                  label: l10n.state.toUpperCase(),
                  hintText: l10n.state,
                  controller: _clientStateController,
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) return l10n.stateRequired;
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: BauhausTextField(
                  label: l10n.postcodeLabel.toUpperCase(),
                  hintText: l10n.zipCodeHint,
                  keyboardType: TextInputType.number,
                  controller: _clientZipController,
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return l10n.zipCodeRequired;
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildBusinessInfoSection(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isCompact,
  }) {
    final t = TerminalTheme.forContext(context);

    return _buildTerminalSection(
      context,
      index: '04',
      title: l10n.clientBusinessLinkSection,
      tag: 'BILLING',
      children: [
        Text(
          l10n.clientBusinessLinkLabel.toUpperCase(),
          style: t.mono(
            size: 11,
            weight: FontWeight.w700,
            color: t.text,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 6),
        BusinessNameDropdown(
          organizationId: ref.read(organizationIdProvider),
          onChanged: (selectedValue) {
            _clientBusinessNameController.text =
                selectedValue == 'Select Business Name' ? '' : selectedValue;
            debugPrint('Selected Business Name: $selectedValue');
          },
        ),
        const SizedBox(height: 8),
        Text(
          l10n.clientBusinessLinkHint,
          style: t.mono(
            size: 10,
            weight: FontWeight.w500,
            color: t.muted,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isCompact,
  }) {
    final t = TerminalTheme.forContext(context);

    return Row(
      children: [
        TerminalActionButton(
          label: l10n.cancelButton,
          outlined: true,
          expand: false,
          background: t.card,
          borderColor: t.line,
          foreground: t.text,
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TerminalActionButton(
            label: '${l10n.addClientButton} →',
            isLoading: _isSubmitting,
            background: t.lime,
            foreground: terminalInkOn(t.lime),
            onPressed: _isSubmitting
                ? null
                : () => _showConfirmationDialog(context),
          ),
        ),
      ],
    );
  }

  void _showConfirmationDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    if (!_formKey.currentState!.validate()) return;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return BauhausDialog(
          tone: BauhausDialogTone.primary,
          icon: Icons.person_add_alt_1_outlined,
          title: Text(l10n.addClient.toUpperCase()),
          content: Text(
            l10n.confirmAddClient,
            style: t.mono(
              size: 12,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.45,
            ),
          ),
          actions: [
            TerminalActionButton(
              label: l10n.cancelButton,
              outlined: true,
              expand: false,
              height: 40,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            TerminalActionButton(
              label: l10n.confirmButton,
              expand: false,
              height: 40,
              background: t.lime,
              foreground: terminalInkOn(t.lime),
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await _addClient();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _addClient() async {
    if (_isSubmitting) return;
    final l10n = AppLocalizations.of(context)!;

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final apiMethod = ref.read(apiMethodProvider);
      final sharedPreferencesUtils = ref.read(sharedPreferencesProvider);
      await sharedPreferencesUtils.init();

      final String? currentUserEmail = await sharedPreferencesUtils
          .getUserEmailFromSharedPreferences();
      final String? currentOrganizationId = sharedPreferencesUtils
          .getOrganizationId();

      final response = await apiMethod.addClient(
        _clientFirstNameController.text.trim(),
        _clientLastNameController.text.trim(),
        _clientEmailController.text.trim(),
        _clientPhoneController.text.trim(),
        _clientAddressController.text.trim(),
        _clientCityController.text.trim(),
        _clientStateController.text.trim(),
        _clientZipController.text.trim(),
        _clientBusinessNameController.text.trim(),
        userEmail: currentUserEmail,
        organizationId: currentOrganizationId,
        ndisNumber: _ndisNumberController.text.trim(),
        fundingType: _fundingType,
      );
      debugPrint('Add client response: $response');

      final isSuccess =
          response['success'] == true ||
          response['statusCode'] == 200 ||
          response['statusCode'] == 201 ||
          (response['message']?.toString().toLowerCase().contains('success') ??
              false);

      if (!mounted) return;
      final t = TerminalTheme.forContext(context);

      if (isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.clientAddedSuccess,
              style: t.mono(size: 12, color: terminalInkOn(t.lime)),
            ),
            backgroundColor: t.lime,
            behavior: SnackBarBehavior.floating,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
          ),
        );
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response['message']?.toString() ?? l10n.clientAddFailed,
              style: t.mono(size: 12, color: terminalInkOn(t.error)),
            ),
            backgroundColor: t.error,
            behavior: SnackBarBehavior.floating,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
            ),
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error adding client: $e');
      }
      if (!mounted) return;
      final t = TerminalTheme.forContext(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.errorGenericMessage,
            style: t.mono(size: 12, color: terminalInkOn(t.error)),
          ),
          backgroundColor: t.error,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
