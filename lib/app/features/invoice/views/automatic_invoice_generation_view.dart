import 'dart:io';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/core/providers/invoice_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/services/send_invoice_service.dart';
import 'package:carenest/app/features/invoice/utils/registration_policy_ui.dart';
import 'package:carenest/app/features/invoice/viewmodels/automatic_invoice_viewmodel.dart';
import 'package:carenest/app/features/invoice/viewmodels/employee_selection_viewmodel.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/utils/pdf/pdf_viewer.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/config/environment.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Automatic Invoice Generation View
/// Rebuilt on the Dark Kinetic Terminal design language (dual-mode).
class AutomaticInvoiceGenerationView extends ConsumerStatefulWidget {
  final String? organizationId;
  final String? organizationName;
  final String? email;
  final bool autoMode;
  final String? invoiceType;

  const AutomaticInvoiceGenerationView({
    super.key,
    this.organizationId,
    this.organizationName,
    this.email,
    this.autoMode = false,
    this.invoiceType,
  });

  @override
  ConsumerState<AutomaticInvoiceGenerationView> createState() =>
      _AutomaticInvoiceGenerationViewState();
}

enum _PeriodPreset { currentFortnight, lastFortnight, custom }

class _AutomaticInvoiceGenerationViewState
    extends ConsumerState<AutomaticInvoiceGenerationView> {
  static const List<String> _shortMonths = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  // Monday epoch anchored to AU FY24-25 start for 14-day NDIS cycles.
  static final DateTime _ndisCycleEpoch = DateTime(2024, 7, 1);

  String? _organizationId;
  bool _hasAttemptedGeneration = false;
  bool _includeExpenses = true;
  bool _applyTax = true;
  // Unregistered-provider registration policy (blocked categories +
  // modifier clamps); off = pre-allow blocked supports without the dialog.
  bool _enforceRegistrationPolicy = true;
  double _taxRate = 0.00;
  bool _validatePrices = true;
  bool _allowPriceCapOverride = false;
  bool _includeDetailedPricingInfo = true;
  final Set<String> _sendingPdfPaths = {};

  bool _useSelectedEmployees =
      false; // false => All employees, true => Selected employees only
  final Set<String> _selectedEmployeeEmails = {};
  bool _useSelectedClients =
      false; // false => All clients, true => Selected clients only
  final Set<String> _selectedClientEmails = {};

  // Local state for NDIS invoice period selection
  DateTime? _selectedStartDate;
  DateTime? _selectedEndDate;
  _PeriodPreset? _periodPreset;

  @override
  void initState() {
    super.initState();
    // Prevent stale error/progress state when opening this screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(automaticInvoiceViewModelProvider.notifier).reset();
      }
    });
    _loadOrganizationId();
  }

  Future<void> _loadOrganizationId() async {
    if (widget.organizationId != null) {
      _organizationId = widget.organizationId;
    } else {
      final sharedPrefs = SharedPreferencesUtils();
      await sharedPrefs.init();
      _organizationId = sharedPrefs.getString('organizationId');

      if (mounted) {
        setState(() {});
      }
    }
  }

  String _safePersonName(String? raw, {required String fallback}) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return fallback;
    if (value.contains('@')) return fallback;
    if (RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(value)) return fallback;
    return value;
  }

  DateTime _currentFortnightStart() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diffDays = today.difference(_ndisCycleEpoch).inDays;
    final cycleIndex = (diffDays / 14).floor();
    return _ndisCycleEpoch.add(Duration(days: cycleIndex * 14));
  }

  int _cycleNumberFor(DateTime start) {
    final diffDays = start.difference(_ndisCycleEpoch).inDays;
    final raw = (diffDays / 14).floor();
    return (raw % 26) + 1;
  }

  void _selectFortnightPreset(_PeriodPreset preset) {
    final currentStart = _currentFortnightStart();
    if (preset == _PeriodPreset.currentFortnight) {
      setState(() {
        _periodPreset = preset;
        _selectedStartDate = currentStart;
        _selectedEndDate = currentStart.add(const Duration(days: 13));
      });
    } else if (preset == _PeriodPreset.lastFortnight) {
      final prevStart = currentStart.subtract(const Duration(days: 14));
      setState(() {
        _periodPreset = preset;
        _selectedStartDate = prevStart;
        _selectedEndDate = prevStart.add(const Duration(days: 13));
      });
    }
  }

  Future<void> _pickCustomPeriod() async {
    final picked = await showBauhausDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialStart: (_selectedStartDate != null && _selectedEndDate != null)
          ? _selectedStartDate
          : null,
      initialEnd: (_selectedStartDate != null && _selectedEndDate != null)
          ? _selectedEndDate
          : null,
    );
    if (picked != null && mounted) {
      setState(() {
        _periodPreset = _PeriodPreset.custom;
        _selectedStartDate = picked.start;
        _selectedEndDate = picked.end;
      });
    }
  }

  String _formatCycleDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final mon = _shortMonths[dt.month - 1];
    return '$day $mon ${dt.year}';
  }

  String _formatShortDayMonth(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final mon = _shortMonths[dt.month - 1];
    return '$day $mon';
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(automaticInvoiceViewModelProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.automaticInvoiceGenerationTitle,
        subtitle: widget.organizationName ?? l10n.organizationLabel,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Align(
              alignment: Alignment.center,
              child: Text(
                'BATCH // RUN',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: t.onPrimary,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _buildBody(t, state, l10n),
      bottomNavigationBar: _organizationId == null
          ? null
          : _buildBottomBar(t, state, l10n),
    );
  }

  Widget _buildBody(
    TerminalThemeContext t,
    AutomaticInvoiceState state,
    AppLocalizations l10n,
  ) {
    if (_organizationId == null) {
      return const Center(child: BauhausLoadingState(showMessage: false));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPeriodSelectorStrip(t, l10n),
              const SizedBox(height: 12),
              _buildKpiTelemetryStrip(t, state),
              const SizedBox(height: 12),
              _buildToggleMatrixPanel(t, l10n),
              const SizedBox(height: 16),
              _buildScopeSection(t, l10n),
              if (_hasAttemptedGeneration && state.isLoading) ...[
                const SizedBox(height: 16),
                _buildProgressSection(t, state, l10n),
              ],
              if (_hasAttemptedGeneration && state.errorMessage.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildErrorSection(t, state, l10n),
              ],
              if (_hasAttemptedGeneration && state.isCompleted) ...[
                const SizedBox(height: 16),
                _buildResultsSection(t, state, l10n),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Section 2 (Stitch2): 3-segment NDIS fortnight/custom selector + readout.
  Widget _buildPeriodSelectorStrip(
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    final hasRange = _selectedStartDate != null && _selectedEndDate != null;
    final String readoutText;
    if (hasRange) {
      final start = _selectedStartDate!;
      final end = _selectedEndDate!;
      final days = end.difference(start).inDays + 1;
      final suffix = _periodPreset == _PeriodPreset.custom
          ? '$days-DAY RANGE'
          : 'NDIS CYCLE ${_cycleNumberFor(start)}';
      readoutText =
          '${_formatShortDayMonth(start)} – ${_formatCycleDate(end)} // $suffix';
    } else {
      readoutText = l10n.noPeriodSelectedText.toUpperCase();
    }

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _buildPeriodChip(
                  t: t,
                  label: 'CURRENT\nFORTNIGHT',
                  selected: _periodPreset == _PeriodPreset.currentFortnight,
                  onTap: () =>
                      _selectFortnightPreset(_PeriodPreset.currentFortnight),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildPeriodChip(
                  t: t,
                  label: 'LAST\nFORTNIGHT',
                  selected: _periodPreset == _PeriodPreset.lastFortnight,
                  onTap: () =>
                      _selectFortnightPreset(_PeriodPreset.lastFortnight),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildPeriodChip(
                  t: t,
                  label: 'CUSTOM',
                  selected: _periodPreset == _PeriodPreset.custom,
                  onTap: _pickCustomPeriod,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  readoutText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: hasRange ? t.text : t.muted,
                        letterSpacing: 0.5,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              if (hasRange) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => setState(() {
                    _periodPreset = null;
                    _selectedStartDate = null;
                    _selectedEndDate = null;
                  }),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    child: Text(
                      l10n.clearButton.toUpperCase(),
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.error,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              Container(width: 8, height: 8, color: hasRange ? t.lime : t.muted),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodChip({
    required TerminalThemeContext t,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final fill = selected ? t.lime : t.card;
    final fg = selected ? terminalInkOn(fill) : t.text;
    final border = selected ? t.lime : t.line;

    return Material(
      color: fill,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 44,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(border: Border.all(color: border, width: 1)),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10,
              weight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.4,
              height: 1.15,
            ),
          ),
        ),
      ),
    );
  }

  /// Section 3 (Stitch2): 3-tile KPI telemetry strip from live state.
  Widget _buildKpiTelemetryStrip(
    TerminalThemeContext t,
    AutomaticInvoiceState state,
  ) {
    final String col1Label;
    final String col1Val;
    if (widget.invoiceType == 'client') {
      col1Label = 'MODE';
      col1Val = 'CLT';
    } else {
      col1Label = 'EMPLOYEES';
      col1Val = state.totalEmployees > 0
          ? '${state.totalEmployees}'
          : (_useSelectedEmployees ? '${_selectedEmployeeEmails.length}' : 'ALL');
    }

    final String col2Label;
    final String col2Val;
    if (widget.invoiceType == 'employee') {
      col2Label = 'MODE';
      col2Val = 'EMP';
    } else {
      col2Label = 'CLIENTS';
      col2Val = state.totalClients > 0
          ? '${state.totalClients}'
          : (_useSelectedClients ? '${_selectedClientEmails.length}' : 'ALL');
    }

    final String col3Label;
    final String col3Val;
    final Color col3Color;
    if (state.isLoading) {
      col3Label = 'PROGRESS';
      col3Val = '${(state.progress * 100).round()}%';
      col3Color = t.lime;
    } else if (state.isCompleted) {
      col3Label = 'PDFS READY';
      col3Val = '${state.generatedPdfPaths.length}';
      col3Color = t.lime;
    } else {
      col3Label = _applyTax ? 'TAX RATE' : 'TAX';
      col3Val = _applyTax ? '${(_taxRate * 100).toStringAsFixed(0)}%' : 'OFF';
      col3Color = _applyTax ? t.lime : t.muted;
    }

    return Row(
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: col1Label,
            value: col1Val,
            accent: t.line,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: col2Label,
            value: col2Val,
            accent: t.line,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: col3Label,
            value: col3Val,
            accent: t.lime,
            valueColor: col3Color,
          ),
        ),
      ],
    );
  }

  /// Section 4 (Stitch2): Sharp divided toggle rows with BauhausSwitch.
  Widget _buildToggleMatrixPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        children: [
          _buildToggleRow(
            t: t,
            title: l10n.includeExpensesOption,
            subtitle: l10n.includeExpensesOptionDesc,
            value: _includeExpenses,
            onChanged: (v) => setState(() => _includeExpenses = v),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildToggleRow(
            t: t,
            title: l10n.applyTaxOption,
            subtitle: l10n.applyTaxOptionDesc,
            value: _applyTax,
            onChanged: (v) => setState(() => _applyTax = v),
          ),
          if (_applyTax) ...[
            Divider(color: t.line, height: 1, thickness: 1),
            _buildTaxRateStrip(t, l10n),
          ],
          Divider(color: t.line, height: 1, thickness: 1),
          _buildToggleRow(
            t: t,
            title: 'Enforce Unregistered-Provider Policy',
            subtitle:
                'Block supports unregistered providers cannot invoice and clamp modifier categories to the unregistered maximum',
            value: _enforceRegistrationPolicy,
            onChanged: (v) => setState(() => _enforceRegistrationPolicy = v),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildToggleRow(
            t: t,
            title: l10n.validatePricesOption,
            subtitle: l10n.validatePricesOptionDesc,
            value: _validatePrices,
            onChanged: (v) => setState(() => _validatePrices = v),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildToggleRow(
            t: t,
            title: l10n.allowPriceCapOverrideOption,
            subtitle: l10n.allowPriceCapOverrideOptionDesc,
            value: _allowPriceCapOverride,
            accentWarning: _allowPriceCapOverride,
            onChanged: (v) => setState(() => _allowPriceCapOverride = v),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          _buildToggleRow(
            t: t,
            title: l10n.detailedPricingInfoOption,
            subtitle: l10n.detailedPricingInfoOptionDesc,
            value: _includeDetailedPricingInfo,
            onChanged: (v) => setState(() => _includeDetailedPricingInfo = v),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleRow({
    required TerminalThemeContext t,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool accentWarning = false,
  }) {
    final rowBg = accentWarning
        ? t.orange.withValues(alpha: t.isLight ? 0.08 : 0.1)
        : Colors.transparent;

    return InkWell(
      onTap: () => onChanged(!value),
      child: Container(
        color: rowBg,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.toUpperCase(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 13,
                      weight: FontWeight.w800,
                      color: accentWarning ? t.orange : t.text,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w500,
                      color: t.muted,
                      height: 1.3,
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
              semanticLabel: title,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaxRateStrip(TerminalThemeContext t, AppLocalizations l10n) {
    final badgeFill = t.primaryContainer;
    final badgeInk = t.onPrimaryContainer;

    return Container(
      color: t.card,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.taxRateLabel.toUpperCase(),
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeFill,
                  border: Border.all(color: t.lime, width: 1),
                ),
                child: Text(
                  '${(_taxRate * 100).toStringAsFixed(1)}%',
                  style: t
                      .mono(
                        size: 11.5,
                        weight: FontWeight.w800,
                        color: badgeInk,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: t.lime,
              inactiveTrackColor: t.line,
              thumbColor: t.lime,
              overlayColor: t.lime.withValues(alpha: 0.14),
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              value: _taxRate,
              min: 0.0,
              max: 0.2,
              divisions: 20,
              onChanged: (value) => setState(() => _taxRate = value),
            ),
          ),
        ],
      ),
    );
  }

  /// Section 01: Employees & Clients batch scope selector.
  Widget _buildScopeSection(TerminalThemeContext t, AppLocalizations l10n) {
    final showEmployees = widget.invoiceType != 'client';
    final showClients = widget.invoiceType != 'employee';

    if (!showEmployees && !showClients) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '01 // RUN SCOPE',
          trailing: showEmployees && showClients ? 'EMP + CLT' : (showEmployees ? 'EMPLOYEES' : 'CLIENTS'),
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        if (showEmployees) ...[
          _buildScopePanel(
            t: t,
            title: l10n.employeesTitle,
            allLabel: l10n.allEmployeesOption,
            selectLabel: l10n.selectEmployeesOption,
            useSelected: _useSelectedEmployees,
            onSelectAll: () => setState(() => _useSelectedEmployees = false),
            onSelectSpecific: () async {
              setState(() => _useSelectedEmployees = true);
              await _openEmployeeSelectionSheet();
            },
            summaryText: _selectedEmployeeEmails.isEmpty
                ? l10n.noEmployeesSelectedText
                : l10n.employeesSelectedCount(
                    _selectedEmployeeEmails.length.toString(),
                  ),
            chooseLabel: l10n.chooseEmployeesButton,
            onChoose: _openEmployeeSelectionSheet,
          ),
          if (showClients) const SizedBox(height: 10),
        ],
        if (showClients)
          _buildScopePanel(
            t: t,
            title: 'Clients',
            allLabel: 'All Clients',
            selectLabel: 'Select Clients',
            useSelected: _useSelectedClients,
            onSelectAll: () => setState(() => _useSelectedClients = false),
            onSelectSpecific: () async {
              setState(() => _useSelectedClients = true);
              await _openClientSelectionSheet();
            },
            summaryText: _selectedClientEmails.isEmpty
                ? 'No clients selected'
                : '${_selectedClientEmails.length} client(s) selected',
            chooseLabel: 'Choose Clients',
            onChoose: _openClientSelectionSheet,
          ),
      ],
    );
  }

  Widget _buildScopePanel({
    required TerminalThemeContext t,
    required String title,
    required String allLabel,
    required String selectLabel,
    required bool useSelected,
    required VoidCallback onSelectAll,
    required VoidCallback onSelectSpecific,
    required String summaryText,
    required String chooseLabel,
    required VoidCallback onChoose,
  }) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      stripeColor: useSelected ? t.lime : t.line,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: t.display(
                    size: 13,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              TerminalStatusChip(
                label: useSelected ? 'FILTERED' : 'ALL',
                color: useSelected ? t.lime : t.muted,
                showLed: useSelected,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TerminalFilterBar(
            labels: [allLabel, selectLabel],
            selectedIndex: useSelected ? 1 : 0,
            onSelected: (index) {
              if (index == 0) {
                onSelectAll();
              } else {
                onSelectSpecific();
              }
            },
          ),
          if (useSelected) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      summaryText.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: t.text,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TerminalActionButton(
                    label: chooseLabel,
                    onPressed: onChoose,
                    icon: Icons.edit,
                    outlined: true,
                    expand: false,
                    height: 34,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressSection(
    TerminalThemeContext t,
    AutomaticInvoiceState state,
    AppLocalizations l10n,
  ) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.lime,
      borderWidth: 1.5,
      stripeColor: t.lime,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: t.lime),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.generatingInvoicesTitle.toUpperCase(),
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Text(
                '${(state.progress * 100).toStringAsFixed(0)}%',
                style: t
                    .mono(size: 14, weight: FontWeight.w800, color: t.lime)
                    .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TerminalProgressBar(value: state.progress, color: t.lime, height: 8),
          const SizedBox(height: 8),
          Text(
            state.currentStep.toUpperCase(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10,
              weight: FontWeight.w600,
              color: t.muted,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorSection(
    TerminalThemeContext t,
    AutomaticInvoiceState state,
    AppLocalizations l10n,
  ) {
    final isWarning = _isInvoiceWarningState(state.errorMessage);
    final accent = isWarning ? t.orange : t.error;
    final title = isWarning
        ? 'SETUP REQUIRED'
        : l10n.generationFailedTitle.toUpperCase();

    return TerminalPanel(
      color: accent.withValues(alpha: t.isLight ? 0.08 : 0.12),
      borderColor: accent,
      borderWidth: 1.5,
      stripeColor: accent,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: isWarning ? 'WARN' : 'ERROR',
                color: accent,
                filled: true,
                showLed: true,
                fontSize: 9,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: accent,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            state.errorMessage,
            style: t.mono(
              size: 11,
              weight: FontWeight.w600,
              color: t.text,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          TerminalActionButton(
            label: l10n.tryAgainButton,
            onPressed: _resetGeneration,
            icon: Icons.refresh,
            outlined: true,
            borderColor: accent,
            foreground: accent,
            height: 40,
          ),
        ],
      ),
    );
  }

  Widget _buildResultsSection(
    TerminalThemeContext t,
    AutomaticInvoiceState state,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '02 // ${l10n.generationCompleteTitle}',
          trailing: '${state.generatedPdfPaths.length} PDFS',
          subtitle: l10n.generationCompleteDesc,
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TerminalKpiTile(
                label: l10n.totalEmployeesStat,
                value: '${state.totalEmployees}',
                accent: t.lime,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TerminalKpiTile(
                label: l10n.totalClientsStat,
                value: '${state.totalClients}',
                accent: t.lime,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TerminalKpiTile(
                label: l10n.validPairsStat,
                value: '${state.validPairs}',
                accent: t.cobalt,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: TerminalKpiTile(
                label: l10n.generatedInvoicesStat,
                value: '${state.generatedPdfPaths.length}',
                accent: t.lime,
                valueColor: t.lime,
              ),
            ),
          ],
        ),
        if (state.skippedEmployees.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildSkippedEmployeesNotice(t, state.skippedEmployees),
        ],
        if (state.generatedPdfPaths.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildGeneratedPdfsSection(t, state, l10n),
        ],
        const SizedBox(height: 12),
        TerminalActionButton(
          label: l10n.generateAgainButton,
          onPressed: _resetGeneration,
          icon: Icons.refresh_rounded,
          outlined: true,
        ),
      ],
    );
  }

  Widget _buildSkippedEmployeesNotice(
    TerminalThemeContext t,
    List<Map<String, String>> skipped,
  ) {
    return TerminalPanel(
      color: t.orange.withValues(alpha: t.isLight ? 0.08 : 0.12),
      borderColor: t.orange,
      borderWidth: 1,
      stripeColor: t.orange,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: 'SKIPPED',
                color: t.orange,
                filled: true,
                fontSize: 9,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${skipped.length} EMPLOYEE${skipped.length == 1 ? '' : 'S'} SKIPPED',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...skipped.take(10).map((item) {
            final name = _safePersonName(item['name'], fallback: 'Employee');
            final reason = item['reason'] ?? 'skipped';
            return Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                '• $name: $reason',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.35,
                ),
              ),
            );
          }),
          if (skipped.length > 10)
            Text(
              '…and ${skipped.length - 10} more',
              style: t.mono(size: 10, weight: FontWeight.w600, color: t.muted),
            ),
        ],
      ),
    );
  }

  /// Section 5 (Stitch2): Client run preview / generated PDF cards.
  Widget _buildGeneratedPdfsSection(
    TerminalThemeContext t,
    AutomaticInvoiceState state,
    AppLocalizations l10n,
  ) {
    final paths = state.generatedPdfPaths;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: l10n.generatedInvoicesTitle,
          trailing: l10n.invoicesReadyCount(paths.length),
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        ...paths.asMap().entries.map((entry) {
          final index = entry.key;
          final pdfPath = entry.value;
          final fileName = pdfPath.split('/').last;
          final invoiceData = index < state.invoices.length
              ? state.invoices[index]
              : const <String, dynamic>{};
          final rawPartyName =
              invoiceData['clientName']?.toString() ??
              invoiceData['employeeName']?.toString();
          final displayTitle = _safePersonName(rawPartyName, fallback: fileName);
          final totalNum = (invoiceData['totalAmount'] as num?) ??
              (invoiceData['total'] as num?);
          final isSending = _sendingPdfPaths.contains(pdfPath);

          return Padding(
            padding: EdgeInsets.only(
              bottom: index < paths.length - 1 ? 8 : 0,
            ),
            child: Material(
              color: t.card,
              child: InkWell(
                onTap: () => _viewPdf(pdfPath),
                child: TerminalPanel(
                  color: t.card,
                  borderColor: t.line,
                  stripeColor: t.lime,
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.display(
                                size: 14,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w500,
                                color: t.muted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                TerminalStatusChip(
                                  label: 'CAP OK',
                                  color: t.lime,
                                  showLed: true,
                                  fontSize: 8.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                ),
                                if (totalNum != null) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    '\$${totalNum.toStringAsFixed(2)}',
                                    style: t
                                        .mono(
                                          size: 11.5,
                                          weight: FontWeight.w800,
                                          color: t.text,
                                        )
                                        .copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildSquareIconAction(
                        t: t,
                        icon: Icons.visibility_rounded,
                        tooltip: l10n.viewPdfTooltip,
                        onPressed: () => _viewPdf(pdfPath),
                      ),
                      const SizedBox(width: 6),
                      _buildSquareIconAction(
                        t: t,
                        icon: Icons.send_rounded,
                        tooltip: l10n.sendInvoiceTooltip,
                        accent: t.lime,
                        isLoading: isSending,
                        onPressed: isSending ? null : () => _sendInvoices(pdfPath),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSquareIconAction({
    required TerminalThemeContext t,
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    Color? accent,
    bool isLoading = false,
  }) {
    final border = accent ?? t.line;
    final fg = accent ?? t.text;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: t.panel,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: border, width: 1),
            ),
            child: isLoading
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                  )
                : Icon(icon, size: 18, color: fg),
          ),
        ),
      ),
    );
  }

  /// Section 6 (Stitch2): Sticky Bottom CTA bar (no unconstrained Center).
  Widget _buildBottomBar(
    TerminalThemeContext t,
    AutomaticInvoiceState state,
    AppLocalizations l10n,
  ) {
    final isLoading = state.isLoading;
    final isCompleted = _hasAttemptedGeneration && state.isCompleted;
    final hasError = _hasAttemptedGeneration && state.errorMessage.isNotEmpty;

    final String label;
    final VoidCallback? onPressed;
    if (isLoading) {
      label = l10n.generatingInvoicesTitle;
      onPressed = null;
    } else if (isCompleted) {
      label = '${l10n.generateAgainButton} →';
      onPressed = _resetGeneration;
    } else if (hasError) {
      label = '${l10n.tryAgainButton} →';
      onPressed = _resetGeneration;
    } else {
      label = '${l10n.generateAllInvoicesButton} →';
      onPressed = _generateInvoices;
    }

    return TerminalBottomActionBar(
      child: TerminalActionButton(
        label: label,
        onPressed: onPressed,
        isLoading: isLoading,
        background: t.lime,
        foreground: terminalInkOn(t.lime),
        height: 48,
      ),
    );
  }

  bool _isInvoiceWarningState(String message) {
    final m = message.toLowerCase();
    return m.contains('no clients found') ||
        m.contains('no employees found') ||
        m.contains('no valid employee-client relationships') ||
        m.contains('no selected employees');
  }

  Future<void> _generateInvoices() async {
    if (_organizationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.errorOrgIdNotFound),
        ),
      );
      return;
    }

    // If using selected employees, ensure at least one is chosen
    if (widget.invoiceType != 'client' &&
        _useSelectedEmployees &&
        _selectedEmployeeEmails.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.errorSelectAtLeastOneEmployee,
          ),
        ),
      );
      return;
    }

    // If using selected clients, ensure at least one is chosen
    if (widget.invoiceType != 'employee' &&
        _useSelectedClients &&
        _selectedClientEmails.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one client to include.'),
        ),
      );
      return;
    }

    // Validate tax settings: allow 0% tax, only block negatives
    if (_applyTax && (_taxRate < 0.0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.errorNegativeTaxRate),
        ),
      );
      return;
    }

    // Validate date range when both dates are provided
    if (_selectedStartDate != null && _selectedEndDate != null) {
      if (_selectedEndDate!.isBefore(_selectedStartDate!)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.errorInvalidDateRange),
          ),
        );
        return;
      }
    }

    final viewModel = ref.read(automaticInvoiceViewModelProvider.notifier);

    setState(() {
      _hasAttemptedGeneration = true;
    });

    Future<List<String>> runGeneration({
      bool allowBlocked = false,
      String? reason,
    }) {
      return viewModel.generateAutomaticInvoices(
        context,
        organizationId: _organizationId!,
        validatePrices: _validatePrices,
        allowPriceCapOverride: _allowPriceCapOverride,
        includeDetailedPricingInfo: _includeDetailedPricingInfo,
        applyTax: _applyTax,
        taxRate: _taxRate,
        includeExpenses: _includeExpenses,
        selectedEmployeeEmails: _useSelectedEmployees
            ? _selectedEmployeeEmails.toList()
            : null,
        selectedClientEmails: _useSelectedClients
            ? _selectedClientEmails.toList()
            : null,
        startDate: _selectedStartDate,
        endDate: _selectedEndDate,
        invoiceType: widget.invoiceType,
        allowBlockedItems: allowBlocked,
        blockedOverrideReason: reason,
      );
    }

    var generatedPaths = await runGeneration(
      allowBlocked: !_enforceRegistrationPolicy,
    );

    // Registration policy: report clamped quotes and blocked-category
    // exclusions; offer the documented include-anyway override.
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final notes = ref.read(enhancedInvoiceServiceProvider).registrationNotes;
    final clamped = notes.where((n) => n['clamped'] == true).toList();
    final blocked = notes.where((n) => n['blocked'] == true).toList();
    if (clamped.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.invoiceRegClampedNote(clamped.length)),
          backgroundColor: TerminalTheme.warningFor(context),
        ),
      );
    }
    if (blocked.isNotEmpty && mounted) {
      final reason = await promptBlockedInclusion(context, blocked);
      if (reason != null && mounted) {
        generatedPaths = await runGeneration(
          allowBlocked: true,
          reason: reason,
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.invoiceRegBlockedExcluded(blocked.length)),
            backgroundColor: TerminalTheme.warningFor(context),
          ),
        );
      }
    }
    if (!mounted) return;
    if (generatedPaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.noInvoicesGenerated),
          backgroundColor: TerminalTheme.warningFor(context),
        ),
      );
    }
  }

  /// Opens a sharp terminal bottom sheet to quickly pick employees to include.
  Future<void> _openEmployeeSelectionSheet() async {
    if (_organizationId == null) return;

    final provider = employeeSelectionViewModelProvider(_organizationId!);
    final vm = ref.read(provider.notifier);
    final state = ref.read(provider);
    if (state.employees.isEmpty && !state.isLoading) {
      await vm.fetchEmployees();
    }

    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: TerminalTheme.forContext(context).panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final t = TerminalTheme.forContext(context);
            final l10n = AppLocalizations.of(context)!;
            final s = ref.watch(provider);

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.82,
              ),
              decoration: BoxDecoration(
                color: t.panel,
                border: Border(
                  top: BorderSide(color: t.lime, width: 2),
                ),
              ),
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                top: 14,
                bottom: 14 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(width: 4, height: 18, color: t.lime),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.selectEmployeesModalTitle.toUpperCase(),
                          style: t.display(
                            size: 15,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: t.text, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(color: t.line, height: 1, thickness: 1),
                  const SizedBox(height: 10),
                  if (s.isLoading && s.employees.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: t.lime),
                    )
                  else if (s.employees.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.noEmployeesFound,
                        style: t.mono(size: 12, color: t.muted),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: s.employees.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final emp = s.employees[index];
                          final isChecked =
                              emp.isSelected ||
                              _selectedEmployeeEmails.contains(emp.email);
                          final displayName = _safePersonName(
                            emp.name,
                            fallback: 'Employee',
                          );
                          return InkWell(
                            onTap: () {
                              ref
                                  .read(provider.notifier)
                                  .toggleEmployeeSelection(emp.id);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isChecked ? t.primaryContainer : t.card,
                                border: Border.all(
                                  color: isChecked ? t.lime : t.line,
                                  width: isChecked ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  BauhausCheckbox(
                                    value: isChecked,
                                    activeColor: t.lime,
                                    checkColor: terminalInkOn(t.lime),
                                    onChanged: (_) {
                                      ref
                                          .read(provider.notifier)
                                          .toggleEmployeeSelection(emp.id);
                                    },
                                  ),
                                  const SizedBox(width: 6),
                                  TerminalMonogramTile(
                                    name: displayName,
                                    accent: isChecked
                                        ? t.onPrimaryContainer
                                        : t.muted,
                                    size: 34,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: t.display(
                                            size: 13.5,
                                            weight: FontWeight.w700,
                                            color: isChecked
                                                ? t.onPrimaryContainer
                                                : t.text,
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          isChecked ? 'INCLUDED' : 'STAFF',
                                          style: t.mono(
                                            size: 9.5,
                                            weight: FontWeight.w600,
                                            color: isChecked
                                                ? t.onPrimaryContainer
                                                      .withValues(alpha: 0.8)
                                                : t.muted,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  TerminalActionButton(
                    label: l10n.confirmSelectionButton,
                    icon: Icons.check,
                    onPressed: () {
                      final picked = ref
                          .read(provider)
                          .employees
                          .where((e) => e.isSelected)
                          .map((e) => e.email)
                          .where((e) => e.isNotEmpty)
                          .toSet();
                      setState(() {
                        _selectedEmployeeEmails
                          ..clear()
                          ..addAll(picked);
                      });
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Opens a sharp terminal bottom sheet to quickly pick clients to include.
  Future<void> _openClientSelectionSheet() async {
    if (_organizationId == null) return;

    List<Map<String, dynamic>> clientsData = [];
    bool isLoading = true;
    String error = '';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: TerminalTheme.forContext(context).panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final t = TerminalTheme.forContext(context);
            final l10n = AppLocalizations.of(context)!;

            if (isLoading && clientsData.isEmpty && error.isEmpty) {
              final api = ref.read(app_providers.apiMethodProvider);
              api
                  .getClientsByOrganizationId(_organizationId!)
                  .then((clients) {
                    if (mounted) {
                      setModalState(() {
                        clientsData = clients;
                        isLoading = false;
                      });
                    }
                  })
                  .catchError((e) {
                    if (mounted) {
                      setModalState(() {
                        error = 'Failed to load clients: $e';
                        isLoading = false;
                      });
                    }
                  });
            }

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.82,
              ),
              decoration: BoxDecoration(
                color: t.panel,
                border: Border(top: BorderSide(color: t.lime, width: 2)),
              ),
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                top: 14,
                bottom: 14 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(width: 4, height: 18, color: t.lime),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'SELECT CLIENTS',
                          style: t.display(
                            size: 15,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: t.text, size: 20),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Divider(color: t.line, height: 1, thickness: 1),
                  const SizedBox(height: 10),
                  if (isLoading)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: CircularProgressIndicator(color: t.lime),
                    )
                  else if (error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: TerminalNoticeBanner(message: error, isError: true),
                    )
                  else if (clientsData.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No clients found in this organization.',
                        style: t.mono(size: 12, color: t.muted),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: clientsData.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final client = clientsData[index];
                          final clientEmail =
                              client['clientEmail']?.toString() ?? '';
                          if (clientEmail.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          final rawFirstLast =
                              '${client['clientFirstName'] ?? ''} ${client['clientLastName'] ?? ''}'
                                  .trim();
                          final rawName =
                              client['clientName']?.toString() ??
                              (rawFirstLast.isNotEmpty ? rawFirstLast : null);
                          final displayName = _safePersonName(
                            rawName,
                            fallback: 'Participant',
                          );
                          final isChecked = _selectedClientEmails.contains(
                            clientEmail,
                          );

                          void toggle() {
                            setModalState(() {
                              if (isChecked) {
                                _selectedClientEmails.remove(clientEmail);
                              } else {
                                _selectedClientEmails.add(clientEmail);
                              }
                            });
                            setState(() {});
                          }

                          return InkWell(
                            onTap: toggle,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isChecked ? t.primaryContainer : t.card,
                                border: Border.all(
                                  color: isChecked ? t.lime : t.line,
                                  width: isChecked ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  BauhausCheckbox(
                                    value: isChecked,
                                    activeColor: t.lime,
                                    checkColor: terminalInkOn(t.lime),
                                    onChanged: (_) => toggle(),
                                  ),
                                  const SizedBox(width: 6),
                                  TerminalMonogramTile(
                                    name: displayName,
                                    accent: isChecked
                                        ? t.onPrimaryContainer
                                        : t.muted,
                                    size: 34,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: t.display(
                                            size: 13.5,
                                            weight: FontWeight.w700,
                                            color: isChecked
                                                ? t.onPrimaryContainer
                                                : t.text,
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          isChecked
                                              ? 'INCLUDED'
                                              : 'NDIS PARTICIPANT',
                                          style: t.mono(
                                            size: 9.5,
                                            weight: FontWeight.w600,
                                            color: isChecked
                                                ? t.onPrimaryContainer
                                                      .withValues(alpha: 0.8)
                                                : t.muted,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  TerminalActionButton(
                    label: l10n.confirmSelectionButton,
                    icon: Icons.check,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _resetGeneration() {
    final viewModel = ref.read(automaticInvoiceViewModelProvider.notifier);
    viewModel.reset();
    if (mounted) {
      setState(() {
        _hasAttemptedGeneration = false;
      });
    }
  }

  Future<void> _viewPdf(String pdfPath) async {
    if (File(pdfPath).existsSync()) {
      try {
        final state = ref.read(automaticInvoiceViewModelProvider);
        List<String> receiptUrls = [];

        final index = state.generatedPdfPaths.indexOf(pdfPath);
        if (index != -1 && index < state.invoices.length) {
          final invoiceData = state.invoices[index];

          try {
            final expenses = invoiceData['expenses'] as List<dynamic>?;
            if (expenses != null) {
              for (var expense in expenses) {
                if (expense is Map<String, dynamic>) {
                  final receiptFiles = expense['receiptFiles'] as List?;
                  final receiptPhotos = expense['receiptPhotos'] as List?;
                  final receiptUrl = expense['receiptUrl'] as String?;

                  String? resolveToDownloadUrl(String value) {
                    final resolved = AppConfig.resolveResourceUrl(value);
                    if (!(resolved.startsWith('http://') ||
                        resolved.startsWith('https://'))) {
                      return null;
                    }
                    try {
                      if (AppConfig.isPrivateR2StorageUrl(resolved)) {
                        return AppConfig.buildFilesProxyUrl(resolved);
                      }
                      return AppConfig.buildFilesDownloadUrl(resolved);
                    } catch (e) {
                      debugPrint(
                        'Error building receipt download URL in _viewPdf: $e',
                      );
                      return resolved;
                    }
                  }

                  if (receiptFiles != null) {
                    for (var file in receiptFiles) {
                      if (file is String && file.trim().isNotEmpty) {
                        final fullUrl = resolveToDownloadUrl(file.trim());
                        if (fullUrl != null) receiptUrls.add(fullUrl);
                      }
                    }
                  }

                  if (receiptPhotos != null) {
                    for (var photo in receiptPhotos) {
                      if (photo is String && photo.trim().isNotEmpty) {
                        final fullUrl = resolveToDownloadUrl(photo.trim());
                        if (fullUrl != null) receiptUrls.add(fullUrl);
                      }
                    }
                  }

                  if (receiptUrl != null && receiptUrl.trim().isNotEmpty) {
                    final fullUrl = resolveToDownloadUrl(receiptUrl.trim());
                    if (fullUrl != null) receiptUrls.add(fullUrl);
                  }
                }
              }
            }
          } catch (e) {
            debugPrint('Error extracting receipts in _viewPdf: $e');
          }
        }

        receiptUrls = receiptUrls.toSet().toList();

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                PdfViewPage(pdfPath: pdfPath, receiptUrls: receiptUrls),
          ),
        );
      } catch (e) {
        debugPrint('Error viewing PDF: $e');
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PdfViewPage(pdfPath: pdfPath),
            ),
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.errorPdfFileNotFound),
        ),
      );
    }
  }

  Future<void> _sendInvoices(String pdfPath) async {
    if (_sendingPdfPaths.contains(pdfPath)) return;
    final l10n = AppLocalizations.of(context)!;
    final state = ref.read(automaticInvoiceViewModelProvider);
    final index = state.generatedPdfPaths.indexOf(pdfPath);
    final invoiceData = index >= 0 && index < state.invoices.length
        ? state.invoices[index]
        : const <String, dynamic>{};
    final invoiceNumber = (invoiceData['invoiceNumber'] ?? '').toString();
    final clientName = (invoiceData['clientName'] ?? '').toString();
    final userEmail = widget.email ?? '';
    final billTo = invoiceData['billTo'] is Map
        ? Map<String, dynamic>.from(invoiceData['billTo'] as Map)
        : const <String, dynamic>{};
    final recipientEmail =
        (billTo['email'] ??
                invoiceData['clientEmail'] ??
                invoiceData['employeeEmail'] ??
                userEmail)
            .toString()
            .trim();

    setState(() => _sendingPdfPaths.add(pdfPath));
    try {
      final service = SendInvoiceService(
        apiMethod: ref.read(app_providers.apiMethodProvider),
      );
      final outcome = await service.sendInvoice(
        pdfPath: pdfPath,
        recipientEmail: recipientEmail.isNotEmpty ? recipientEmail : userEmail,
        userEmail: userEmail,
        invoiceNumber: invoiceNumber,
        clientName: clientName,
        documentId: invoiceData['invoiceId']?.toString(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            outcome.success
                ? l10n.invoicesSentSuccess
                : l10n.errorSendingInvoices(
                    outcome.error ?? l10n.invoicesSentError,
                  ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sendingPdfPaths.remove(pdfPath));
    }
  }
}
