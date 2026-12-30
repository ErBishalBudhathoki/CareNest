import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/pricing/providers/pricing_live_data_providers.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final RegExp _mongoIdRegex = RegExp(r'^[a-fA-F0-9]{24}$');

class PriceHistoryView extends ConsumerStatefulWidget {
  final String adminEmail;
  final String organizationId;
  final String organizationName;

  const PriceHistoryView({
    super.key,
    required this.adminEmail,
    required this.organizationId,
    required this.organizationName,
  });

  @override
  ConsumerState<PriceHistoryView> createState() => _PriceHistoryViewState();
}

class _PriceHistoryViewState extends ConsumerState<PriceHistoryView>
    with SingleTickerProviderStateMixin {
  static const List<String> _scopes = ['ALL', 'CLIENT', 'ORG', 'NDIS'];
  static const List<String> _months = [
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

  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  int _rangeDays = 30;
  DateTimeRange? _customRange;
  int _selectedScopeIndex = 0; // 0: ALL, 1: CLIENT, 2: ORG, 3: NDIS
  String? _selectedClientId;
  String? _selectedSupportItem;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  DateTime? _historyDateFromMap(Map<String, dynamic> row) {
    return pricingParseDate(
      row['changedAt'] ?? row['updatedAt'] ?? row['createdAt'] ?? row['date'],
    );
  }

  String _formatShortDate(DateTime value) {
    final local = value.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mon = _months[local.month - 1];
    return '$dd $mon ${local.year}';
  }

  String _formatLedgerTimestamp(DateTime? value) {
    if (value == null) return 'UNRECORDED';
    final local = value.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mon = _months[local.month - 1];
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$dd $mon ${local.year} • $hh:$mm';
  }

  String _formatRangeLabel() {
    if (_customRange != null) {
      return '${_formatShortDate(_customRange!.start)} – ${_formatShortDate(_customRange!.end)}';
    }
    final end = DateTime.now();
    final start = end.subtract(Duration(days: _rangeDays));
    return '${_formatShortDate(start)} – ${_formatShortDate(end)}';
  }

  bool _isWithinSelectedRange(DateTime? dt) {
    if (dt == null) return true;
    final local = dt.toLocal();
    if (_customRange != null) {
      final start = DateTime(
        _customRange!.start.year,
        _customRange!.start.month,
        _customRange!.start.day,
      );
      final end = DateTime(
        _customRange!.end.year,
        _customRange!.end.month,
        _customRange!.end.day,
        23,
        59,
        59,
      );
      return !local.isBefore(start) && !local.isAfter(end);
    }
    return local.isAfter(DateTime.now().subtract(Duration(days: _rangeDays)));
  }

  String _recordScope(PricingLiveRecord record) {
    final source = record.source.toLowerCase();
    if (source.contains('client')) return 'CLIENT';
    if (record.isCustom && !pricingIsFallbackSource(record.source)) {
      return 'ORG';
    }
    return 'NDIS';
  }

  String _detailRowScope(Map<String, dynamic> row) {
    final source = (row['source'] ?? row['scope'] ?? '')
        .toString()
        .toLowerCase();
    if (row['clientSpecific'] == true ||
        (row['clientId']?.toString().trim().isNotEmpty ?? false) ||
        source.contains('client')) {
      return 'CLIENT';
    }
    if (source.contains('ndis') || pricingIsFallbackSource(source)) {
      return 'NDIS';
    }
    return 'ORG';
  }

  String _resolvePersonName(
    Map<String, dynamic> row, {
    required String fallback,
    bool isClient = false,
  }) {
    final candidates = isClient
        ? <dynamic>[
            row['name'],
            '${row['firstName'] ?? ''} ${row['lastName'] ?? ''}'.trim(),
            row['clientName'],
          ]
        : <dynamic>[
            row['changedByName'],
            row['updatedByName'],
            row['userName'],
            '${row['firstName'] ?? ''} ${row['lastName'] ?? ''}'.trim(),
            row['changedBy'],
          ];

    for (final raw in candidates) {
      final cleaned = raw?.toString().trim() ?? '';
      if (cleaned.isNotEmpty &&
          !cleaned.contains('@') &&
          !_mongoIdRegex.hasMatch(cleaned)) {
        return cleaned;
      }
    }
    return fallback;
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showBauhausDateRangePicker(
      context: context,
      initialStart:
          _customRange?.start ?? now.subtract(Duration(days: _rangeDays)),
      initialEnd: _customRange?.end ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _customRange = picked;
    });
  }

  Future<void> _refreshAll() async {
    ref.invalidate(pricingLiveRecordsProvider(widget.organizationId));
    ref.invalidate(pricingOrgAnalyticsProvider(widget.organizationId));
    ref.invalidate(pricingOrgClientsProvider(widget.organizationId));
    if (_selectedClientId != null && _selectedSupportItem != null) {
      ref.invalidate(
        pricingDetailedHistoryProvider(
          PriceHistoryQuery(
            supportItemNumber: _selectedSupportItem!,
            clientId: _selectedClientId!,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    final recordsAsync = ref.watch(
      pricingLiveRecordsProvider(widget.organizationId),
    );
    final analyticsAsync = ref.watch(
      pricingOrgAnalyticsProvider(widget.organizationId),
    );
    final clientsAsync = ref.watch(
      pricingOrgClientsProvider(widget.organizationId),
    );

    final records = recordsAsync.value ?? const <PricingLiveRecord>[];
    final clients = clientsAsync.value ?? const <Map<String, dynamic>>[];
    final analytics = analyticsAsync.value;
    final selectedScope = _scopes[_selectedScopeIndex];
    final search = _searchController.text.trim().toLowerCase();

    final filteredRecords = records.where((record) {
      final scope = _recordScope(record);
      if (selectedScope != 'ALL' && scope != selectedScope) return false;
      if (search.isNotEmpty &&
          !record.supportItemName.toLowerCase().contains(search) &&
          !record.supportItemNumber.toLowerCase().contains(search)) {
        return false;
      }
      return _isWithinSelectedRange(record.effectiveTimestamp);
    }).toList();

    final detailAsync =
        (_selectedClientId != null && _selectedSupportItem != null)
        ? ref.watch(
            pricingDetailedHistoryProvider(
              PriceHistoryQuery(
                supportItemNumber: _selectedSupportItem!,
                clientId: _selectedClientId!,
              ),
            ),
          )
        : const AsyncData<List<Map<String, dynamic>>>([]);

    final detailRows = detailAsync.value ?? const <Map<String, dynamic>>[];

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'PRICE HISTORY',
        centerTitle: false,
        actions: [
          Center(
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Text(
                'AUDIT // LOG',
                maxLines: 1,
                softWrap: false,
                style: t
                    .mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.onPrimary,
                      letterSpacing: 0.7,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: Column(
              children: [
                _buildDateRangeBar(t, filteredRecords.length),
                const SizedBox(height: 10),
                TerminalFilterBar(
                  labels: _scopes,
                  selectedIndex: _selectedScopeIndex,
                  onSelected: (index) {
                    setState(() => _selectedScopeIndex = index);
                  },
                ),
                const SizedBox(height: 10),
                _buildTabBar(t, l10n),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildRecordTimeline(
                  t: t,
                  l10n: l10n,
                  records: filteredRecords,
                  isLoading: recordsAsync.isLoading,
                ),
                _buildClientHistory(
                  t: t,
                  l10n: l10n,
                  clients: clients,
                  records: records,
                  detailRows: detailRows,
                  isLoading: detailAsync.isLoading,
                ),
                _buildAnalyticsTab(
                  t: t,
                  l10n: l10n,
                  records: records,
                  analytics: analytics,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateRangeBar(TerminalThemeContext t, int eventCount) {
    return Material(
      color: t.panel,
      child: InkWell(
        onTap: _pickCustomRange,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today, size: 15, color: t.lime),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _formatRangeLabel(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.4,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$eventCount ${eventCount == 1 ? 'EVENT' : 'EVENTS'}',
                style: t
                    .mono(
                      size: 10.5,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.5,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar(TerminalThemeContext t, AppLocalizations l10n) {
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(color: t.primaryContainer),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: t.onPrimaryContainer,
        unselectedLabelColor: t.muted,
        labelStyle: t.mono(size: 10.5, weight: FontWeight.w800),
        unselectedLabelStyle: t.mono(size: 10.5, weight: FontWeight.w700),
        labelPadding: const EdgeInsets.symmetric(horizontal: 6),
        tabs: [
          Tab(height: 36, text: l10n.tabPriceChanges.toUpperCase()),
          Tab(height: 36, text: l10n.tabHistory.toUpperCase()),
          Tab(height: 36, text: l10n.tabAnalytics.toUpperCase()),
        ],
      ),
    );
  }

  Widget _buildRecordTimeline({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required List<PricingLiveRecord> records,
    required bool isLoading,
  }) {
    return RefreshIndicator(
      color: t.lime,
      backgroundColor: t.panel,
      onRefresh: _refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 24),
        children: [
          _buildSearchAndPresetBar(t, l10n),
          const SizedBox(height: 10),
          if (isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator(color: t.lime)),
            )
          else if (records.isEmpty)
            _buildEmpty(t, l10n.moduleNoTrackedChanges)
          else
            ...records.take(80).map((record) {
              final scope = _recordScope(record);
              final isNonCompliant =
                  record.ndisCompliant == false ||
                  record.exceedsNdisCap == true;
              final newPrice = record.customPrice ?? record.standardPrice;
              final oldPrice = record.isCustom
                  ? (record.priceCap ?? record.standardPrice)
                  : record.standardPrice;
              final unitLabel = record.unit.trim().isEmpty
                  ? 'HR'
                  : record.unit.trim().toLowerCase().startsWith('hour')
                  ? 'HR'
                  : record.unit.trim().toUpperCase();
              final note = isNonCompliant
                  ? 'Rate exceeds configured NDIS price cap threshold'
                  : scope == 'CLIENT'
                  ? 'Client-specific custom pricing override'
                  : scope == 'ORG'
                  ? 'Organisation default custom rate active'
                  : 'NDIS Price Guide catalogue reference rate';

              return _buildLedgerCard(
                t: t,
                timestamp: record.effectiveTimestamp,
                scope: scope,
                itemCode: record.supportItemNumber,
                itemName: record.supportItemName,
                actorLabel: 'SYSTEM SYNC',
                oldPrice: oldPrice,
                newPrice: newPrice,
                unitLabel: unitLabel,
                note: note,
                isWarning: isNonCompliant,
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSearchAndPresetBar(
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        children: [
          BauhausTextField(
            controller: _searchController,
            hintText: l10n.searchHistoryHint,
            prefixIcon: Icon(Icons.search, size: 18, color: t.muted),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close, size: 16, color: t.muted),
                    onPressed: () => _searchController.clear(),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _buildRangeButton(t, l10n.timeRange7Days, 7)),
              const SizedBox(width: 6),
              Expanded(child: _buildRangeButton(t, l10n.timeRange30Days, 30)),
              const SizedBox(width: 6),
              Expanded(child: _buildRangeButton(t, l10n.timeRange90Days, 90)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRangeButton(TerminalThemeContext t, String label, int days) {
    final selected = _customRange == null && _rangeDays == days;
    final bg = selected ? t.lime : t.card;
    final fg = selected ? terminalInkOn(t.lime) : t.muted;

    return Material(
      color: bg,
      child: InkWell(
        onTap: () => setState(() {
          _customRange = null;
          _rangeDays = days;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? t.lime : t.line, width: 1),
          ),
          child: Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10,
              weight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClientHistory({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required List<Map<String, dynamic>> clients,
    required List<PricingLiveRecord> records,
    required List<Map<String, dynamic>> detailRows,
    required bool isLoading,
  }) {
    final customRecords = records.where((record) => record.isCustom).toList();
    final clientItems = clients
        .map(
          (client) => DropdownMenuItem<String>(
            value: (client['id'] ?? client['_id'] ?? client['clientId'])
                ?.toString(),
            child: Text(
              _resolvePersonName(
                client,
                fallback: 'Participant',
                isClient: true,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        )
        .where((item) => item.value != null && item.value!.isNotEmpty)
        .toList();

    final itemOptions = customRecords
        .map(
          (record) => DropdownMenuItem<String>(
            value: record.supportItemNumber,
            child: Text(
              '${record.supportItemNumber} · ${record.supportItemName}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        )
        .toList();

    return RefreshIndicator(
      color: t.lime,
      backgroundColor: t.panel,
      onRefresh: _refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 24),
        children: [
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                BauhausDropdownField<String>(
                  key: ValueKey(
                    'history-client-${_selectedClientId ?? 'none'}',
                  ),
                  initialValue:
                      clientItems.any((e) => e.value == _selectedClientId)
                      ? _selectedClientId
                      : null,
                  hintText: l10n.selectClientToViewPricing,
                  items: clientItems,
                  enabled: clientItems.isNotEmpty,
                  onChanged: (value) {
                    setState(() => _selectedClientId = value);
                  },
                ),
                const SizedBox(height: 10),
                BauhausDropdownField<String>(
                  key: ValueKey(
                    'history-item-${_selectedSupportItem ?? 'none'}',
                  ),
                  initialValue:
                      itemOptions.any((e) => e.value == _selectedSupportItem)
                      ? _selectedSupportItem
                      : null,
                  hintText: l10n.searchItems,
                  items: itemOptions,
                  enabled: itemOptions.isNotEmpty,
                  onChanged: (value) {
                    setState(() => _selectedSupportItem = value);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (_selectedClientId == null || _selectedSupportItem == null)
            _buildEmpty(t, l10n.selectClientToViewPricing)
          else if (isLoading)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(color: t.lime)),
            )
          else if (detailRows.isEmpty)
            _buildEmpty(t, l10n.moduleNoTrackedChanges)
          else
            ...detailRows.map((row) {
              final oldPrice = pricingToDouble(row['oldPrice']);
              final newPrice = pricingToDouble(row['newPrice'] ?? row['price']);
              final reason = (row['reason'] ?? row['changeReason'] ?? '')
                  .toString()
                  .trim();
              final actor = _resolvePersonName(row, fallback: 'Employee');
              final scope = _detailRowScope(row);
              final statusRaw = (row['status'] ?? row['changeType'] ?? '')
                  .toString();
              final isWarning =
                  statusRaw.toLowerCase().contains('exceed') ||
                  statusRaw.toLowerCase().contains('action');

              return _buildLedgerCard(
                t: t,
                timestamp: _historyDateFromMap(row),
                scope: scope,
                itemCode:
                    (row['supportItemNumber'] ?? _selectedSupportItem ?? '')
                        .toString(),
                itemName: (row['supportItemName'] ?? 'Support Item Rate Change')
                    .toString(),
                actorLabel: actor,
                oldPrice: oldPrice,
                newPrice: newPrice,
                unitLabel: 'HR',
                note: reason.isNotEmpty
                    ? reason
                    : 'Rate updated in pricing ledger',
                isWarning: isWarning,
              );
            }),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required List<PricingLiveRecord> records,
    required dynamic analytics,
  }) {
    final custom = records.where((record) => record.isCustom).toList();
    final avgCustom = custom.isEmpty
        ? 0.0
        : custom.fold<double>(
                0.0,
                (sum, record) => sum + (record.customPrice ?? 0),
              ) /
              custom.length;
    final avgStandard = records.isEmpty
        ? 0.0
        : records.fold<double>(
                0.0,
                (sum, record) => sum + record.standardPrice,
              ) /
              records.length;
    final compliance =
        analytics?.metrics.complianceRate ??
        (records.isEmpty ? 0.0 : (custom.length / records.length) * 100);
    final violations = analytics?.metrics.nonCompliantItems ?? 0;
    final updated7d = records
        .where(
          (record) =>
              record.isCustom &&
              record.effectiveTimestamp != null &&
              record.effectiveTimestamp!.isAfter(
                DateTime.now().subtract(const Duration(days: 7)),
              ),
        )
        .length;

    return RefreshIndicator(
      color: t.lime,
      backgroundColor: t.panel,
      onRefresh: _refreshAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: TerminalKpiTile(
                  label: l10n.totalChanges,
                  value: custom.length.toString(),
                  accent: t.lime,
                  valueColor: t.lime,
                  icon: Icons.history_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: l10n.pendingUpdatesLabel,
                  value: updated7d.toString(),
                  detail: 'Last 7 days',
                  accent: t.cobalt,
                  icon: Icons.update_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TerminalKpiTile(
                  label: l10n.moduleMetricActionableItems,
                  value: violations.toString(),
                  accent: violations > 0 ? t.orange : t.line,
                  valueColor: violations > 0 ? t.orange : t.text,
                  icon: Icons.warning_amber_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: l10n.moduleMetricCompliance,
                  value: '${compliance.toStringAsFixed(1)}%',
                  accent: t.lime,
                  icon: Icons.verified_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInsightCard(
            t: t,
            title: l10n.moduleMetricAvgBaseRate,
            value: avgCustom > 0
                ? '\$${avgCustom.toStringAsFixed(2)}'
                : l10n.naLabel,
            secondary:
                '${l10n.standardNdisRateLabel}: \$${avgStandard.toStringAsFixed(2)}',
            accent: t.lime,
          ),
          const SizedBox(height: 8),
          _buildInsightCard(
            t: t,
            title: l10n.moduleMetricTrackedEntries,
            value: custom.length.toString(),
            secondary: l10n.moduleKeyInsightCoverage(
              custom.length.toString(),
              records.length.toString(),
            ),
            accent: t.cobalt,
          ),
        ],
      ),
    );
  }

  Widget _buildInsightCard({
    required TerminalThemeContext t,
    required String title,
    required String value,
    required String secondary,
    required Color accent,
  }) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      stripeColor: accent,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: t.muted,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: t
                .mono(size: 24, weight: FontWeight.w800, color: t.text)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          const SizedBox(height: 4),
          Text(
            secondary,
            style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
          ),
        ],
      ),
    );
  }

  Widget _buildLedgerCard({
    required TerminalThemeContext t,
    required DateTime? timestamp,
    required String scope,
    required String itemCode,
    required String itemName,
    required String actorLabel,
    required double oldPrice,
    required double newPrice,
    required String unitLabel,
    required String note,
    bool isWarning = false,
  }) {
    final isClient = scope == 'CLIENT';
    final accent = isWarning ? t.orange : (isClient ? t.cobalt : t.lime);
    final boxBg = isWarning
        ? t.orange.withValues(alpha: t.isLight ? 0.12 : 0.14)
        : (isClient ? t.card : t.primaryContainer);
    final deltaTextColor = isWarning
        ? t.orange
        : (isClient ? t.cobalt : t.onPrimaryContainer);
    final priceTextColor = isWarning
        ? t.text
        : (isClient ? t.text : t.onPrimaryContainer);

    String deltaLabel;
    if (oldPrice > 0 && newPrice > 0 && (oldPrice - newPrice).abs() > 0.001) {
      final pct = ((newPrice - oldPrice) / oldPrice) * 100;
      deltaLabel = '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%';
    } else if (newPrice > 0) {
      deltaLabel = isWarning ? 'CAP ALERT' : 'INDEXED';
    } else {
      deltaLabel = 'N/A';
    }

    final priceSummary = oldPrice > 0 && (oldPrice - newPrice).abs() > 0.001
        ? '\$${oldPrice.toStringAsFixed(2)} → \$${newPrice.toStringAsFixed(2)}/$unitLabel'
        : '\$${newPrice.toStringAsFixed(2)}/$unitLabel';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TerminalPanel(
        color: t.panel,
        borderColor: t.line,
        stripeColor: accent,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _formatLedgerTimestamp(timestamp),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t
                        .mono(
                          size: 10.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.4,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                TerminalStatusChip(
                  label: isWarning ? 'ALERT' : scope,
                  color: accent,
                  fontSize: 9.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              itemCode,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t
                  .mono(size: 11, weight: FontWeight.w800, color: accent)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            const SizedBox(height: 2),
            Text(
              itemName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.display(
                size: 14,
                weight: FontWeight.w700,
                color: t.text,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              'BY: ${actorLabel.toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 9),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: boxBg,
                border: Border.all(color: accent, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      priceSummary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t
                          .mono(
                            size: 12,
                            weight: FontWeight.w800,
                            color: priceTextColor,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    deltaLabel,
                    style: t
                        .mono(
                          size: 12,
                          weight: FontWeight.w800,
                          color: deltaTextColor,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                note,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.display(
                  size: 12,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(TerminalThemeContext t, String text) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      stripeColor: t.muted,
      padding: const EdgeInsets.all(18),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: t.mono(
          size: 11.5,
          weight: FontWeight.w600,
          color: t.muted,
          height: 1.4,
        ),
      ),
    );
  }
}
