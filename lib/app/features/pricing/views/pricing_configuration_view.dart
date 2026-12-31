import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/providers/pricing_settings_providers.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PricingConfigurationView extends ConsumerStatefulWidget {
  final String adminEmail;
  final String organizationId;
  final String organizationName;

  const PricingConfigurationView({
    super.key,
    required this.adminEmail,
    required this.organizationId,
    required this.organizationName,
  });

  @override
  ConsumerState<PricingConfigurationView> createState() =>
      _PricingConfigurationViewState();
}

class _PricingConfigurationViewState
    extends ConsumerState<PricingConfigurationView>
    with TickerProviderStateMixin {
  static const String _currencyAud = 'AUD';

  late TabController _tabController;
  bool _isLoading = false;
  bool _didInitializeLocalizedDefaults = false;

  // Configuration settings
  bool _autoUpdatePricing = true;
  bool _enablePriceValidation = true;
  bool _requireApprovalForChanges = false;
  bool _enableBulkOperations = true;
  bool _enablePriceHistory = true;
  bool _enableNotifications = true;

  String _defaultCurrency = _currencyAud;
  String _pricingModel = '';
  String _roundingMethod = '';
  String _taxCalculation = '';
  String _defaultBillingUnit = 'PER HOUR';

  double _defaultMarkup = 15.0;
  double _maxPriceVariation = 20.0;
  int _priceHistoryRetention = 365;
  int _bulkOperationLimit = 1000;

  final Map<String, bool> _ruleEnabledState = {};
  final Map<String, bool> _integrationEnabledState = {};

  // Fallback base rate state
  late final ApiMethod _api;
  final TextEditingController _fallbackRateController = TextEditingController();
  final TextEditingController _retentionController = TextEditingController();
  final TextEditingController _bulkLimitController = TextEditingController();
  double? _fallbackBaseRate;
  bool _isSavingFallbackRate = false;
  String? _fallbackError;

  // Organisation NDIS registration state (drives unregistered pricing policy)
  bool _isNdisRegistered = true;
  bool _ndisStatusLoaded = false;
  String _ndisRegistrationNumber = '';

  List<Map<String, dynamic>> _getPricingRules(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      {
        'id': 'RULE001',
        'name': l10n.ruleNdisPriceCapValidationName,
        'description': l10n.ruleNdisPriceCapValidationDescription,
        'enabled': _ruleEnabledState['RULE001'] ?? true,
        'priority': l10n.rulePriorityHigh,
        'lastModified': '2024-01-15',
      },
      {
        'id': 'RULE002',
        'name': l10n.ruleMinimumRateValidationName,
        'description': l10n.ruleMinimumRateValidationDescription,
        'enabled': _ruleEnabledState['RULE002'] ?? true,
        'priority': l10n.rulePriorityMedium,
        'lastModified': '2024-01-12',
      },
      {
        'id': 'RULE003',
        'name': l10n.ruleGeographicLoadingName,
        'description': l10n.ruleGeographicLoadingDescription,
        'enabled': _ruleEnabledState['RULE003'] ?? false,
        'priority': l10n.rulePriorityLow,
        'lastModified': '2024-01-10',
      },
    ];
  }

  List<Map<String, dynamic>> _getIntegrationSettings(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      {
        'id': 'NDIS_GUIDE',
        'name': l10n.integrationNdisPriceGuideApiName,
        'description': l10n.integrationNdisPriceGuideApiDescription,
        'status': l10n.ruleStatusConnected,
        'lastSync': '2024-01-15 09:30:00',
        'enabled': _integrationEnabledState['NDIS_GUIDE'] ?? true,
      },
      {
        'id': 'ACCOUNTING',
        'name': l10n.integrationAccountingSystemName,
        'description': l10n.integrationAccountingSystemDescription,
        'status': l10n.ruleStatusDisconnected,
        'lastSync': l10n.ruleNeverSync,
        'enabled': _integrationEnabledState['ACCOUNTING'] ?? false,
      },
      {
        'id': 'CRM',
        'name': l10n.integrationCrmSystemName,
        'description': l10n.integrationCrmSystemDescription,
        'status': l10n.ruleStatusConnected,
        'lastSync': '2024-01-15 08:15:00',
        'enabled': _integrationEnabledState['CRM'] ?? true,
      },
    ];
  }

  @override
  void initState() {
    super.initState();
    _api = ref.read(app_providers.apiMethodProvider);
    _tabController = TabController(length: 4, vsync: this);
    _retentionController.text = _priceHistoryRetention.toString();
    _bulkLimitController.text = _bulkOperationLimit.toString();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _fallbackRateController.dispose();
    _retentionController.dispose();
    _bulkLimitController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInitializeLocalizedDefaults) return;
    _applyLocalizedDefaults(AppLocalizations.of(context)!);
    _didInitializeLocalizedDefaults = true;
    _loadFallbackBaseRate();
    _loadOrganizationRegistration();
  }

  void _applyLocalizedDefaults(AppLocalizations l10n) {
    _defaultCurrency = _currencyAud;
    _pricingModel = l10n.optionNdisStandard;
    _roundingMethod = l10n.optionNearestCent;
    _taxCalculation = l10n.optionGstInclusive;
  }

  Future<void> _loadOrganizationRegistration() async {
    final orgId = widget.organizationId.trim();
    if (orgId.isEmpty) return;
    try {
      final resp = await _api.getOrganizationDetails(orgId);
      final org =
          (resp['organization'] ?? resp['data']) as Map<String, dynamic>?;
      if (!mounted || org == null) return;
      final ndis = org['ndisRegistration'] as Map<String, dynamic>? ?? {};
      final status = (ndis['status'] ?? '').toString().toLowerCase();
      final isReg = status == 'registered' || ndis['isRegistered'] == true;
      final regNumber = (ndis['registrationNumber'] ?? '').toString().trim();
      setState(() {
        _isNdisRegistered = isReg;
        _ndisRegistrationNumber = regNumber;
        _ndisStatusLoaded = true;
      });
    } catch (_) {
      // Non-fatal in offline/test contexts.
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: t.bg,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(t, l10n),
          SliverFillRemaining(child: _buildTabContent(t)),
        ],
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: Consumer(
          builder: (context, ref, _) {
            final vm = ref.watch(pricingSettingsViewModelProvider);
            return TerminalActionButton(
              label: (_isLoading || vm.isLoading)
                  ? 'SAVING CONFIG...'
                  : 'SAVE CONFIG',
              icon: Icons.save_outlined,
              isLoading: _isLoading || vm.isLoading,
              onPressed: (_isLoading || vm.isLoading)
                  ? null
                  : _saveConfiguration,
            );
          },
        ),
      ),
    );
  }

  Widget _buildSliverAppBar(TerminalThemeContext t, AppLocalizations l10n) {
    final bg = t.lime;
    final fg = t.onPrimary;
    final overlay = ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return SliverAppBar(
      toolbarHeight: BauhausDesign.appBarCompactHeight,
      floating: false,
      pinned: true,
      centerTitle: false,
      backgroundColor: bg,
      foregroundColor: fg,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      systemOverlayStyle: overlay,
      elevation: 0,
      leadingWidth: 48,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: fg, size: 22),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        'PRICING CONFIG',
        style: t.display(
          size: 16,
          weight: FontWeight.w800,
          color: fg,
          letterSpacing: 0.7,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        _buildHeaderActionIcon(
          t: t,
          icon: Icons.refresh,
          tooltip: l10n.resetToDefaultsTooltip,
          onTap: _resetConfiguration,
          color: t.panel,
          iconColor: t.text,
        ),
        const SizedBox(width: 8),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Container(
          decoration: BoxDecoration(
            color: t.panel,
            border: Border(
              top: BorderSide(color: t.line, width: 2),
              bottom: BorderSide(color: t.line, width: 2),
            ),
          ),
          child: TabBar(
            controller: _tabController,
            indicatorColor: t.lime,
            indicatorWeight: 3,
            indicator: BoxDecoration(
              border: Border(bottom: BorderSide(color: t.lime, width: 3)),
            ),
            dividerColor: Colors.transparent,
            labelColor: t.text,
            unselectedLabelColor: t.muted,
            labelStyle: t.mono(
              size: 11,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.5,
            ),
            unselectedLabelStyle: t.mono(
              size: 11,
              weight: FontWeight.w600,
              color: t.muted,
              letterSpacing: 0.5,
            ),
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: l10n.tabGeneralSettings.toUpperCase()),
              Tab(text: l10n.tabPricingRules.toUpperCase()),
              Tab(text: l10n.tabIntegrations.toUpperCase()),
              Tab(text: l10n.tabAdvanced.toUpperCase()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(TerminalThemeContext t) {
    return Container(
      color: t.bg,
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildGeneralSettingsTab(t),
          _buildPricingRulesTab(t),
          _buildIntegrationsTab(t),
          _buildAdvancedTab(t),
        ],
      ),
    );
  }

  Widget _buildHeaderActionIcon({
    required TerminalThemeContext t,
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
    required Color color,
    Color? iconColor,
    bool padEdges = true,
  }) {
    final fill = onTap == null ? t.card : color;
    final fg = iconColor ?? terminalInkOn(fill);

    return Padding(
      padding: EdgeInsets.only(
        right: padEdges ? 4 : 0,
        top: padEdges ? BauhausDesign.space2 : 0,
        bottom: padEdges ? BauhausDesign.space2 : 0,
      ),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: BauhausDesign.space8 + BauhausDesign.space1,
            height: BauhausDesign.space8 + BauhausDesign.space1,
            decoration: BoxDecoration(
              color: fill,
              border: Border.all(
                color: t.line,
                width: BauhausDesign.borderThick,
              ),
            ),
            child: Icon(icon, size: BauhausDesign.fontXl, color: fg),
          ),
        ),
      ),
    );
  }

  Widget _buildPanelTitle(String text) {
    return Text(
      text.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
        color: Theme.of(context).colorScheme.onSurface,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.6,
      ),
    );
  }

  Widget _buildGeneralSettingsTab(TerminalThemeContext t) {
    final l10n = AppLocalizations.of(context)!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPanelTitle(l10n.generalPricingSettings),
          const SizedBox(height: BauhausDesign.space3),
          _buildSettingsSection(
            t,
            '01. DEFAULT MARKUP & GST',
            trailingTag: 'BASE RULES',
            trailingTagAccent: t.lime,
            children: [
              _buildMarkupStepper(t, l10n),
              const SizedBox(height: 12),
              _buildGstSelector(t, l10n),
              const SizedBox(height: 12),
              _buildBillingUnitSelector(t),
              const SizedBox(height: 12),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: BauhausDropdownField<String>(
                      label: l10n.defaultCurrency.toUpperCase(),
                      initialValue: _defaultCurrency,
                      items: const ['AUD', 'USD', 'EUR', 'GBP']
                          .map(
                            (code) => DropdownMenuItem(
                              value: code,
                              child: Text(code),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _defaultCurrency = value);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BauhausDropdownField<String>(
                      label: l10n.pricingModel.toUpperCase(),
                      initialValue: _pricingModel,
                      items:
                          [
                                l10n.optionNdisStandard,
                                l10n.optionCustom,
                                l10n.optionHybrid,
                              ]
                              .map(
                                (opt) => DropdownMenuItem(
                                  value: opt,
                                  child: Text(
                                    opt,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _pricingModel = value);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              BauhausDropdownField<String>(
                label: l10n.roundingMethod.toUpperCase(),
                initialValue: _roundingMethod,
                items:
                    [
                          l10n.optionNearestCent,
                          l10n.optionRoundUp,
                          l10n.optionRoundDown,
                          l10n.optionNoRounding,
                        ]
                        .map(
                          (opt) =>
                              DropdownMenuItem(value: opt, child: Text(opt)),
                        )
                        .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _roundingMethod = value);
                  }
                },
              ),
              const SizedBox(height: 10),
              _buildSliderSetting(
                t,
                '${l10n.maxPriceVariation} (%)',
                _maxPriceVariation,
                0.0,
                100.0,
                (value) => setState(() => _maxPriceVariation = value),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          _buildSettingsSection(
            t,
            '02. ROUNDING & CAPS',
            trailingTag: '4 CONTROLS',
            children: [
              _buildTerminalSwitchTile(
                t,
                l10n.autoUpdatePricing,
                l10n.autoUpdatePricingDesc,
                _autoUpdatePricing,
                (value) => setState(() => _autoUpdatePricing = value),
              ),
              const SizedBox(height: 8),
              _buildTerminalSwitchTile(
                t,
                l10n.enablePriceValidation,
                l10n.enablePriceValidationDesc,
                _enablePriceValidation,
                (value) => setState(() => _enablePriceValidation = value),
              ),
              const SizedBox(height: 8),
              _buildTerminalSwitchTile(
                t,
                l10n.requireApproval,
                l10n.requireApprovalDesc,
                _requireApprovalForChanges,
                (value) => setState(() => _requireApprovalForChanges = value),
              ),
              const SizedBox(height: 8),
              _buildTerminalSwitchTile(
                t,
                l10n.enableBulkOperations,
                l10n.enableBulkOperationsDesc,
                _enableBulkOperations,
                (value) => setState(() => _enableBulkOperations = value),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          _buildProviderRegistrationPanel(t),
          const SizedBox(height: BauhausDesign.space3),
          _buildSettingsSection(
            t,
            '04. ${l10n.fallbackBaseRateSection.toUpperCase()}',
            children: [
              Text(
                l10n.organizationFallbackBaseRate,
                style: t.display(
                  size: 13,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.organizationFallbackDesc,
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              BauhausTextField(
                controller: _fallbackRateController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                hintText: _fallbackBaseRate != null
                    ? _fallbackBaseRate!.toStringAsFixed(2)
                    : l10n.fallbackRateHint,
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        l10n.fallbackCurrencyHint,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: t.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_fallbackError != null) ...[
                const SizedBox(height: 8),
                TerminalNoticeBanner(message: _fallbackError!, isError: true),
              ],
              const SizedBox(height: 10),
              TerminalActionButton(
                label: _isSavingFallbackRate
                    ? '${l10n.save.toUpperCase()}...'
                    : l10n.save.toUpperCase(),
                isLoading: _isSavingFallbackRate,
                onPressed: _isSavingFallbackRate ? null : _saveFallbackBaseRate,
                height: 40,
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildMarkupStepper(TerminalThemeContext t, AppLocalizations l10n) {
    final sign = _defaultMarkup >= 0 ? '+' : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DEFAULT MARKUP PERCENTAGE',
          style: t.mono(
            size: 10,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 52,
          decoration: BoxDecoration(
            color: t.card,
            border: Border.all(color: t.line, width: 1.5),
          ),
          child: Row(
            children: [
              InkWell(
                onTap: () => setState(
                  () =>
                      _defaultMarkup = (_defaultMarkup - 0.5).clamp(0.0, 50.0),
                ),
                child: Container(
                  width: 48,
                  height: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(right: BorderSide(color: t.line, width: 1)),
                  ),
                  child: Text(
                    '-',
                    style: t.mono(
                      size: 18,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '$sign${_defaultMarkup.toStringAsFixed(1)}%',
                    style: t
                        .mono(size: 22, weight: FontWeight.w800, color: t.lime)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ),
              InkWell(
                onTap: () => setState(
                  () =>
                      _defaultMarkup = (_defaultMarkup + 0.5).clamp(0.0, 50.0),
                ),
                child: Container(
                  width: 48,
                  height: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: t.line, width: 1)),
                  ),
                  child: Text(
                    '+',
                    style: t.mono(
                      size: 18,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGstSelector(TerminalThemeContext t, AppLocalizations l10n) {
    final options = [
      (label: 'NDIS EXEMPT 0%', value: l10n.optionGstInclusive),
      (label: 'GST 10%', value: l10n.optionGstExclusive),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'GST TREATMENT SELECTOR',
          style: t.mono(
            size: 10,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _buildSegmentedOption(
                  t: t,
                  label: options[i].label,
                  selected: _taxCalculation == options[i].value,
                  onTap: () =>
                      setState(() => _taxCalculation = options[i].value),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildBillingUnitSelector(TerminalThemeContext t) {
    const units = ['PER HOUR', 'PER KM', 'EACH'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DEFAULT BILLING UNIT',
          style: t.mono(
            size: 10,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < units.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _buildSegmentedOption(
                  t: t,
                  label: units[i],
                  selected: _defaultBillingUnit == units[i],
                  onTap: () => setState(() => _defaultBillingUnit = units[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildSegmentedOption({
    required TerminalThemeContext t,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 40,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? t.primaryContainer : t.card,
          border: Border.all(
            color: selected ? t.lime : t.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.mono(
            size: 10.5,
            weight: FontWeight.w800,
            color: selected ? t.onPrimaryContainer : t.muted,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }

  Widget _buildTerminalSwitchTile(
    TerminalThemeContext t,
    String title,
    String description,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: t.display(
                    size: 13,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description.toUpperCase(),
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          BauhausSwitch(
            value: value,
            onChanged: onChanged,
            variant: BauhausSwitchVariant.primary,
          ),
        ],
      ),
    );
  }

  Widget _buildProviderRegistrationPanel(TerminalThemeContext t) {
    final accent = _isNdisRegistered ? t.cobalt : t.orange;
    final badgeText = _isNdisRegistered
        ? 'REGISTERED NDIS PROVIDER'
        : 'UNREGISTERED PROVIDER';
    final description = _isNdisRegistered
        ? 'Registered status mandates strict NDIS Pricing Arrangements & Price Limits (PAPL) compliance. Unregistered pricing rules and custom above-cap rates are automatically restricted for agency-managed plans.'
        : 'Unregistered provider status applies unregistered pricing rules. Services are restricted to self-managed and plan-managed participants under your organisation rate policy.';

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1.5,
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '03. PROVIDER REGISTRATION STATUS',
            style: t.display(
              size: 13.5,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: t.bg,
                        border: Border.all(color: accent, width: 1.5),
                      ),
                      child: Text(
                        badgeText,
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w800,
                          color: accent,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    if (_ndisRegistrationNumber.isNotEmpty)
                      Text(
                        'ID · $_ndisRegistrationNumber',
                        style: t
                            .mono(
                              size: 10,
                              weight: FontWeight.w700,
                              color: t.muted,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      )
                    else if (!_ndisStatusLoaded)
                      Text(
                        'ORG · ${widget.organizationName.toUpperCase()}',
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w700,
                          color: t.muted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  description,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Mirrors [_buildGeneralSettingsTab]: a panel title row, then the sections.
  /// The trailing action icon makes that row 36px tall against a 16px heading,
  /// so the `space1` gap below absorbs the extra band the icon creates.
  Widget _buildPricingRulesTab(TerminalThemeContext t) {
    final l10n = AppLocalizations.of(context)!;
    final rules = _getPricingRules(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _buildPanelTitle(l10n.pricingRulesTitle)),
              _buildHeaderActionIcon(
                t: t,
                icon: Icons.add,
                tooltip: l10n.addRuleAction,
                onTap: _addNewRule,
                color: t.lime,
                iconColor: t.onPrimary,
                padEdges: false,
              ),
            ],
          ),
          // Keeps the first rule card aligned flush with General Settings.
          const SizedBox(height: BauhausDesign.space1),
          ...rules.map((rule) => _buildPricingRuleCard(t, rule)),
        ],
      ),
    );
  }

  Widget _buildPricingRuleCard(
    TerminalThemeContext t,
    Map<String, dynamic> rule,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final ruleId = rule['id'].toString();
    final priorityColor = rule['priority'] == l10n.rulePriorityHigh
        ? t.error
        : rule['priority'] == l10n.rulePriorityMedium
        ? t.orange
        : t.lime;

    return Container(
      margin: const EdgeInsets.only(bottom: BauhausDesign.space2),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: BauhausDesign.borderThick),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.inverseSurface,
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space3,
              vertical: BauhausDesign.space2,
            ),
            child: Text(
              ruleId,
              style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onInverseSurface,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: 4, height: 34, color: priorityColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        rule['name'].toString(),
                        style: t.display(
                          size: 14,
                          weight: FontWeight.w800,
                          color: t.text,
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
                        color: priorityColor,
                        border: Border.all(color: t.line, width: 1.5),
                      ),
                      child: Text(
                        rule['priority'].toString().toUpperCase(),
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: terminalInkOn(priorityColor),
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    BauhausSwitch(
                      value: rule['enabled'] == true,
                      onChanged: (value) {
                        setState(() => _ruleEnabledState[ruleId] = value);
                      },
                      variant: BauhausSwitchVariant.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  rule['description'].toString(),
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.lastModified(rule['lastModified'].toString()),
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.edit.toUpperCase(),
                        outlined: true,
                        height: 36,
                        onPressed: () => _editRule(rule),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.delete.toUpperCase(),
                        background: t.error,
                        height: 36,
                        onPressed: () => _deleteRule(ruleId),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntegrationsTab(TerminalThemeContext t) {
    final l10n = AppLocalizations.of(context)!;
    final integrations = _getIntegrationSettings(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPanelTitle(l10n.systemIntegrations),
          const SizedBox(height: BauhausDesign.space3),
          ...integrations.map(
            (integration) => _buildIntegrationCard(t, integration),
          ),
        ],
      ),
    );
  }

  Widget _buildIntegrationCard(
    TerminalThemeContext t,
    Map<String, dynamic> integration,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final integrationId = integration['id'].toString();
    final isConnected = integration['status'] == l10n.ruleStatusConnected;
    final statusColor = isConnected ? t.lime : t.error;

    return Container(
      margin: const EdgeInsets.only(bottom: BauhausDesign.space2),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: BauhausDesign.borderThick),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.inverseSurface,
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space3,
              vertical: BauhausDesign.space2,
            ),
            child: Text(
              l10n.systemIntegrations.toUpperCase(),
              style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onInverseSurface,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(width: 4, height: 34, color: statusColor),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        integration['name'].toString(),
                        style: t.display(
                          size: 14,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TerminalStatusChip(
                      label: integration['status'].toString(),
                      color: statusColor,
                      filled: true,
                      fontSize: 9.5,
                    ),
                    const SizedBox(width: 8),
                    BauhausSwitch(
                      value: integration['enabled'] == true,
                      onChanged: (value) {
                        setState(
                          () => _integrationEnabledState[integrationId] = value,
                        );
                      },
                      variant: BauhausSwitchVariant.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  integration['description'].toString(),
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.lastSynced(integration['lastSync'].toString()),
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (isConnected) ...[
                      Expanded(
                        child: TerminalActionButton(
                          label: l10n.sync.toUpperCase(),
                          outlined: true,
                          height: 36,
                          onPressed: () =>
                              _syncIntegration(integration['name'].toString()),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.configure.toUpperCase(),
                        height: 36,
                        onPressed: () => _configureIntegration(
                          integration['name'].toString(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvancedTab(TerminalThemeContext t) {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildPanelTitle(l10n.advancedConfiguration),
          const SizedBox(height: BauhausDesign.space3),
          _buildSettingsSection(
            t,
            l10n.dataManagement,
            children: [
              _buildNumberField(
                t,
                l10n.priceHistoryRetention,
                _retentionController,
                30,
                1095,
                (value) => setState(() => _priceHistoryRetention = value),
              ),
              const SizedBox(height: 10),
              _buildNumberField(
                t,
                l10n.bulkOperationLimit,
                _bulkLimitController,
                100,
                10000,
                (value) => setState(() => _bulkOperationLimit = value),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          _buildSettingsSection(
            t,
            l10n.notificationsAndAlerts,
            children: [
              _buildTerminalSwitchTile(
                t,
                l10n.enableNotifications,
                l10n.enableNotificationsDesc,
                _enableNotifications,
                (value) => setState(() => _enableNotifications = value),
              ),
              const SizedBox(height: 8),
              _buildTerminalSwitchTile(
                t,
                l10n.enablePriceHistory,
                l10n.enablePriceHistoryDesc,
                _enablePriceHistory,
                (value) => setState(() => _enablePriceHistory = value),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          _buildSettingsSection(
            t,
            l10n.systemMaintenance,
            children: [
              _buildMaintenanceRow(
                t,
                l10n.exportConfiguration,
                l10n.exportConfigurationDesc,
                Icons.download,
                t.cobalt,
                _exportConfiguration,
              ),
              const SizedBox(height: 8),
              _buildMaintenanceRow(
                t,
                l10n.importConfiguration,
                l10n.importConfigurationDesc,
                Icons.upload,
                t.lime,
                _importConfiguration,
              ),
              const SizedBox(height: 8),
              _buildMaintenanceRow(
                t,
                l10n.resetToDefaults,
                l10n.resetToDefaultsDesc,
                Icons.restore,
                t.orange,
                _resetToDefaults,
              ),
              const SizedBox(height: 8),
              _buildMaintenanceRow(
                t,
                l10n.clearPriceHistory,
                l10n.clearPriceHistoryDesc,
                Icons.delete_forever,
                t.error,
                _clearPriceHistory,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSection(
    TerminalThemeContext t,
    String title, {
    required List<Widget> children,
    String? trailingTag,
    Color? trailingTagAccent,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).colorScheme.onSurface,
          width: BauhausDesign.borderThick,
        ),
        color: t.panel,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.inverseSurface,
            padding: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space3,
              vertical: BauhausDesign.space2,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    style: TerminalTheme.textTheme(context).labelSmall
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onInverseSurface,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                  ),
                ),
                if (trailingTag != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: trailingTagAccent != null
                          ? t.primaryContainer
                          : Colors.transparent,
                      border: Border.all(
                        color:
                            trailingTagAccent ??
                            Theme.of(context).colorScheme.onInverseSurface,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      trailingTag.toUpperCase(),
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w800,
                        color: trailingTagAccent != null
                            ? t.onPrimaryContainer
                            : Theme.of(context).colorScheme.onInverseSurface,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderSetting(
    TerminalThemeContext t,
    String label,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${value.toStringAsFixed(1)}%',
              style: t
                  .mono(size: 12, weight: FontWeight.w800, color: t.lime)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          divisions: ((max - min) / 1).round(),
          onChanged: onChanged,
          activeColor: t.lime,
          inactiveColor: t.line,
        ),
      ],
    );
  }

  Widget _buildNumberField(
    TerminalThemeContext t,
    String label,
    TextEditingController controller,
    int min,
    int max,
    ValueChanged<int> onChanged,
  ) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label.toUpperCase(),
            style: t.mono(size: 10.5, weight: FontWeight.w700, color: t.text),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: BauhausTextField(
            controller: controller,
            keyboardType: TextInputType.number,
            hintText: '$min - $max',
            onChanged: (text) {
              final newValue = int.tryParse(text);
              if (newValue != null && newValue >= min && newValue <= max) {
                onChanged(newValue);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMaintenanceRow(
    TerminalThemeContext t,
    String title,
    String description,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              border: Border.all(color: t.line, width: 1.5),
            ),
            child: Icon(icon, color: terminalInkOn(color), size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  style: t.display(
                    size: 12.5,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TerminalActionButton(
            label: AppLocalizations.of(context)!.configure.toUpperCase(),
            onPressed: onPressed,
            expand: false,
            height: 34,
          ),
        ],
      ),
    );
  }

  Future<void> _saveConfiguration() async {
    final l10n = AppLocalizations.of(context)!;
    if (_isLoading) return;
    setState(() => _isLoading = true);

    bool didSave = false;
    try {
      final generalSettingsPayload = {
        'autoUpdatePricing': _autoUpdatePricing,
        'enablePriceValidation': _enablePriceValidation,
        'requireApprovalForChanges': _requireApprovalForChanges,
        'enableBulkOperations': _enableBulkOperations,
        'enablePriceHistory': _enablePriceHistory,
        'enableNotifications': _enableNotifications,
        'defaultCurrency': _defaultCurrency,
        'pricingModel': _pricingModel,
        'roundingMethod': _roundingMethod,
        'taxCalculation': _taxCalculation,
        'defaultMarkup': _defaultMarkup,
        'maxPriceVariation': _maxPriceVariation,
        'priceHistoryRetention': _priceHistoryRetention,
        'bulkOperationLimit': _bulkOperationLimit,
      };
      final settingsResp = await _api.updateGeneralPricingSettings(
        widget.organizationId,
        generalSettingsPayload,
      );
      if (settingsResp['success'] == true) {
        didSave = true;
        _showSnackBar(
          settingsResp['message'] ?? l10n.settingsSaved,
          isSuccess: true,
        );
      } else {
        final msg =
            settingsResp['message'] ??
            l10n.failedToSaveSettings(l10n.errorGenericMessage);
        _showSnackBar(msg, isError: true);
      }

      final input = _fallbackRateController.text.trim();
      final parsed = double.tryParse(input);
      final shouldSaveFallback =
          input.isNotEmpty &&
          parsed != null &&
          parsed > 0 &&
          parsed != _fallbackBaseRate;

      if (shouldSaveFallback) {
        await _saveFallbackBaseRate();
        didSave = true;
      }

      if (!mounted) return;
      if (!didSave) {
        _showSnackBar(l10n.noChangesToSave);
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar(l10n.failedToSaveSettings(e.toString()), isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _resetConfiguration() {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.restore,
        title: Text(l10n.resetConfigurationTitle.toUpperCase()),
        content: Text(l10n.resetConfigurationConfirm),
        actions: [
          TerminalActionButton(
            label: l10n.cancel.toUpperCase(),
            outlined: true,
            expand: false,
            height: 38,
            onPressed: () => Navigator.pop(dialogContext),
          ),
          TerminalActionButton(
            label: l10n.reset.toUpperCase(),
            expand: false,
            height: 38,
            onPressed: () {
              Navigator.pop(dialogContext);
              _performReset();
            },
          ),
        ],
      ),
    );
  }

  void _performReset() {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _autoUpdatePricing = true;
      _enablePriceValidation = true;
      _requireApprovalForChanges = false;
      _enableBulkOperations = true;
      _enablePriceHistory = true;
      _enableNotifications = true;
      _applyLocalizedDefaults(l10n);
      _defaultBillingUnit = 'PER HOUR';
      _defaultMarkup = 15.0;
      _maxPriceVariation = 20.0;
      _priceHistoryRetention = 365;
      _bulkOperationLimit = 1000;
      _retentionController.text = '365';
      _bulkLimitController.text = '1000';
      _ruleEnabledState.clear();
      _integrationEnabledState.clear();
    });
    _showSnackBar(l10n.configurationResetSuccess, isSuccess: true);
  }

  void _addNewRule() {
    _showSnackBar(AppLocalizations.of(context)!.addPricingRuleDialog);
  }

  void _editRule(Map<String, dynamic> rule) {
    _showSnackBar(
      AppLocalizations.of(context)!.editPricingRuleDialog(rule['name']),
    );
  }

  void _deleteRule(String ruleId) {
    _showSnackBar(AppLocalizations.of(context)!.pricingRuleDeleted);
  }

  void _syncIntegration(String integrationName) {
    _showSnackBar(
      AppLocalizations.of(context)!.syncingIntegration(integrationName),
    );
  }

  void _configureIntegration(String integrationName) {
    _showSnackBar(
      AppLocalizations.of(context)!.configureIntegrationHint(integrationName),
    );
  }

  void _exportConfiguration() {
    _showSnackBar(AppLocalizations.of(context)!.exportingConfigurationMsg);
  }

  void _importConfiguration() {
    _showSnackBar(AppLocalizations.of(context)!.importConfigurationDialogHint);
  }

  void _resetToDefaults() {
    _resetConfiguration();
  }

  void _clearPriceHistory() {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    showDialog(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.danger,
        icon: Icons.delete_forever,
        title: Text(l10n.priceHistoryClearedTitle.toUpperCase()),
        content: Text(l10n.priceHistoryClearedConfirm),
        actions: [
          TerminalActionButton(
            label: l10n.cancel.toUpperCase(),
            outlined: true,
            expand: false,
            height: 38,
            onPressed: () => Navigator.pop(dialogContext),
          ),
          TerminalActionButton(
            label: l10n.clear.toUpperCase(),
            background: t.error,
            expand: false,
            height: 38,
            onPressed: () {
              Navigator.pop(dialogContext);
              _showSnackBar(l10n.priceHistoryClearedSuccess, isSuccess: true);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _loadFallbackBaseRate() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _fallbackError = null);
    try {
      final rate = await _api.getFallbackBaseRate(widget.organizationId);
      if (!mounted) return;
      setState(() {
        _fallbackBaseRate = rate;
        _fallbackRateController.text = rate != null
            ? rate.toStringAsFixed(2)
            : '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _fallbackError = l10n.failedLoadFallbackBaseRate(e.toString());
      });
    }
  }

  Future<void> _saveFallbackBaseRate() async {
    final l10n = AppLocalizations.of(context)!;
    final input = _fallbackRateController.text.trim();
    final parsed = double.tryParse(input);
    if (parsed == null || parsed <= 0) {
      setState(() => _fallbackError = l10n.validPositiveAmountError);
      return;
    }
    setState(() {
      _isSavingFallbackRate = true;
      _fallbackError = null;
    });
    try {
      final result = await _api.setFallbackBaseRate(
        widget.organizationId,
        parsed,
        widget.adminEmail,
      );
      if (!mounted) return;
      if (result['success'] == true) {
        setState(() {
          _fallbackBaseRate = parsed;
          _isSavingFallbackRate = false;
        });
        _showSnackBar(
          result['message'] ?? l10n.fallbackRateUpdatedSuccess,
          isSuccess: true,
        );
      } else {
        setState(() {
          _isSavingFallbackRate = false;
          _fallbackError =
              result['message'] ?? l10n.failedUpdateFallbackBaseRate;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSavingFallbackRate = false;
        _fallbackError = l10n.errorUpdatingFallbackBaseRate(e.toString());
      });
    }
  }

  void _showSnackBar(
    String message, {
    bool isSuccess = false,
    bool isError = false,
  }) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final bg = isError
        ? t.error
        : isSuccess
        ? t.lime
        : t.panel;
    final fg = isError || isSuccess ? terminalInkOn(bg) : t.text;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(size: 11.5, weight: FontWeight.w700, color: fg),
        ),
        backgroundColor: bg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: t.line, width: 1.5),
        ),
        margin: const EdgeInsets.all(BauhausDesign.space4),
      ),
    );
  }
}
