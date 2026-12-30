import 'package:carenest/app/features/auth/models/user_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/pricing/providers/pricing_live_data_providers.dart';
import 'package:carenest/app/features/pricing/views/employee_pay_rate_view.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ServiceRateManagementView extends ConsumerStatefulWidget {
  final String adminEmail;
  final String organizationId;
  final String organizationName;

  const ServiceRateManagementView({
    super.key,
    required this.adminEmail,
    required this.organizationId,
    required this.organizationName,
  });

  @override
  ConsumerState<ServiceRateManagementView> createState() =>
      _ServiceRateManagementViewState();
}

class _ServiceRateManagementViewState
    extends ConsumerState<ServiceRateManagementView> {
  static const List<String> _filterTabs = ['ALL', 'ACTIVE', 'MISSING', 'STREAMS'];

  final TextEditingController _searchController = TextEditingController();
  final Set<String> _inactiveIds = <String>{};
  int _selectedFilterIndex = 0;
  String _selectedStream = 'all';
  String _selectedEmployment = 'all';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(pricingOrgEmployeesProvider(widget.organizationId));
  }

  String _displayName(User employee) {
    final cleaned = employee.name.trim();
    if (cleaned.isNotEmpty && !cleaned.contains('@')) return cleaned;
    return 'Employee';
  }

  double _weekdayRate(User e) {
    final detailed = e.detailedRates?.baseRate ?? 0.0;
    return detailed > 0 ? detailed : e.payRate;
  }

  double _weekendRate(User e) {
    final sat = e.detailedRates?.saturdayRate ?? 0.0;
    if (sat > 0) return sat;
    return e.detailedRates?.sundayRate ?? 0.0;
  }

  double _holidayRate(User e) => e.detailedRates?.publicHolidayRate ?? 0.0;

  bool _hasConfiguredRate(User e) =>
      _weekdayRate(e) > 0 || _weekendRate(e) > 0 || _holidayRate(e) > 0;

  bool _matchesFilters(User employee, String query) {
    final name = _displayName(employee).toLowerCase();
    final stream = (employee.stream ?? '').toLowerCase();
    final employmentType = (employee.employmentType ?? '').toLowerCase();
    final level = (employee.classificationLevel ?? '').toLowerCase();

    final queryMatch =
        query.isEmpty ||
        name.contains(query) ||
        stream.contains(query) ||
        employmentType.contains(query) ||
        level.contains(query);
    final streamMatch =
        _selectedStream == 'all' || stream == _selectedStream.toLowerCase();
    final employmentMatch =
        _selectedEmployment == 'all' ||
        employmentType == _selectedEmployment.toLowerCase();

    return queryMatch && streamMatch && employmentMatch;
  }

  void _openEmployeePayRates() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EmployeePayRateView(
          organizationId: widget.organizationId,
          adminEmail: widget.adminEmail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final employeesAsync = ref.watch(
      pricingOrgEmployeesProvider(widget.organizationId),
    );
    final isLoading = employeesAsync.isLoading;
    final employees = employeesAsync.value ?? const <User>[];

    final streams = <String>{'all'};
    final employmentTypes = <String>{'all'};
    for (final e in employees) {
      final s = (e.stream ?? '').trim();
      if (s.isNotEmpty) streams.add(s);
      final emp = (e.employmentType ?? '').trim();
      if (emp.isNotEmpty) employmentTypes.add(emp);
    }

    final query = _searchController.text.trim().toLowerCase();
    final filtered = employees.where((e) => _matchesFilters(e, query)).toList();
    final configured = filtered.where(_hasConfiguredRate).toList();
    final missing = filtered.where((e) => !_hasConfiguredRate(e)).toList();

    final tabList = switch (_selectedFilterIndex) {
      1 => configured,
      2 => missing,
      _ => filtered,
    };

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'SERVICE RATES',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'NDIS_25',
                  maxLines: 1,
                  softWrap: false,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.onPrimary,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: t.lime,
        backgroundColor: t.panel,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          children: [
            if (employeesAsync.hasError) ...[
              TerminalNoticeBanner(message: l10n.errorOccurred),
              const SizedBox(height: 12),
            ],
            TerminalFilterBar(
              labels: _filterTabs,
              selectedIndex: _selectedFilterIndex,
              onSelected: (index) =>
                  setState(() => _selectedFilterIndex = index),
            ),
            const SizedBox(height: 10),
            BauhausTextField(
              controller: _searchController,
              hintText: l10n.searchServiceRatesHint,
              prefixIcon: Icon(Icons.search, color: t.muted, size: 18),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.close, color: t.muted, size: 16),
                      onPressed: () => _searchController.clear(),
                    )
                  : null,
            ),
            if (streams.length > 1 || employmentTypes.length > 1) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: BauhausDropdownField<String>(
                      initialValue: streams.contains(_selectedStream)
                          ? _selectedStream
                          : 'all',
                      items: (streams.toList()..sort())
                          .map(
                            (opt) => DropdownMenuItem(
                              value: opt,
                              child: Text(
                                opt == 'all'
                                    ? '${l10n.streamLabel}: ${l10n.allFilter}'
                                    : opt,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedStream = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: BauhausDropdownField<String>(
                      initialValue: employmentTypes.contains(_selectedEmployment)
                          ? _selectedEmployment
                          : 'all',
                      items: (employmentTypes.toList()..sort())
                          .map(
                            (opt) => DropdownMenuItem(
                              value: opt,
                              child: Text(
                                opt == 'all'
                                    ? '${l10n.employmentTypeLabel}: ${l10n.allFilter}'
                                    : opt,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedEmployment = val);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            if (isLoading)
              TerminalPanel(
                color: t.panel,
                borderColor: t.line,
                padding: const EdgeInsets.all(14),
                child: LinearProgressIndicator(
                  minHeight: 3,
                  color: t.lime,
                  backgroundColor: t.line,
                ),
              )
            else if (_selectedFilterIndex == 3)
              ..._buildStreamSummaryList(t, l10n, filtered)
            else if (tabList.isEmpty)
              TerminalPanel(
                color: t.panel,
                borderColor: t.line,
                stripeColor: t.lime,
                padding: const EdgeInsets.all(18),
                child: Text(
                  _selectedFilterIndex == 2
                      ? l10n.moduleKeyInsightAllRatesConfigured.toUpperCase()
                      : l10n.moduleNoDataYet.toUpperCase(),
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                  ),
                ),
              )
            else
              for (var i = 0; i < tabList.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _buildRateCard(t, l10n, tabList[i]),
              ],
          ],
        ),
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: '+ ADD RATE',
          onPressed: _openEmployeePayRates,
        ),
      ),
    );
  }

  Widget _buildRateCard(
    TerminalThemeContext t,
    AppLocalizations l10n,
    User employee,
  ) {
    final name = _displayName(employee);
    final weekday = _weekdayRate(employee);
    final weekend = _weekendRate(employee);
    final holiday = _holidayRate(employee);
    final configured = _hasConfiguredRate(employee);
    final empId = employee.id.isNotEmpty ? employee.id : name;
    final isActive = configured && !_inactiveIds.contains(empId);

    final streamText = (employee.stream ?? '').trim().isNotEmpty
        ? employee.stream!.trim().toUpperCase()
        : l10n.naLabel.toUpperCase();
    final empTypeText = (employee.employmentType ?? '').trim().isNotEmpty
        ? employee.employmentType!.trim().toUpperCase()
        : l10n.naLabel.toUpperCase();
    final levelText = (employee.classificationLevel ?? '').trim().isNotEmpty
        ? ' • LVL ${employee.classificationLevel!.trim().toUpperCase()}'
        : '';

    final stripeColor = !configured
        ? t.orange
        : (empTypeText.contains('CASUAL') ? t.cobalt : t.lime);

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: stripeColor,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 14.5,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$streamText • $empTypeText$levelText',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w600,
                        color: t.muted,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              BauhausSwitch(
                value: isActive,
                enabled: configured,
                variant: BauhausSwitchVariant.primary,
                onChanged: (next) {
                  setState(() {
                    if (next) {
                      _inactiveIds.remove(empId);
                    } else {
                      _inactiveIds.add(empId);
                    }
                  });
                },
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: InkWell(
                  onTap: _openEmployeePayRates,
                  child: Container(
                    width: 36,
                    height: 32,
                    decoration: BoxDecoration(
                      color: t.panel,
                      border: Border.all(color: t.line, width: 1.5),
                    ),
                    child: Icon(Icons.edit_outlined, size: 16, color: t.text),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _rateCell(t, l10n, 'WEEKDAY', weekday),
                ),
                Container(width: 1, color: t.line),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: _rateCell(t, l10n, 'WEEKEND', weekend),
                  ),
                ),
                Container(width: 1, color: t.line),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: _rateCell(t, l10n, 'HOLIDAY', holiday),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rateCell(
    TerminalThemeContext t,
    AppLocalizations l10n,
    String label,
    double amount,
  ) {
    final missing = amount <= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.mono(
            size: 9.5,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          missing ? l10n.naLabel : '\$${amount.toStringAsFixed(2)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t
              .mono(
                size: 13.5,
                weight: FontWeight.w800,
                color: missing ? t.orange : t.text,
              )
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }

  List<Widget> _buildStreamSummaryList(
    TerminalThemeContext t,
    AppLocalizations l10n,
    List<User> employees,
  ) {
    if (employees.isEmpty) {
      return [
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          padding: const EdgeInsets.all(18),
          child: Text(
            l10n.moduleNoDataYet.toUpperCase(),
            style: t.mono(size: 11.5, weight: FontWeight.w700, color: t.muted),
          ),
        ),
      ];
    }

    final grouped = <String, List<User>>{};
    for (final e in employees) {
      final raw = (e.stream ?? '').trim();
      final key = raw.isEmpty ? l10n.naLabel : raw;
      grouped.putIfAbsent(key, () => []).add(e);
    }

    final entries = grouped.entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));

    double avgOf(List<User> list, double Function(User) pick) {
      final positive = list.map(pick).where((v) => v > 0).toList();
      if (positive.isEmpty) return 0.0;
      return positive.reduce((a, b) => a + b) / positive.length;
    }

    final widgets = <Widget>[];
    for (var i = 0; i < entries.length; i++) {
      if (i > 0) widgets.add(const SizedBox(height: 10));
      final entry = entries[i];
      widgets.add(
        TerminalPanel(
          color: t.card,
          borderColor: t.line,
          borderWidth: 1,
          stripeColor: t.cobalt,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.key.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                  ),
                  TerminalStatusChip(
                    label: '${entry.value.length} STAFF',
                    color: t.cobalt,
                    fontSize: 9.5,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _rateCell(
                        t,
                        l10n,
                        'AVG WEEKDAY',
                        avgOf(entry.value, _weekdayRate),
                      ),
                    ),
                    Container(width: 1, color: t.line),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: _rateCell(
                          t,
                          l10n,
                          'AVG WEEKEND',
                          avgOf(entry.value, _weekendRate),
                        ),
                      ),
                    ),
                    Container(width: 1, color: t.line),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 10),
                        child: _rateCell(
                          t,
                          l10n,
                          'AVG HOLIDAY',
                          avgOf(entry.value, _holidayRate),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
    return widgets;
  }
}
