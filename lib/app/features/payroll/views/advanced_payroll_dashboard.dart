import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/payroll/models/advanced_payroll_models.dart';
import 'package:carenest/app/features/payroll/viewmodels/advanced_payroll_viewmodel.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdvancedPayrollDashboard extends StatelessWidget {
  final String? organizationId;
  final String? userId;

  const AdvancedPayrollDashboard({super.key, this.organizationId, this.userId});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _AdvancedPayrollDashboardBody(
        organizationId: organizationId,
        userId: userId,
      ),
    );
  }
}

class _AdvancedPayrollDashboardBody extends ConsumerStatefulWidget {
  final String? organizationId;
  final String? userId;

  const _AdvancedPayrollDashboardBody({this.organizationId, this.userId});

  @override
  ConsumerState<_AdvancedPayrollDashboardBody> createState() =>
      _AdvancedPayrollDashboardState();
}

class _AdvancedPayrollDashboardState
    extends ConsumerState<_AdvancedPayrollDashboardBody> {
  late String _selectedPeriod;
  String? _loadedOrganizationId;
  String? _loadedPeriod;
  String? _activeOrganizationId;
  String? _resolvedUserId;
  bool _isBootstrapping = false;

  // Shift-based preview (F1.1): the employee whose real shifts are segmented.
  List<Map<String, dynamic>> _employees = const [];
  String? _selectedEmployeeEmail;

  static final RegExp _objectIdPattern = RegExp(r'^[a-fA-F0-9]{24}$');

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedPeriod = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeDashboard(force: true);
    });
  }

  String? _resolveOrganizationId() {
    final widgetOrg = widget.organizationId?.trim();
    if (widgetOrg != null && widgetOrg.isNotEmpty) {
      return widgetOrg;
    }

    final providerOrg = ref.read(app_providers.organizationIdProvider)?.trim();
    if (providerOrg != null && providerOrg.isNotEmpty) {
      return providerOrg;
    }

    return null;
  }

  Future<String?> _resolveUserId() async {
    final explicitUser = widget.userId?.trim();
    if (explicitUser != null && explicitUser.isNotEmpty) {
      return explicitUser;
    }

    final prefs = ref.read(app_providers.sharedPreferencesProvider);
    await prefs.init();

    final userId = prefs.getUserId()?.trim();
    if (userId != null && userId.isNotEmpty) {
      return userId;
    }

    final email = prefs.getUserEmail()?.trim();
    if (email != null && email.isNotEmpty) {
      return email;
    }

    return null;
  }

  Future<void> _initializeDashboard({bool force = false}) async {
    final orgId = _resolveOrganizationId();

    if (_isBootstrapping && !force) return;

    if (orgId == null || orgId.isEmpty) {
      if (mounted) {
        setState(() {
          _activeOrganizationId = null;
        });
      }
      return;
    }

    if (!force &&
        _loadedOrganizationId == orgId &&
        _loadedPeriod == _selectedPeriod) {
      return;
    }

    if (mounted) {
      setState(() {
        _activeOrganizationId = orgId;
      });
    }

    _isBootstrapping = true;

    try {
      _resolvedUserId = await _resolveUserId();
      await ref
          .read(advancedPayrollViewModelProvider.notifier)
          .getPayrollSummary(orgId, _selectedPeriod);
      await _loadEmployees(orgId);

      _loadedOrganizationId = orgId;
      _loadedPeriod = _selectedPeriod;
    } finally {
      _isBootstrapping = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _loadEmployees(String orgId) async {
    try {
      final api = ref.read(app_providers.apiMethodProvider);
      final response = await api.getOrganizationEmployees(orgId);
      final list = (response['employees'] as List?) ?? const [];
      final employees = list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((e) => (e['email']?.toString() ?? '').isNotEmpty)
          .toList();
      if (!mounted) return;
      setState(() {
        _employees = employees;
        if (_selectedEmployeeEmail == null && employees.isNotEmpty) {
          _selectedEmployeeEmail = employees.first['email']?.toString();
        }
      });
    } catch (_) {
      // Employee list is optional; the aggregate fallback still works.
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final providerOrgId = ref.watch(app_providers.organizationIdProvider);
    final desiredOrgId = (widget.organizationId?.trim().isNotEmpty ?? false)
        ? widget.organizationId!.trim()
        : providerOrgId?.trim();

    if (desiredOrgId != null &&
        desiredOrgId.isNotEmpty &&
        (_loadedOrganizationId != desiredOrgId ||
            _activeOrganizationId == null) &&
        !_isBootstrapping) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _initializeDashboard(force: true);
        }
      });
    }

    final state = ref.watch(advancedPayrollViewModelProvider);
    final summary = state.summary;
    final isLoading = (state.isLoading || _isBootstrapping) && summary == null;
    final error = _normalizeError(state.error);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'ADVANCED PAYROLL',
        subtitle: 'PAYROLL ENGINE // $_selectedPeriod',
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: t.onPrimary, size: 22),
            tooltip: 'Refresh',
            onPressed: () => _initializeDashboard(force: true),
          ),
        ],
      ),
      body: _activeOrganizationId == null
          ? _buildMissingOrganizationState(context)
          : isLoading
          ? _buildLoadingState(context)
          : RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: () => _initializeDashboard(force: true),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (error != null) ...[
                            TerminalNoticeBanner(
                              message: error,
                              isError: true,
                              label: 'ALERT',
                            ),
                            const SizedBox(height: 14),
                          ],
                          _buildRunControlPanel(context, summary),
                          const SizedBox(height: 16),
                          _buildSnapshotGrid(context, summary),
                          const SizedBox(height: 20),
                          TerminalSectionBar(
                            title: 'Cost Composition',
                            subtitle:
                                'Gross payroll split into net pay, tax, and super.',
                            accent: t.lime,
                          ),
                          const SizedBox(height: 10),
                          _buildCompositionTrack(context, summary),
                          const SizedBox(height: 20),
                          TerminalSectionBar(
                            title: 'Execution Actions',
                            subtitle:
                                'Run calculations, generate payslips, and export accounting payloads.',
                            accent: t.cobalt,
                          ),
                          const SizedBox(height: 10),
                          _buildActionDeck(context, state),
                          const SizedBox(height: 20),
                          if (state.calculation != null) ...[
                            TerminalSectionBar(
                              title: 'Latest Simulation',
                              subtitle:
                                  'Most recent payroll calculation response.',
                              accent: t.orange,
                            ),
                            const SizedBox(height: 10),
                            _buildLatestSimulation(context, state.calculation!),
                            const SizedBox(height: 20),
                          ],
                          TerminalSectionBar(
                            title: 'Employee Settlement Ledger',
                            trailing:
                                '${summary?.employees.length ?? 0} WORKERS',
                            subtitle:
                                'Per-employee gross to net conversion for $_selectedPeriod.',
                            accent: t.orange,
                          ),
                          const SizedBox(height: 10),
                          _buildEmployeeLedger(context, summary),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Center(
      child: TerminalPanel(
        borderColor: t.line,
        stripeColor: t.lime,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        margin: const EdgeInsets.all(24),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: t.lime),
            ),
            const SizedBox(width: 12),
            Text(
              'LOADING PAYROLL LEDGER...',
              style: t.mono(
                size: 11,
                weight: FontWeight.w700,
                color: t.text,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMissingOrganizationState(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          borderColor: t.line,
          stripeColor: t.orange,
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TerminalStatusChip(
                label: 'ORG REQUIRED',
                color: t.orange,
                filled: true,
                showLed: true,
              ),
              const SizedBox(height: 12),
              Text(
                'ORGANIZATION REQUIRED',
                style: t.display(
                  size: 17,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Payroll dashboard requires an organization context before loading payroll records.',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              TerminalActionButton(
                label: 'RETRY',
                icon: Icons.refresh_rounded,
                onPressed: () => _initializeDashboard(force: true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRunControlPanel(BuildContext context, PayrollSummary? summary) {
    final t = TerminalTheme.forContext(context);
    final synced = summary != null;

    return TerminalContextBanner(
      label: 'PAY RUN // $_selectedPeriod',
      title: 'NDIS SCHADS AWARD',
      subtitle: synced
          ? '${summary.totalEmployees} employee(s) active in current cycle.'
          : 'No payroll records yet for this period.',
      accent: t.lime,
      trailing: TerminalStatusChip(
        label: synced ? 'ACTIVE CYCLE' : 'NO RUN',
        color: synced ? t.lime : t.orange,
        filled: true,
        showLed: synced,
        fontSize: 9,
      ),
      footer: LayoutBuilder(
        builder: (context, constraints) {
          final periodBtn = TerminalActionButton(
            label: 'PERIOD: $_selectedPeriod',
            icon: Icons.edit_calendar_rounded,
            outlined: true,
            borderColor: t.line,
            foreground: t.text,
            height: 38,
            expand: false,
            onPressed: () => _showPeriodPicker(context),
          );
          final employeeBtn = TerminalActionButton(
            label: _selectedEmployeeEmail == null
                ? 'EMPLOYEE'
                : _employeeLabel(_selectedEmployeeEmail!),
            icon: Icons.person_search_rounded,
            outlined: true,
            borderColor: t.line,
            foreground: _employees.isEmpty ? t.muted : t.text,
            height: 38,
            expand: false,
            onPressed: _employees.isEmpty
                ? null
                : () => _showEmployeePicker(context),
          );
          final refreshBtn = TerminalActionButton(
            label: 'REFRESH',
            icon: Icons.refresh_rounded,
            outlined: true,
            borderColor: t.lime,
            foreground: t.lime,
            height: 38,
            expand: false,
            onPressed: () => _initializeDashboard(force: true),
          );

          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [periodBtn, employeeBtn, refreshBtn],
          );
        },
      ),
    );
  }

  Widget _buildSnapshotGrid(BuildContext context, PayrollSummary? summary) {
    final t = TerminalTheme.forContext(context);
    final employees = summary?.totalEmployees ?? 0;
    final gross = summary?.totalGrossPay ?? 0;
    final tax = summary?.totalTax ?? 0;
    final superAmount = summary?.totalSuper ?? 0;
    final net = summary?.totalNetPay ?? 0;

    final averageNet = employees > 0 ? net / employees : 0;
    final statutory = tax + superAmount;
    final netRatio = gross > 0 ? net / gross : 0.0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TerminalKpiTile(
                label: 'Gross',
                value: _formatCurrencyCompact(gross),
                accent: t.lime,
                valueColor: t.lime,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: 'Super',
                value: _formatCurrencyCompact(superAmount),
                accent: t.cobalt,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: 'Workers',
                value: employees.toString(),
                accent: t.text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TerminalKpiTile(
                label: 'Net Pay',
                value: _formatCurrencyCompact(net),
                detail: 'Take-home',
                accent: t.lime,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: 'Statutory',
                value: _formatCurrencyCompact(statutory),
                detail: 'Tax + super',
                accent: t.orange,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalKpiTile(
                label: 'Net Ratio',
                value: _formatPercent(netRatio),
                detail: 'Avg ${_formatCurrencyCompact(averageNet)}',
                accent: t.cobalt,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompositionTrack(BuildContext context, PayrollSummary? summary) {
    final t = TerminalTheme.forContext(context);
    final gross = summary?.totalGrossPay ?? 0;
    final net = summary?.totalNetPay ?? 0;
    final tax = summary?.totalTax ?? 0;
    final superAmount = summary?.totalSuper ?? 0;

    if (gross <= 0) {
      return TerminalPanel(
        borderColor: t.line,
        child: Text(
          'No gross payroll data available for this period.',
          style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
        ),
      );
    }

    final components = [
      _CostComponent(label: 'Net Pay', value: net, color: t.lime),
      _CostComponent(label: 'Tax', value: tax, color: t.orange),
      _CostComponent(label: 'Super', value: superAmount, color: t.cobalt),
    ];

    final total = components.fold<double>(0, (sum, item) => sum + item.value);

    return TerminalPanel(
      borderColor: t.line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'GROSS PAYROLL',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Text(
                _formatCurrency(gross),
                style: t
                    .mono(size: 16, weight: FontWeight.w800, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final barWidth = constraints.maxWidth;
              final segments = components.where((c) => c.value > 0).map((c) {
                final ratio = total > 0 ? c.value / total : 0.0;
                return _SegmentData(
                  label: c.label,
                  value: c.value,
                  color: c.color,
                  width: (barWidth * ratio).clamp(2.0, barWidth),
                );
              }).toList();

              return Container(
                height: 16,
                width: barWidth,
                decoration: BoxDecoration(
                  color: t.bg,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Row(
                  children: [
                    for (final segment in segments)
                      Expanded(
                        flex: (segment.value * 100).round().clamp(1, 1000000),
                        child: Container(color: segment.color),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final component in components)
                TerminalStatusChip(
                  label:
                      '${component.label} ${_formatCurrencyCompact(component.value)} (${_formatPercent(gross > 0 ? component.value / gross : 0)})',
                  color: component.color,
                  showLed: true,
                  fontSize: 9.5,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionDeck(BuildContext context, AdvancedPayrollState state) {
    final t = TerminalTheme.forContext(context);
    final actions = [
      _ActionTileData(
        title: 'Run Payroll Calculation',
        detail:
            'Executes award, penalty, allowance, and tax/super simulation for $_selectedPeriod.',
        buttonLabel: state.isLoading ? 'RUNNING...' : 'RUN CALCULATION',
        icon: Icons.calculate_rounded,
        accent: t.lime,
        onPressed: state.isLoading ? null : _calculatePayroll,
      ),
      _ActionTileData(
        title: 'Generate Payslips',
        detail:
            'Creates finalized payslips for employees included in this payroll period.',
        buttonLabel: state.isLoading ? 'GENERATING...' : 'GENERATE PAYSLIPS',
        icon: Icons.receipt_long_rounded,
        accent: t.cobalt,
        onPressed: state.isLoading ? null : _generatePayslips,
      ),
      _ActionTileData(
        title: 'Export Accounting Payload',
        detail:
            'Exports payroll summary to Xero accounting format for external processing.',
        buttonLabel: state.isExporting ? 'EXPORTING...' : 'EXPORT PAYROLL',
        icon: Icons.upload_file_rounded,
        accent: t.orange,
        onPressed: state.isExporting ? null : _exportPayroll,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 560
            ? 2
            : 1;
        const spacing = 10.0;
        final cardWidth =
            (constraints.maxWidth - (columns - 1) * spacing) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final action in actions)
              SizedBox(
                width: cardWidth,
                child: _buildActionTile(context, action),
              ),
          ],
        );
      },
    );
  }

  Widget _buildActionTile(BuildContext context, _ActionTileData action) {
    final t = TerminalTheme.forContext(context);

    return TerminalPanel(
      borderColor: t.line,
      stripeColor: action.accent,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: action.accent.withValues(
                    alpha: t.isLight ? 0.14 : 0.16,
                  ),
                  border: Border.all(color: action.accent, width: 1),
                ),
                child: Icon(action.icon, color: action.accent, size: 18),
              ),
              const Spacer(),
              Icon(Icons.north_east_rounded, color: t.muted, size: 16),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            action.title.toUpperCase(),
            style: t.display(
              size: 14,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            action.detail,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          TerminalActionButton(
            label: action.buttonLabel,
            icon: action.icon,
            background: action.accent,
            foreground: terminalInkOn(action.accent),
            height: 40,
            onPressed: action.onPressed,
          ),
        ],
      ),
    );
  }

  Widget _buildLatestSimulation(
    BuildContext context,
    PayrollCalculation calculation,
  ) {
    final t = TerminalTheme.forContext(context);
    final displayName = _safeCalculationUserLabel(calculation.userId);

    return TerminalPanel(
      borderColor: t.line,
      stripeColor: t.orange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalMonogramTile(
                name: displayName,
                accent: t.orange,
                size: 36,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    Text(
                      'PERIOD // ${calculation.period}',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w600,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              ),
              TerminalStatusChip(
                label: 'SIMULATION',
                color: t.orange,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TerminalStatusChip(
                label: 'GROSS ${_formatCurrencyCompact(calculation.grossPay)}',
                color: t.lime,
                fontSize: 9.5,
              ),
              TerminalStatusChip(
                label: 'NET ${_formatCurrencyCompact(calculation.netPay)}',
                color: t.lime,
                filled: true,
                fontSize: 9.5,
              ),
              TerminalStatusChip(
                label:
                    'TAX ${_formatCurrencyCompact(calculation.taxAndSuper.tax)}',
                color: t.orange,
                fontSize: 9.5,
              ),
              TerminalStatusChip(
                label:
                    'SUPER ${_formatCurrencyCompact(calculation.taxAndSuper.superAmount)}',
                color: t.cobalt,
                fontSize: 9.5,
              ),
            ],
          ),
          if (calculation.hoursBreakdown != null) ...[
            const SizedBox(height: 12),
            Divider(color: t.line, height: 1),
            const SizedBox(height: 10),
            Text(
              'HOURS BREAKDOWN',
              style: t.mono(
                size: 10,
                weight: FontWeight.w800,
                color: t.muted,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _buildHoursBreakdownChips(
                context,
                calculation.hoursBreakdown!,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildHoursBreakdownChips(
    BuildContext context,
    PayrollHoursBreakdown h,
  ) {
    final t = TerminalTheme.forContext(context);
    final rows = <(String, double)>[
      ('Base', h.baseHours),
      ('Afternoon', h.afternoonShiftHours),
      ('Night', h.nightShiftHours),
      ('Saturday', h.saturdayHours),
      ('Sunday', h.sundayHours),
      ('Public holiday', h.publicHolidayHours),
      ('OT (first 2h)', h.overtimeFirst2h),
      ('OT (after 2h)', h.overtimeAfter2h),
    ];
    return rows
        .where((r) => r.$2 > 0)
        .map(
          (r) => TerminalStatusChip(
            label: '${r.$1}: ${r.$2.toStringAsFixed(2)}h',
            color: t.cobalt,
            fontSize: 9.5,
          ),
        )
        .toList();
  }

  Widget _buildEmployeeLedger(BuildContext context, PayrollSummary? summary) {
    final t = TerminalTheme.forContext(context);

    if (summary == null || summary.employees.isEmpty) {
      return TerminalPanel(
        borderColor: t.line,
        child: Text(
          'No employee payroll records found for $_selectedPeriod.',
          style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
        ),
      );
    }

    final employees = summary.employees.toList()
      ..sort((a, b) => b.netPay.compareTo(a.netPay));

    return TerminalPanel(
      borderColor: t.line,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < employees.length; i++) ...[
            Padding(
              padding: const EdgeInsets.all(12),
              child: _buildEmployeeRow(context, i + 1, employees[i]),
            ),
            if (i < employees.length - 1) Divider(color: t.line, height: 1),
          ],
        ],
      ),
    );
  }

  Widget _buildEmployeeRow(
    BuildContext context,
    int rank,
    EmployeePayrollSummary employee,
  ) {
    final t = TerminalTheme.forContext(context);
    final conversion = employee.grossPay > 0
        ? employee.netPay / employee.grossPay
        : 0.0;
    final safeName = _sanitizePersonName(employee.userName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.bg,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Text(
                rank.toString().padLeft(2, '0'),
                style: t.mono(size: 10, weight: FontWeight.w800, color: t.lime),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    safeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 14,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'GROSS ${_formatCurrency(employee.grossPay)} · NET ${_formatCurrency(employee.netPay)}',
                    style: t
                        .mono(size: 10, weight: FontWeight.w600, color: t.muted)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TerminalStatusChip(
              label: _formatPercent(conversion),
              color: t.lime,
              fontSize: 9.5,
            ),
          ],
        ),
        const SizedBox(height: 8),
        TerminalProgressBar(value: conversion, color: t.lime, height: 6),
      ],
    );
  }

  String _sanitizePersonName(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return 'Employee';
    if (trimmed.contains('@')) return 'Employee';
    if (_objectIdPattern.hasMatch(trimmed)) return 'Employee';
    return trimmed;
  }

  String _safeCalculationUserLabel(String rawUserId) {
    final matched = _employeeLabel(rawUserId);
    if (matched != 'Employee') return matched;
    return _sanitizePersonName(rawUserId);
  }

  String _employeeLabel(String email) {
    final match = _employees.firstWhere(
      (e) => e['email']?.toString() == email,
      orElse: () => const {},
    );
    final name = [match['firstName'], match['lastName']]
        .where((v) => v != null && v.toString().trim().isNotEmpty)
        .join(' ')
        .trim();
    return name.isEmpty ? 'Employee' : name;
  }

  Future<void> _showEmployeePicker(BuildContext context) async {
    final t = TerminalTheme.forContext(context);
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.lime,
          borderWidth: 1.5,
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: t.lime,
                  border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
                ),
                child: Text(
                  AppLocalizations.of(context)!.selectEmployee.toUpperCase(),
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.onPrimary,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _employees.length,
                  separatorBuilder: (_, _) => Divider(color: t.line, height: 1),
                  itemBuilder: (_, idx) {
                    final employee = _employees[idx];
                    final email = employee['email']?.toString() ?? '';
                    final label = _employeeLabel(email);
                    final isSelected = email == _selectedEmployeeEmail;
                    return InkWell(
                      onTap: () => Navigator.of(dialogContext).pop(email),
                      child: Container(
                        color: isSelected
                            ? t.lime.withValues(alpha: t.isLight ? 0.14 : 0.12)
                            : Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            TerminalMonogramTile(
                              name: label,
                              accent: isSelected ? t.lime : t.cobalt,
                              size: 32,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 13,
                                  weight: FontWeight.w700,
                                  color: t.text,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Icon(Icons.check, color: t.lime, size: 18),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _selectedEmployeeEmail = selected);
    }
  }

  Future<void> _showPeriodPicker(BuildContext context) async {
    final t = TerminalTheme.forContext(context);
    final controller = TextEditingController(text: _selectedPeriod);
    String? validationError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              child: TerminalPanel(
                color: t.panel,
                borderColor: t.lime,
                borderWidth: 1.5,
                padding: EdgeInsets.zero,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: t.lime,
                        border: Border(
                          bottom: BorderSide(color: t.line, width: 1.5),
                        ),
                      ),
                      child: Text(
                        AppLocalizations.of(
                          context,
                        )!.selectPayrollPeriod.toUpperCase(),
                        style: t.display(
                          size: 14,
                          weight: FontWeight.w800,
                          color: t.onPrimary,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppLocalizations.of(context)!.useYyyyMmFormat,
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w500,
                              color: t.muted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          BauhausTextField(
                            controller: controller,
                            label: 'PERIOD (YYYY-MM)',
                            hintText: '2026-02',
                          ),
                          if (validationError != null) ...[
                            const SizedBox(height: 8),
                            TerminalNoticeBanner(
                              message: validationError!,
                              isError: true,
                            ),
                          ],
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: TerminalActionButton(
                                  label: AppLocalizations.of(
                                    context,
                                  )!.cancelCaps,
                                  outlined: true,
                                  height: 40,
                                  onPressed: () => Navigator.pop(dialogContext),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TerminalActionButton(
                                  label: AppLocalizations.of(
                                    context,
                                  )!.applyCaps,
                                  background: t.lime,
                                  height: 40,
                                  onPressed: () {
                                    final value = controller.text.trim();
                                    if (!_isValidPeriod(value)) {
                                      setDialogState(() {
                                        validationError =
                                            'Invalid format. Use YYYY-MM.';
                                      });
                                      return;
                                    }

                                    Navigator.pop(dialogContext);
                                    if (mounted) {
                                      setState(() {
                                        _selectedPeriod = value;
                                      });
                                      _initializeDashboard(force: true);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    controller.dispose();
  }

  bool _isValidPeriod(String period) {
    final regex = RegExp(r'^\d{4}-(0[1-9]|1[0-2])$');
    return regex.hasMatch(period);
  }

  /// First/last instants of a `YYYY-MM` period.
  (DateTime, DateTime) _periodDateRange(String period) {
    final parts = period.split('-');
    final year =
        int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? DateTime.now().year;
    final month =
        int.tryParse(parts.length > 1 ? parts[1] : '') ?? DateTime.now().month;
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0, 23, 59, 59);
    return (start, end);
  }

  Future<void> _calculatePayroll() async {
    final orgId = _activeOrganizationId ?? _resolveOrganizationId();
    if (orgId == null || orgId.isEmpty) {
      _showSnack(
        'Organization is required to calculate payroll.',
        isError: true,
      );
      return;
    }

    Map<String, dynamic> payrollData;
    final email = _selectedEmployeeEmail;
    if (email != null && email.isNotEmpty) {
      // Shift-based preview (F1.1): segment the employee's real shifts so the
      // SCHADS engine runs and an hours breakdown is produced.
      final (start, end) = _periodDateRange(_selectedPeriod);
      List<Map<String, dynamic>> shifts = const [];
      try {
        final api = ref.read(app_providers.apiMethodProvider);
        final response = await api.getScheduleShifts(
          organizationId: orgId,
          startDate: start,
          endDate: end,
          employeeEmail: email,
        );
        final raw =
            (response['shifts'] ?? response['data'] ?? const []) as List;
        shifts = raw
            .whereType<Map>()
            .map((s) {
              final m = Map<String, dynamic>.from(s);
              return {
                'startTime': m['startTime'],
                'endTime': m['endTime'],
                'breakDuration': m['breakDuration'] ?? 0,
              };
            })
            .where((m) => m['startTime'] != null && m['endTime'] != null)
            .toList();
      } catch (_) {
        // Fall through to the "no shifts" message.
      }

      if (shifts.isEmpty) {
        final label = _employeeLabel(email);
        _showSnack(
          'No shifts found for $label in $_selectedPeriod.',
          isError: true,
        );
        return;
      }

      payrollData = {
        'organizationId': orgId,
        'userId': email,
        'period': _selectedPeriod,
        'shifts': shifts,
      };
    } else {
      final userId = _resolvedUserId ?? await _resolveUserId() ?? 'system';
      payrollData = {
        'organizationId': orgId,
        'userId': userId,
        'period': _selectedPeriod,
        'awardLevel': 'SCHADS-2',
        'hours': {
          'regular': 76,
          'overtime': 4,
          'saturday': 4,
          'sunday': 0,
          'publicHoliday': 0,
        },
        'travelKm': 0,
        'mealAllowance': 0,
        'sleepovers': 0,
        'hasFirstAid': false,
      };
    }

    final success = await ref
        .read(advancedPayrollViewModelProvider.notifier)
        .calculatePayroll(payrollData);

    if (success) {
      _showSnack('Payroll calculation completed.');
      await _initializeDashboard(force: true);
      return;
    }

    final error = ref.read(advancedPayrollViewModelProvider).error;
    _showSnack(error ?? 'Failed to calculate payroll.', isError: true);
  }

  Future<void> _generatePayslips() async {
    final orgId = _activeOrganizationId ?? _resolveOrganizationId();
    if (orgId == null || orgId.isEmpty) {
      _showSnack(
        'Organization is required to generate payslips.',
        isError: true,
      );
      return;
    }

    final success = await ref
        .read(advancedPayrollViewModelProvider.notifier)
        .generatePayslips(orgId, _selectedPeriod);

    if (success) {
      _showSnack('Payslips generated successfully.');
      await _initializeDashboard(force: true);
      return;
    }

    final error = ref.read(advancedPayrollViewModelProvider).error;
    _showSnack(error ?? 'Failed to generate payslips.', isError: true);
  }

  Future<void> _exportPayroll() async {
    final orgId = _activeOrganizationId ?? _resolveOrganizationId();
    if (orgId == null || orgId.isEmpty) {
      _showSnack('Organization is required to export payroll.', isError: true);
      return;
    }

    final success = await ref
        .read(advancedPayrollViewModelProvider.notifier)
        .exportPayrollData({
          'organizationId': orgId,
          'period': _selectedPeriod,
          'format': 'xero',
        });

    if (success) {
      _showSnack('Payroll export initiated successfully.');
      return;
    }

    final error = ref.read(advancedPayrollViewModelProvider).error;
    _showSnack(error ?? 'Failed to export payroll.', isError: true);
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final bg = isError ? t.error : t.lime;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(
            size: 12,
            weight: FontWeight.w700,
            color: terminalInkOn(bg),
          ),
        ),
        backgroundColor: bg,
      ),
    );
  }

  String? _normalizeError(String? error) {
    if (error == null || error.trim().isEmpty) return null;

    final normalized = error.toLowerCase();
    if (normalized.contains('not found')) return null;

    return error;
  }

  String _formatCurrency(num value) => '\$${value.toStringAsFixed(2)}';

  String _formatCurrencyCompact(num value) {
    final abs = value.abs();

    if (abs >= 1000000) {
      return '\$${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (abs >= 1000) {
      return '\$${(value / 1000).toStringAsFixed(1)}K';
    }
    return '\$${value.toStringAsFixed(2)}';
  }

  String _formatPercent(double ratio) => '${(ratio * 100).toStringAsFixed(1)}%';
}

class _CostComponent {
  const _CostComponent({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;
}

class _SegmentData {
  const _SegmentData({
    required this.label,
    required this.value,
    required this.color,
    required this.width,
  });

  final String label;
  final double value;
  final Color color;
  final double width;
}

class _ActionTileData {
  const _ActionTileData({
    required this.title,
    required this.detail,
    required this.buttonLabel,
    required this.icon,
    required this.accent,
    required this.onPressed,
  });

  final String title;
  final String detail;
  final String buttonLabel;
  final IconData icon;
  final Color accent;
  final VoidCallback? onPressed;
}
