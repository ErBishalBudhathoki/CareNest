import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/business_name_dropdown_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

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

  static const _fundingTypes = [
    'ndia_managed',
    'plan_managed',
    'self_managed',
    'combination',
  ];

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

  Color _contentColorOn(BuildContext context, Color background) {
    final colorScheme = Theme.of(context).colorScheme;
    if (background == TerminalTheme.error) return colorScheme.onError;
    if (background == TerminalTheme.secondary) {
      return colorScheme.onSecondary;
    }
    return colorScheme.onPrimary;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isCompact = _isCompactLayout(context);
    final horizontalPadding = isCompact
        ? BauhausDesign.space3
        : BauhausDesign.space4;
    final sectionSpacing = isCompact
        ? BauhausDesign.space3
        : BauhausDesign.space4;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        centerTitle: true,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        title: Text(
          l10n.addClient.toUpperCase(),
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onPrimary,
            letterSpacing: 1.0,
          ),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              horizontalPadding,
              horizontalPadding,
              horizontalPadding,
              isCompact ? BauhausDesign.space6 : BauhausDesign.space8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeroCard(context, l10n, isCompact: isCompact),
                SizedBox(height: sectionSpacing),
                _buildPersonalInfoSection(context, l10n, isCompact: isCompact),
                SizedBox(height: sectionSpacing),
                _buildContactInfoSection(context, l10n, isCompact: isCompact),
                SizedBox(height: sectionSpacing),
                _buildAddressInfoSection(context, l10n, isCompact: isCompact),
                SizedBox(height: sectionSpacing),
                _buildBusinessInfoSection(context, l10n, isCompact: isCompact),
                SizedBox(
                  height: isCompact
                      ? BauhausDesign.space5
                      : BauhausDesign.space6,
                ),
                _buildActionButtons(context, l10n, isCompact: isCompact),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isCompact,
  }) {
    const heroColor = TerminalTheme.primary;
    final foreground = _contentColorOn(context, heroColor);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: heroColor,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHard],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(
              isCompact ? BauhausDesign.space3 : BauhausDesign.space4,
            ),
            child: Row(
              children: [
                Container(
                  width: isCompact ? 40 : 44,
                  height: isCompact ? 40 : 44,
                  decoration: BoxDecoration(
                    color: foreground.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.person_add_rounded,
                    color: foreground,
                    size: isCompact ? 22 : 24,
                  ),
                ),
                SizedBox(
                  width: isCompact
                      ? BauhausDesign.space2
                      : BauhausDesign.space3,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.newClientTitle.toUpperCase(),
                        style: TerminalTheme.textTheme(context).titleLarge
                            ?.copyWith(
                              color: foreground,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: BauhausDesign.space1),
                      Text(
                        l10n.addClientDesc,
                        style: TerminalTheme.textTheme(context).bodySmall
                            ?.copyWith(
                              color: foreground.withValues(alpha: 0.92),
                            ),
                        maxLines: isCompact ? 3 : 4,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: isCompact
                  ? BauhausDesign.space3
                  : BauhausDesign.space4,
              vertical: isCompact ? BauhausDesign.space2 : BauhausDesign.space3,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
              ),
            ),
            child: Text(
              'ENTER CLIENT DETAILS',
              style: TerminalTheme.textTheme(context).labelMedium?.copyWith(
                color: TerminalTheme.primary,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color accentColor,
    required List<Widget> children,
    required bool isCompact,
  }) {
    final iconForeground = _contentColorOn(context, accentColor);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(BauhausDesign.radiusLg - 2),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(
              isCompact ? BauhausDesign.space3 : BauhausDesign.space4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: isCompact ? 32 : 36,
                      height: isCompact ? 32 : 36,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(
                          BauhausDesign.radiusSm,
                        ),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        icon,
                        size: isCompact ? 16 : 18,
                        color: iconForeground,
                      ),
                    ),
                    SizedBox(
                      width: isCompact
                          ? BauhausDesign.space2
                          : BauhausDesign.space3,
                    ),
                    Expanded(
                      child: Text(
                        title.toUpperCase(),
                        style: TerminalTheme.textTheme(context).labelLarge
                            ?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: isCompact
                      ? BauhausDesign.space3
                      : BauhausDesign.space4,
                ),
                ...children,
              ],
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
    return _buildSectionCard(
      context,
      title: l10n.personalInfoSection,
      icon: Icons.person_outline_rounded,
      accentColor: TerminalTheme.primary,
      isCompact: isCompact,
      children: [
        BauhausTextField(
          label: l10n.firstNameHint.toUpperCase(),
          hintText: l10n.firstNameHint,
          controller: _clientFirstNameController,
          prefixIcon: const Icon(Icons.person_outline, size: 20),
          validator: (value) {
            if ((value ?? '').trim().isEmpty) return l10n.firstNameRequired;
            return null;
          },
        ),
        SizedBox(
          height: isCompact ? BauhausDesign.space3 : BauhausDesign.space4,
        ),
        BauhausTextField(
          label: l10n.lastNameHint.toUpperCase(),
          hintText: l10n.lastNameHint,
          controller: _clientLastNameController,
          prefixIcon: const Icon(Icons.badge_outlined, size: 20),
          validator: (value) {
            if ((value ?? '').trim().isEmpty) return l10n.lastNameRequired;
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildContactInfoSection(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isCompact,
  }) {
    return _buildSectionCard(
      context,
      title: l10n.contactInformation,
      icon: Icons.contact_mail_outlined,
      accentColor: TerminalTheme.secondary,
      isCompact: isCompact,
      children: [
        BauhausTextField(
          label: l10n.emailAddressLabel.toUpperCase(),
          hintText: l10n.emailAddress,
          keyboardType: TextInputType.emailAddress,
          controller: _clientEmailController,
          prefixIcon: const Icon(Icons.email_outlined, size: 20),
          validator: (value) {
            final email = (value ?? '').trim();
            if (email.isEmpty) return l10n.emailRequired;
            if (!RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
              return l10n.emailInvalid;
            }
            return null;
          },
        ),
        SizedBox(
          height: isCompact ? BauhausDesign.space3 : BauhausDesign.space4,
        ),
        BauhausTextField(
          label: l10n.phoneNumber.toUpperCase(),
          hintText: l10n.phoneNumber,
          keyboardType: TextInputType.phone,
          controller: _clientPhoneController,
          prefixIcon: const Icon(Icons.phone_outlined, size: 20),
          validator: (value) {
            if ((value ?? '').trim().isEmpty) return l10n.phoneRequired;
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildAddressInfoSection(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isCompact,
  }) {
    return _buildSectionCard(
      context,
      title: l10n.addressInformation,
      icon: Icons.location_on_outlined,
      accentColor: TerminalTheme.accent,
      isCompact: isCompact,
      children: [
        BauhausTextField(
          label: l10n.addressLine1.toUpperCase(),
          hintText: l10n.streetAddressHint,
          controller: _clientAddressController,
          prefixIcon: const Icon(Icons.home_outlined, size: 20),
          validator: (value) {
            if ((value ?? '').trim().isEmpty) {
              return l10n.streetAddressRequired;
            }
            return null;
          },
        ),
        SizedBox(
          height: isCompact ? BauhausDesign.space3 : BauhausDesign.space4,
        ),
        if (isCompact)
          Column(
            children: [
              BauhausTextField(
                label: l10n.city.toUpperCase(),
                hintText: l10n.city,
                controller: _clientCityController,
                prefixIcon: const Icon(Icons.location_city_outlined, size: 20),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) return l10n.cityRequired;
                  return null;
                },
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausTextField(
                label: l10n.state.toUpperCase(),
                hintText: l10n.state,
                controller: _clientStateController,
                prefixIcon: const Icon(Icons.map_outlined, size: 20),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) return l10n.stateRequired;
                  return null;
                },
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(
                flex: 7,
                child: BauhausTextField(
                  label: l10n.city.toUpperCase(),
                  hintText: l10n.city,
                  controller: _clientCityController,
                  prefixIcon: const Icon(
                    Icons.location_city_outlined,
                    size: 20,
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) return l10n.cityRequired;
                    return null;
                  },
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Expanded(
                flex: 8,
                child: BauhausTextField(
                  label: l10n.state.toUpperCase(),
                  hintText: l10n.state,
                  controller: _clientStateController,
                  prefixIcon: const Icon(Icons.map_outlined, size: 20),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) return l10n.stateRequired;
                    return null;
                  },
                ),
              ),
            ],
          ),
        SizedBox(
          height: isCompact ? BauhausDesign.space3 : BauhausDesign.space4,
        ),
        BauhausTextField(
          label: l10n.postcodeLabel.toUpperCase(),
          hintText: l10n.zipCodeHint,
          keyboardType: TextInputType.number,
          controller: _clientZipController,
          prefixIcon: const Icon(Icons.pin_drop_outlined, size: 20),
          validator: (value) {
            if ((value ?? '').trim().isEmpty) return l10n.zipCodeRequired;
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildBusinessInfoSection(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isCompact,
  }) {
    return _buildSectionCard(
      context,
      title: l10n.clientBusinessLinkSection,
      icon: Icons.business_outlined,
      accentColor: TerminalTheme.info,
      isCompact: isCompact,
      children: [
        Text(
          l10n.clientBusinessLinkLabel.toUpperCase(),
          style: TerminalTheme.textTheme(context).labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: BauhausDesign.space1),
        BusinessNameDropdown(
          organizationId: ref.read(organizationIdProvider),
          onChanged: (selectedValue) {
            _clientBusinessNameController.text = selectedValue;
            debugPrint('Selected Business Name: $selectedValue');
          },
        ),
        const SizedBox(height: BauhausDesign.space1),
        Text(
          l10n.clientBusinessLinkHint,
          style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(
          height: isCompact ? BauhausDesign.space3 : BauhausDesign.space4,
        ),
        Text(
          'NDIS',
          style: TerminalTheme.textTheme(context).labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: BauhausDesign.space1),
        BauhausTextField(
          label: 'NDIS NUMBER',
          hintText: 'e.g. 430123456',
          keyboardType: TextInputType.number,
          controller: _ndisNumberController,
          prefixIcon: const Icon(Icons.badge_outlined, size: 20),
        ),
        SizedBox(
          height: isCompact ? BauhausDesign.space3 : BauhausDesign.space4,
        ),
        Text(
          'FUNDING TYPE',
          style: TerminalTheme.textTheme(context).labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: BauhausDesign.space1),
        DropdownButtonFormField<String>(
          initialValue: _fundingType,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: _fundingTypes
              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
              .toList(),
          onChanged: (value) =>
              setState(() => _fundingType = value ?? 'plan_managed'),
        ),
      ],
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    AppLocalizations l10n, {
    required bool isCompact,
  }) {
    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BauhausActionButton(
            text: l10n.addClientButton.toUpperCase(),
            variant: BauhausActionVariant.primary,
            icon: Icons.check_rounded,
            isLoading: _isSubmitting,
            onPressed: _isSubmitting
                ? null
                : () => _showConfirmationDialog(context),
            isFullWidth: true,
          ),
          const SizedBox(height: BauhausDesign.space3),
          BauhausActionButton(
            text: l10n.cancelButton.toUpperCase(),
            isOutlined: true,
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            isFullWidth: true,
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: BauhausActionButton(
            text: l10n.cancelButton.toUpperCase(),
            isOutlined: true,
            onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
            isFullWidth: true,
          ),
        ),
        const SizedBox(width: BauhausDesign.space3),
        Expanded(
          child: BauhausActionButton(
            text: l10n.addClientButton.toUpperCase(),
            variant: BauhausActionVariant.primary,
            icon: Icons.check_rounded,
            isLoading: _isSubmitting,
            onPressed: _isSubmitting
                ? null
                : () => _showConfirmationDialog(context),
            isFullWidth: true,
          ),
        ),
      ],
    );
  }

  void _showConfirmationDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outline,
              width: BauhausDesign.borderThick,
            ),
          ),
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Text(
            l10n.addClient.toUpperCase(),
            style: TerminalTheme.textTheme(
              dialogContext,
            ).headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          content: Text(
            l10n.confirmAddClient,
            style: TerminalTheme.textTheme(dialogContext).bodyMedium,
          ),
          actions: [
            BauhausActionButton(
              text: l10n.cancelButton.toUpperCase(),
              semanticsLabel: 'Cancel Add Client Dialog',
              variant: BauhausActionVariant.ghost,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            BauhausActionButton(
              text: l10n.confirmButton.toUpperCase(),
              semanticsLabel: 'Confirm Add Client Dialog',
              variant: BauhausActionVariant.primary,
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

      if (isSuccess) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.clientAddedSuccess),
            backgroundColor: TerminalTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
            ),
          ),
        );
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response['message']?.toString() ?? l10n.clientAddFailed,
            ),
            backgroundColor: TerminalTheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
            ),
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error adding client: $e');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.errorGenericMessage),
          backgroundColor: TerminalTheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
