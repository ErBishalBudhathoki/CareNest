import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/business/models/business_model.dart';
import 'package:carenest/app/features/business/viewmodels/business_list_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dark Kinetic Terminal directory of plan-management Businesses under the
/// current Organisation.
class BusinessListView extends ConsumerStatefulWidget {
  const BusinessListView({super.key});

  @override
  ConsumerState<BusinessListView> createState() => _BusinessListViewState();
}

class _BusinessListViewState extends ConsumerState<BusinessListView> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(businessListViewModelProvider.notifier).loadBusinesses();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<BusinessModel> _filteredBusinesses(List<BusinessModel> all) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return all;
    return all.where((b) {
      return b.businessName.toLowerCase().contains(query) ||
          b.businessEmail.toLowerCase().contains(query) ||
          b.businessPhone.toLowerCase().contains(query) ||
          b.businessCity.toLowerCase().contains(query) ||
          b.businessState.toLowerCase().contains(query) ||
          b.businessZip.toLowerCase().contains(query);
    }).toList();
  }

  Future<Map<String, String>?> _getRequiredUserContext() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.init();

    final userEmail = await prefs.getUserEmailFromSharedPreferences();
    final organizationId = prefs.getOrganizationId();

    if (userEmail == null ||
        userEmail.isEmpty ||
        organizationId == null ||
        organizationId.isEmpty) {
      if (!mounted) return null;
      final t = TerminalTheme.forContext(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.sessionDataMissing,
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
      return null;
    }

    return {'userEmail': userEmail, 'organizationId': organizationId};
  }

  Future<bool> _showConfirmDialog({
    required String title,
    required String message,
    required IconData icon,
    required String confirmText,
    BauhausDialogTone tone = BauhausDialogTone.primary,
    BauhausActionVariant confirmVariant = BauhausActionVariant.primary,
  }) async {
    final t = TerminalTheme.forContext(context);
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => BauhausDialog(
        tone: tone,
        icon: icon,
        title: Text(title.toUpperCase()),
        content: Text(
          message,
          style: t.mono(
            size: 12,
            weight: FontWeight.w500,
            color: t.text,
            height: 1.4,
          ),
        ),
        actions: [
          BauhausActionButton(
            text: 'CANCEL',
            variant: BauhausActionVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          BauhausActionButton(
            text: confirmText.toUpperCase(),
            variant: confirmVariant,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    return result == true;
  }

  ThemeData _fieldTheme(BuildContext context, TerminalThemeContext t) {
    final base = Theme.of(context);
    OutlineInputBorder outline(Color color, [double width = 1.0]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        bodyMedium: t.mono(size: 13, weight: FontWeight.w600, color: t.text),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: t.bg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        hintStyle: t.mono(size: 12, weight: FontWeight.w500, color: t.muted),
        errorStyle: t.mono(size: 10.5, weight: FontWeight.w600, color: t.error),
        prefixIconColor: t.muted,
        border: outline(t.line),
        enabledBorder: outline(t.line),
        focusedBorder: outline(t.lime, 1.5),
        errorBorder: outline(t.error, 1.5),
        focusedErrorBorder: outline(t.error, 1.5),
      ),
    );
  }

  Future<void> _showEditBusinessDialog(
    BusinessModel business,
    BusinessListViewModel viewModel,
  ) async {
    final t = TerminalTheme.forContext(context);
    if (business.id == null || business.id!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.cannotEditBusinessMissingId,
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
      return;
    }

    final nameController = TextEditingController(text: business.businessName);
    final emailController = TextEditingController(text: business.businessEmail);
    final phoneController = TextEditingController(text: business.businessPhone);
    final addressController = TextEditingController(
      text: business.businessAddress,
    );
    final cityController = TextEditingController(text: business.businessCity);
    final stateController = TextEditingController(text: business.businessState);
    final zipController = TextEditingController(text: business.businessZip);
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final dt = TerminalTheme.forContext(context);
            return BauhausDialog(
              tone: BauhausDialogTone.info,
              icon: Icons.edit_note_outlined,
              maxWidth: 640,
              title: const Text('EDIT BUSINESS'),
              content: Theme(
                data: _fieldTheme(context, dt),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BauhausTextField(
                        controller: nameController,
                        label: 'BUSINESS NAME',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      BauhausTextField(
                        controller: emailController,
                        label: 'BILLING EMAIL',
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          final value = (v ?? '').trim();
                          if (value.isEmpty) return 'Required';
                          if (!value.contains('@')) {
                            return 'Enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      BauhausTextField(
                        controller: phoneController,
                        label: 'BUSINESS PHONE',
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 12),
                      BauhausTextField(
                        controller: addressController,
                        label: 'STREET ADDRESS',
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: BauhausTextField(
                              controller: cityController,
                              label: 'SUBURB / CITY',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: BauhausTextField(
                              controller: stateController,
                              label: 'STATE',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      BauhausTextField(
                        controller: zipController,
                        label: 'POSTCODE',
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                BauhausActionButton(
                  text: 'CANCEL',
                  variant: BauhausActionVariant.ghost,
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                ),
                BauhausActionButton(
                  text: 'SAVE',
                  variant: BauhausActionVariant.primary,
                  isLoading: isSaving,
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;

                          final userContext = await _getRequiredUserContext();
                          if (userContext == null) return;
                          if (!dialogContext.mounted) return;

                          setDialogState(() => isSaving = true);
                          try {
                            final response = await viewModel.updateBusiness(
                              businessId: business.id!,
                              businessName: nameController.text.trim(),
                              businessEmail: emailController.text.trim(),
                              businessPhone: phoneController.text.trim(),
                              businessAddress: addressController.text.trim(),
                              businessCity: cityController.text.trim(),
                              businessState: stateController.text.trim(),
                              businessZip: zipController.text.trim(),
                              userEmail: userContext['userEmail']!,
                              organizationId: userContext['organizationId']!,
                            );

                            if (!mounted || !context.mounted) return;
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                            final message =
                                response['message']?.toString() ??
                                'Business updated successfully';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  message,
                                  style: dt.mono(
                                    size: 12,
                                    weight: FontWeight.w700,
                                    color: terminalInkOn(dt.lime),
                                  ),
                                ),
                                backgroundColor: dt.lime,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.zero,
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!mounted || !context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Failed to update business: $e',
                                  style: dt.mono(
                                    size: 12,
                                    weight: FontWeight.w700,
                                    color: terminalInkOn(dt.error),
                                  ),
                                ),
                                backgroundColor: dt.error,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.zero,
                                ),
                              ),
                            );
                          } finally {
                            if (mounted && dialogContext.mounted) {
                              setDialogState(() => isSaving = false);
                            }
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();
    cityController.dispose();
    stateController.dispose();
    zipController.dispose();
  }

  Future<void> _confirmDeleteBusiness(
    BusinessModel business,
    BusinessListViewModel viewModel,
  ) async {
    final t = TerminalTheme.forContext(context);
    if (business.id == null || business.id!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.cannotDeleteBusinessMissingId,
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
      return;
    }

    final confirmed = await _showConfirmDialog(
      title: 'Delete Business?',
      message:
          'This will remove ${business.businessName} from active businesses.',
      icon: Icons.delete_forever_outlined,
      tone: BauhausDialogTone.danger,
      confirmText: 'Delete',
      confirmVariant: BauhausActionVariant.error,
    );

    if (!confirmed) return;

    final userContext = await _getRequiredUserContext();
    if (userContext == null) return;

    try {
      final response = await viewModel.deleteBusiness(
        businessId: business.id!,
        userEmail: userContext['userEmail']!,
        organizationId: userContext['organizationId']!,
      );
      if (!mounted) return;
      final message =
          response['message']?.toString() ?? 'Business deleted successfully';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.lime),
            ),
          ),
          backgroundColor: t.lime,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to delete business: $e',
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
    }
  }

  Future<void> _openAddBusiness(BusinessListViewModel viewModel) async {
    await Navigator.pushNamed(context, Routes.addBusinessDetails);
    viewModel.refresh();
  }

  Widget _buildAddAction(
    TerminalThemeContext t,
    AppLocalizations l10n,
    BusinessListViewModel viewModel,
  ) {
    final fg = t.onPrimary;
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Center(
        heightFactor: 1,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _openAddBusiness(viewModel),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: fg, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 15, color: fg),
                  const SizedBox(width: 4),
                  Text(
                    l10n.addButton.toUpperCase(),
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: fg,
                      letterSpacing: 0.7,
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

  @override
  Widget build(BuildContext context) {
    ref.watch(businessListViewModelProvider);
    final viewModel = ref.read(businessListViewModelProvider.notifier);
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.businessesTitle,
        centerTitle: false,
        actions: [_buildAddAction(t, l10n, viewModel)],
      ),
      body: _buildBody(t, l10n, viewModel),
    );
  }

  Widget _buildBody(
    TerminalThemeContext t,
    AppLocalizations l10n,
    BusinessListViewModel viewModel,
  ) {
    if (viewModel.status == BusinessListStatus.loading) {
      return BauhausLoadingState(message: l10n.loadingBusinesses);
    }

    if (viewModel.status == BusinessListStatus.error) {
      return Center(
        child: BauhausErrorState(
          title: l10n.oopsTitle,
          message: viewModel.errorMessage ?? l10n.somethingWentWrong,
          onRetry: viewModel.refresh,
        ),
      );
    }

    if (viewModel.status == BusinessListStatus.empty) {
      return Center(
        child: BauhausEmptyState(
          title: l10n.noBusinessesFoundTitle,
          subtitle: l10n.noBusinessesFoundSubtitle,
          icon: Icons.business_outlined,
          actionLabel: l10n.addBusinessButton,
          onAction: () => _openAddBusiness(viewModel),
        ),
      );
    }

    final businesses = viewModel.businesses;
    final activeCount = businesses.where((b) => b.isActive).length;
    final filtered = _filteredBusinesses(businesses);

    return RefreshIndicator(
      color: t.lime,
      backgroundColor: t.panel,
      onRefresh: () async => viewModel.refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Theme(
              data: _fieldTheme(context, t).copyWith(
                inputDecorationTheme: _fieldTheme(context, t)
                    .inputDecorationTheme
                    .copyWith(fillColor: t.panel),
              ),
              child: BauhausTextField(
                controller: _searchController,
                hintText: 'SEARCH BUSINESSES, EMAIL OR CITY...',
                prefixIcon: Icon(Icons.search, size: 18, color: t.muted),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: Icon(Icons.close, size: 16, color: t.muted),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TerminalKpiTile(
                    label: 'TOTAL',
                    value: businesses.length.toString().padLeft(2, '0'),
                    accent: t.line,
                    valueColor: t.text,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'ACTIVE',
                    value: activeCount.toString().padLeft(2, '0'),
                    accent: t.lime,
                    valueColor: t.lime,
                  ),
                ),
              ],
            ),
            if (l10n.businessesSubtitle.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                l10n.businessesSubtitle,
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              TerminalPanel(
                color: t.panel,
                borderColor: t.line,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.search_off_outlined, size: 28, color: t.muted),
                    const SizedBox(height: 8),
                    Text(
                      'NO MATCHING BUSINESSES',
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TerminalActionButton(
                      label: 'CLEAR SEARCH',
                      outlined: true,
                      expand: false,
                      height: 36,
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    ),
                  ],
                ),
              )
            else
              for (final business in filtered) ...[
                _buildBusinessCard(context, t, business, viewModel),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessCard(
    BuildContext context,
    TerminalThemeContext t,
    BusinessModel business,
    BusinessListViewModel viewModel,
  ) {
    final locationParts = [
      business.businessAddress.trim(),
      business.businessCity.trim(),
      business.businessState.trim(),
      business.businessZip.trim(),
    ].where((p) => p.isNotEmpty).toList();
    final locationText = locationParts.join(', ');

    final stripeColor = business.isActive ? t.cobalt : t.muted;
    final badgeFg = business.isActive ? t.onPrimaryContainer : t.muted;
    final badgeBg = business.isActive ? t.primaryContainer : t.card;
    final badgeBorder = business.isActive ? t.lime : t.line;

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: stripeColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TerminalMonogramTile(
                name: business.businessName,
                accent: business.isActive ? t.lime : t.muted,
                size: 46,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            business.businessName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 15,
                              weight: FontWeight.w800,
                              color: t.text,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            border: Border.all(color: badgeBorder, width: 1),
                          ),
                          child: Text(
                            business.isActive ? 'ACTIVE' : 'INACTIVE',
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w800,
                              color: badgeFg,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (business.businessPhone.trim().isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        business.businessPhone.trim(),
                        style: t
                            .mono(
                              size: 11.5,
                              weight: FontWeight.w700,
                              color: t.text,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ],
                    if (business.businessEmail.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        business.businessEmail.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (locationText.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 14, color: t.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    locationText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w500,
                      color: t.muted,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: 'EDIT',
                  icon: Icons.edit_outlined,
                  outlined: true,
                  borderColor: t.line,
                  foreground: t.text,
                  height: 36,
                  onPressed: () => _showEditBusinessDialog(business, viewModel),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TerminalActionButton(
                  label: 'DELETE',
                  icon: Icons.delete_outline,
                  outlined: true,
                  borderColor: t.error,
                  foreground: t.error,
                  height: 36,
                  onPressed: () => _confirmDeleteBusiness(business, viewModel),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
