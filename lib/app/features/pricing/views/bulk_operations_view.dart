import 'dart:convert';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/pricing/providers/pricing_live_data_providers.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BulkOperationsView extends ConsumerStatefulWidget {
  final String adminEmail;
  final String organizationId;
  final String organizationName;

  const BulkOperationsView({
    super.key,
    required this.adminEmail,
    required this.organizationId,
    required this.organizationName,
  });

  @override
  ConsumerState<BulkOperationsView> createState() => _BulkOperationsViewState();
}

class _BulkOperationsViewState extends ConsumerState<BulkOperationsView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _percentageController = TextEditingController(
    text: '3.50',
  );
  final TextEditingController _fixedRateController = TextEditingController();

  bool _isProcessing = false;
  String _bulkMode = 'percentage';
  bool _showOnlyCustom = false;
  final Set<String> _selectedItemNumbers = <String>{};
  String _exportCsv = '';
  String _lastImportSummary = '';
  int _activeTabIndex = 0;

  final List<_BulkEvent> _events = <_BulkEvent>[];

  static const _presetDeltas = <double>[2.0, 3.5, 5.0];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (_activeTabIndex != _tabController.index && mounted) {
        setState(() => _activeTabIndex = _tabController.index);
      }
    });
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
    _percentageController.addListener(() {
      if (mounted) setState(() {});
    });
    _fixedRateController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _percentageController.dispose();
    _fixedRateController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    ref.invalidate(pricingLiveRecordsProvider(widget.organizationId));
    ref.invalidate(pricingOrgAnalyticsProvider(widget.organizationId));
  }

  List<Map<String, String>> _parseCsvRows(String raw) {
    final lines = raw
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    if (lines.length < 2) return const [];

    final headers = lines.first.split(',').map((h) => h.trim()).toList();
    final rows = <Map<String, String>>[];

    for (final line in lines.skip(1)) {
      final values = line.split(',').map((v) => v.trim()).toList();
      if (values.isEmpty) continue;
      final row = <String, String>{};
      for (var i = 0; i < headers.length; i++) {
        row[headers[i]] = i < values.length ? values[i] : '';
      }
      rows.add(row);
    }

    return rows;
  }

  Future<void> _importCsv(List<PricingLiveRecord> records) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv'],
    );

    if (result == null || result.files.isEmpty) return;
    final bytes = await result.files.first.readAsBytes();
    if (bytes.isEmpty) return;

    final csvText = utf8.decode(bytes, allowMalformed: true);
    final rows = _parseCsvRows(csvText);
    if (rows.isEmpty) {
      _showSnackBar(l10n.errorOccurred, isError: true);
      return;
    }

    final api = ref.read(app_providers.apiMethodProvider);
    final nameByItem = {
      for (final r in records) r.supportItemNumber: r.supportItemName,
    };

    setState(() => _isProcessing = true);
    var success = 0;
    var failed = 0;

    for (final row in rows) {
      final itemNumber = (row['supportItemNumber'] ?? row['itemNumber'] ?? '')
          .trim();
      final priceRaw = row['customPrice'] ?? row['price'] ?? '';
      final price = pricingToDouble(priceRaw);

      if (itemNumber.isEmpty || price <= 0) {
        failed++;
        continue;
      }

      try {
        final response = await api.saveAsCustomPricing(
          widget.organizationId,
          itemNumber,
          price,
          'fixed',
          widget.adminEmail,
          supportItemName: nameByItem[itemNumber] ?? itemNumber,
        );
        if (response['success'] == true) {
          success++;
        } else {
          failed++;
        }
      } catch (_) {
        failed++;
      }
    }

    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _lastImportSummary =
          'Imported ${rows.length} rows: $success success, $failed failed';
      _events.insert(
        0,
        _BulkEvent(
          action: 'CSV Import',
          detail: _lastImportSummary,
          successCount: success,
          failedCount: failed,
          timestamp: DateTime.now(),
        ),
      );
    });

    await _refreshAll();
    _showSnackBar(
      success > 0 ? l10n.importCompletedMsg('CSV') : l10n.errorOccurred,
      isError: success == 0,
    );
  }

  String _buildExportCsv(List<PricingLiveRecord> records) {
    final customRecords = records.where((record) => record.isCustom).toList();
    final buffer = StringBuffer();
    buffer.writeln(
      'supportItemNumber,supportItemName,customPrice,standardPrice,priceCap,source,updatedAt',
    );

    for (final record in customRecords) {
      buffer.writeln(
        '${record.supportItemNumber},'
        '${record.supportItemName.replaceAll(',', ' ')},'
        '${record.customPrice?.toStringAsFixed(2) ?? ''},'
        '${record.standardPrice.toStringAsFixed(2)},'
        '${record.priceCap?.toStringAsFixed(2) ?? ''},'
        '${record.source},'
        '${record.effectiveTimestamp?.toIso8601String() ?? ''}',
      );
    }

    return buffer.toString();
  }

  Future<void> _generateExport(List<PricingLiveRecord> records) async {
    final csv = _buildExportCsv(records);
    final customCount = records.where((r) => r.isCustom).length;
    setState(() {
      _exportCsv = csv;
      _events.insert(
        0,
        _BulkEvent(
          action: 'CSV Export',
          detail: 'Exported $customCount custom records',
          successCount: customCount,
          failedCount: 0,
          timestamp: DateTime.now(),
        ),
      );
    });
  }

  Future<void> _copyExportCsv() async {
    final l10n = AppLocalizations.of(context)!;
    if (_exportCsv.trim().isEmpty) {
      _showSnackBar(l10n.exportComingSoon, isError: true);
      return;
    }

    await Clipboard.setData(ClipboardData(text: _exportCsv));
    _showSnackBar(l10n.exportDataQuickDesc);
  }

  double _previewPriceFor(PricingLiveRecord record) {
    final base = record.customPrice ?? record.standardPrice;
    if (_bulkMode == 'fixed') {
      final fixedRate = pricingToDouble(_fixedRateController.text);
      return fixedRate > 0 ? fixedRate : base;
    }
    final percentage = pricingToDouble(_percentageController.text);
    return base * (1 + (percentage / 100));
  }

  Future<void> _applyBulkUpdate(List<PricingLiveRecord> records) async {
    final l10n = AppLocalizations.of(context)!;
    if (_selectedItemNumbers.isEmpty) {
      _showSnackBar(l10n.tipBulkActions, isError: true);
      return;
    }

    final api = ref.read(app_providers.apiMethodProvider);
    final selected = records
        .where(
          (record) => _selectedItemNumbers.contains(record.supportItemNumber),
        )
        .toList();

    final percentage = pricingToDouble(_percentageController.text);
    final fixedRate = pricingToDouble(_fixedRateController.text);

    setState(() => _isProcessing = true);
    var success = 0;
    var failed = 0;

    for (final record in selected) {
      final base = record.customPrice ?? record.standardPrice;
      final updatedPrice = _bulkMode == 'fixed'
          ? fixedRate
          : (base * (1 + (percentage / 100)));

      if (updatedPrice <= 0) {
        failed++;
        continue;
      }

      try {
        final response = await api.saveAsCustomPricing(
          widget.organizationId,
          record.supportItemNumber,
          updatedPrice,
          'fixed',
          widget.adminEmail,
          supportItemName: record.supportItemName,
        );

        if (response['success'] == true) {
          success++;
        } else {
          failed++;
        }
      } catch (_) {
        failed++;
      }
    }

    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _selectedItemNumbers.clear();
      _events.insert(
        0,
        _BulkEvent(
          action: 'Bulk Update',
          detail:
              'Processed ${selected.length} items (${_bulkMode == 'fixed' ? 'fixed' : 'percentage'})',
          successCount: success,
          failedCount: failed,
          timestamp: DateTime.now(),
        ),
      );
    });

    await _refreshAll();
    _showSnackBar(
      success > 0
          ? l10n.importCompletedMsg('Bulk update')
          : l10n.importFailedMsg('No updates applied'),
      isError: success == 0,
    );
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

    final records = recordsAsync.value ?? const <PricingLiveRecord>[];
    final analytics = analyticsAsync.value;
    final isLoading = recordsAsync.isLoading || analyticsAsync.isLoading;

    final customCount = records.where((record) => record.isCustom).length;
    final pendingCount = records.where((record) => !record.isCustom).length;
    final violations = analytics?.metrics.nonCompliantItems ?? 0;
    final compliance =
        analytics?.metrics.complianceRate ??
        (records.isEmpty ? 0.0 : (customCount / records.length) * 100);

    final search = _searchController.text.trim().toLowerCase();
    final filtered = records.where((record) {
      if (_showOnlyCustom && !record.isCustom) return false;
      if (search.isEmpty) return true;
      return record.supportItemNumber.toLowerCase().contains(search) ||
          record.supportItemName.toLowerCase().contains(search);
    }).toList();

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.bulkOperationsTitle,
        centerTitle: false,
        actions: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: t.onPrimary,
                border: Border.all(color: t.line, width: 1.5),
              ),
              child: Text(
                'NDIS // PRICE',
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w800,
                  color: t.lime,
                  letterSpacing: 0.7,
                ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.refresh, color: t.onPrimary, size: 22),
            tooltip: l10n.refreshAction,
            onPressed: _refreshAll,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSegmentedTabBar(t, l10n),
          if (isLoading)
            LinearProgressIndicator(
              minHeight: 2,
              color: t.lime,
              backgroundColor: t.line,
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildBulkTab(t, l10n, filtered, records, customCount),
                _buildImportTab(t, l10n, records),
                _buildExportTab(t, l10n, records),
                _buildHistoryTab(
                  t: t,
                  l10n: l10n,
                  records: records,
                  isLoading: isLoading,
                  customCount: customCount,
                  pendingCount: pendingCount,
                  compliance: compliance,
                  violations: violations,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildStickyBottomBar(t, l10n, records),
    );
  }

  Widget _buildSegmentedTabBar(TerminalThemeContext t, AppLocalizations l10n) {
    final labels = [
      l10n.tabBulk,
      l10n.tabImport,
      l10n.tabExport,
      l10n.tabHistory,
    ];
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) Container(width: 1, height: 42, color: t.line),
            Expanded(
              child: Material(
                color: i == _activeTabIndex ? t.lime : t.card,
                child: InkWell(
                  onTap: () {
                    _tabController.animateTo(i);
                    setState(() => _activeTabIndex = i);
                  },
                  child: Container(
                    height: 42,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      labels[i].toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: i == _activeTabIndex ? t.onPrimary : t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget? _buildStickyBottomBar(
    TerminalThemeContext t,
    AppLocalizations l10n,
    List<PricingLiveRecord> records,
  ) {
    if (_activeTabIndex == 0) {
      final count = _selectedItemNumbers.length;
      return TerminalBottomActionBar(
        child: TerminalActionButton(
          label: count > 0
              ? 'APPLY TO $count ITEMS →'
              : 'SELECT ITEMS TO APPLY →',
          isLoading: _isProcessing,
          onPressed: (_isProcessing || count == 0)
              ? null
              : () => _applyBulkUpdate(records),
        ),
      );
    }
    if (_activeTabIndex == 1) {
      return TerminalBottomActionBar(
        child: TerminalActionButton(
          label: l10n.importDataQuickAction,
          icon: Icons.upload_file_outlined,
          isLoading: _isProcessing,
          onPressed: _isProcessing ? null : () => _importCsv(records),
        ),
      );
    }
    if (_activeTabIndex == 2) {
      return TerminalBottomActionBar(
        child: Row(
          children: [
            Expanded(
              child: TerminalActionButton(
                label: l10n.exportDataQuickAction,
                icon: Icons.download_outlined,
                onPressed: () => _generateExport(records),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TerminalActionButton(
                label: 'COPY CSV',
                icon: Icons.copy_outlined,
                outlined: true,
                borderColor: t.lime,
                foreground: t.lime,
                onPressed: _copyExportCsv,
              ),
            ),
          ],
        ),
      );
    }
    return null;
  }

  Widget _buildBulkTab(
    TerminalThemeContext t,
    AppLocalizations l10n,
    List<PricingLiveRecord> filtered,
    List<PricingLiveRecord> allRecords,
    int customCount,
  ) {
    final orgLabel = widget.organizationName.trim().isNotEmpty
        ? widget.organizationName.trim().toUpperCase()
        : 'ORGANISATION';
    final previewItems = filtered.take(80).toList();
    final calculationBase = _selectedItemNumbers.isNotEmpty
        ? allRecords
              .where((r) => _selectedItemNumbers.contains(r.supportItemNumber))
              .toList()
        : previewItems;

    final pct = pricingToDouble(_percentageController.text);
    final fixed = pricingToDouble(_fixedRateController.text);
    final avgDelta = calculationBase.isEmpty
        ? 0.0
        : calculationBase.fold<double>(0.0, (sum, r) {
                final oldP = r.customPrice ?? r.standardPrice;
                final newP = _previewPriceFor(r);
                return sum + (newP - oldP);
              }) /
              calculationBase.length;

    return RefreshIndicator(
      onRefresh: _refreshAll,
      color: t.lime,
      backgroundColor: t.panel,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        children: [
          _buildScopePanel(
            t: t,
            l10n: l10n,
            orgLabel: orgLabel,
            allCount: allRecords.length,
            customCount: customCount,
            filtered: filtered,
          ),
          const SizedBox(height: 12),
          _buildAdjustmentPanel(
            t: t,
            l10n: l10n,
            pct: pct,
            fixed: fixed,
            avgDelta: avgDelta,
            targetCount: _selectedItemNumbers.isNotEmpty
                ? _selectedItemNumbers.length
                : previewItems.length,
          ),
          const SizedBox(height: 12),
          _buildAffectedPreviewPanel(
            t: t,
            l10n: l10n,
            filtered: filtered,
            previewItems: previewItems,
          ),
        ],
      ),
    );
  }

  Widget _buildScopePanel({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required String orgLabel,
    required int allCount,
    required int customCount,
    required List<PricingLiveRecord> filtered,
  }) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1.5,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '01 // SCOPE SELECTOR',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Text(
                  '${filtered.length} ITEMS',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildScopeChip(t, 'ORG: $orgLabel', selected: true),
              _buildScopeChip(
                t,
                'ALL ($allCount)',
                selected: !_showOnlyCustom,
                onTap: () => setState(() => _showOnlyCustom = false),
              ),
              _buildScopeChip(
                t,
                '${l10n.pricingFilterCustom.toUpperCase()} ($customCount)',
                selected: _showOnlyCustom,
                onTap: () => setState(() => _showOnlyCustom = true),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: 'SELECT SHOWN',
                  outlined: true,
                  height: 36,
                  borderColor: t.line,
                  foreground: t.text,
                  onPressed: filtered.isEmpty
                      ? null
                      : () {
                          setState(() {
                            for (final r in filtered.take(80)) {
                              _selectedItemNumbers.add(r.supportItemNumber);
                            }
                          });
                        },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalActionButton(
                  label: 'CLEAR (${_selectedItemNumbers.length})',
                  outlined: true,
                  height: 36,
                  borderColor: t.line,
                  foreground: _selectedItemNumbers.isEmpty ? t.muted : t.orange,
                  onPressed: _selectedItemNumbers.isEmpty
                      ? null
                      : () => setState(() => _selectedItemNumbers.clear()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScopeChip(
    TerminalThemeContext t,
    String label, {
    required bool selected,
    VoidCallback? onTap,
  }) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: selected ? t.primaryContainer : t.card,
        border: Border.all(
          color: selected ? t.lime : t.line,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: t.mono(
          size: 10,
          weight: FontWeight.w700,
          color: selected ? t.onPrimaryContainer : t.muted,
          letterSpacing: 0.5,
        ),
      ),
    );
    if (onTap == null) return child;
    return InkWell(onTap: onTap, child: child);
  }

  Widget _buildAdjustmentPanel({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required double pct,
    required double fixed,
    required double avgDelta,
    required int targetCount,
  }) {
    final isPct = _bulkMode == 'percentage';
    final multiplier = 1 + (pct / 100);
    final deltaSign = avgDelta >= 0 ? '+' : '-';

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1.5,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '02 // RATE ADJUSTMENT',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              _buildModeToggle(t, l10n),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isPct ? 'PERCENTAGE INDEX (%)' : 'FIXED HOURLY RATE (\$)',
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: t.bg,
              border: Border.all(color: t.lime, width: 1.5),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: TextField(
              controller: isPct ? _percentageController : _fixedRateController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              style: t
                  .mono(size: 24, weight: FontWeight.w800, color: t.lime)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                prefixText: isPct ? '' : '\$ ',
                prefixStyle: t.mono(
                  size: 22,
                  weight: FontWeight.w800,
                  color: t.lime,
                ),
                suffixText: isPct ? '%' : '/HR',
                suffixStyle: t.mono(
                  size: 13,
                  weight: FontWeight.w700,
                  color: t.muted,
                ),
                hintText: isPct ? '3.50' : '67.56',
                hintStyle: t.mono(
                  size: 22,
                  weight: FontWeight.w700,
                  color: t.muted.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
          if (isPct) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < _presetDeltas.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _buildPresetButton(
                      t,
                      value: _presetDeltas[i],
                      selected: (pct - _presetDeltas[i]).abs() < 0.001,
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: t.primaryContainer,
              border: Border.all(color: t.lime, width: 1.5),
            ),
            child: Text(
              isPct
                  ? 'FORMULA: NEW_RATE = BASE_RATE × ${multiplier.toStringAsFixed(3)}\n'
                        'AVG DELTA: $deltaSign\$${avgDelta.abs().toStringAsFixed(2)} / HR • $targetCount ITEMS IN SCOPE'
                  : 'FORMULA: NEW_RATE = \$${fixed.toStringAsFixed(2)} / HR\n'
                        'AVG DELTA: $deltaSign\$${avgDelta.abs().toStringAsFixed(2)} / HR • $targetCount ITEMS IN SCOPE',
              style: t
                  .mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.onPrimaryContainer,
                    height: 1.45,
                  )
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeToggle(TerminalThemeContext t, AppLocalizations l10n) {
    final isPct = _bulkMode == 'percentage';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildModePill(
          t,
          label: 'INDEX %',
          selected: isPct,
          onTap: () => setState(() => _bulkMode = 'percentage'),
        ),
        _buildModePill(
          t,
          label: 'FIXED \$',
          selected: !isPct,
          onTap: () => setState(() => _bulkMode = 'fixed'),
        ),
      ],
    );
  }

  Widget _buildModePill(
    TerminalThemeContext t, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? t.lime : t.card,
          border: Border.all(color: selected ? t.lime : t.line, width: 1),
        ),
        child: Text(
          label,
          style: t.mono(
            size: 9.5,
            weight: FontWeight.w800,
            color: selected ? t.onPrimary : t.muted,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }

  Widget _buildPresetButton(
    TerminalThemeContext t, {
    required double value,
    required bool selected,
  }) {
    return InkWell(
      onTap: () {
        setState(() {
          _percentageController.text = value.toStringAsFixed(2);
        });
      },
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? t.primaryContainer : t.card,
          border: Border.all(
            color: selected ? t.lime : t.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          '+${value.toStringAsFixed(1)}%',
          style: t
              .mono(
                size: 11,
                weight: FontWeight.w800,
                color: selected ? t.onPrimaryContainer : t.text,
              )
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );
  }

  Widget _buildAffectedPreviewPanel({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required List<PricingLiveRecord> filtered,
    required List<PricingLiveRecord> previewItems,
  }) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1.5,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '03 // AFFECTED ITEMS PREVIEW',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Text(
                'SHOWING ${previewItems.length} OF ${filtered.length}',
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          BauhausTextField(
            controller: _searchController,
            hintText: l10n.searchHistoryHint,
            prefixIcon: Icon(Icons.search, color: t.muted, size: 18),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close, color: t.muted, size: 16),
                    onPressed: () => _searchController.clear(),
                  )
                : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'SUPPORT ITEM',
                  style: t.mono(
                    size: 9,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Text(
                'OLD → NEW RATE',
                style: t.mono(
                  size: 9,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Divider(color: t.line, height: 1, thickness: 1),
          if (previewItems.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                l10n.moduleNoDataYet,
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w600,
                  color: t.muted,
                ),
              ),
            )
          else
            for (var i = 0; i < previewItems.length; i++) ...[
              if (i > 0) Divider(color: t.line, height: 1, thickness: 1),
              _buildPreviewRow(t, previewItems[i]),
            ],
        ],
      ),
    );
  }

  Widget _buildPreviewRow(TerminalThemeContext t, PricingLiveRecord record) {
    final isSelected = _selectedItemNumbers.contains(record.supportItemNumber);
    final oldPrice = record.customPrice ?? record.standardPrice;
    final newPrice = _previewPriceFor(record);
    final overCap = record.priceCap != null && newPrice > record.priceCap!;

    return InkWell(
      onTap: () {
        setState(() {
          if (isSelected) {
            _selectedItemNumbers.remove(record.supportItemNumber);
          } else {
            _selectedItemNumbers.add(record.supportItemNumber);
          }
        });
      },
      child: Container(
        color: isSelected
            ? t.primaryContainer.withValues(alpha: t.isLight ? 0.45 : 0.65)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: BauhausCheckbox(
                value: isSelected,
                activeColor: t.lime,
                checkColor: t.onPrimary,
                onChanged: (selected) {
                  setState(() {
                    if (selected == true) {
                      _selectedItemNumbers.add(record.supportItemNumber);
                    } else {
                      _selectedItemNumbers.remove(record.supportItemNumber);
                    }
                  });
                },
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.supportItemNumber,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    record.supportItemName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '\$${oldPrice.toStringAsFixed(2)} → ',
                        style: t
                            .mono(
                              size: 10.5,
                              weight: FontWeight.w600,
                              color: t.muted,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                      TextSpan(
                        text: '\$${newPrice.toStringAsFixed(2)}',
                        style: t
                            .mono(
                              size: 11,
                              weight: FontWeight.w800,
                              color: overCap ? t.error : t.lime,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ],
                  ),
                ),
                if (overCap)
                  Text(
                    'OVER CAP \$${record.priceCap!.toStringAsFixed(2)}',
                    style: t.mono(
                      size: 8.5,
                      weight: FontWeight.w800,
                      color: t.error,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImportTab(
    TerminalThemeContext t,
    AppLocalizations l10n,
    List<PricingLiveRecord> records,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      children: [
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1.5,
          stripeColor: t.lime,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '01 // ${l10n.importDataTitle.toUpperCase()}',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: t.lime,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.importDataDesc,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: t.bg,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Text(
                  'EXPECTED CSV COLUMNS:\nsupportItemNumber,customPrice\n01_011_0107_1_1,67.56',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w600,
                    color: t.text,
                    height: 1.5,
                  ),
                ),
              ),
              if (_isProcessing) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  minHeight: 3,
                  color: t.lime,
                  backgroundColor: t.line,
                ),
              ],
              if (_lastImportSummary.isNotEmpty) ...[
                const SizedBox(height: 12),
                TerminalNoticeBanner(
                  label: 'RESULT',
                  message: _lastImportSummary,
                  isError: false,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExportTab(
    TerminalThemeContext t,
    AppLocalizations l10n,
    List<PricingLiveRecord> records,
  ) {
    final customCount = records.where((r) => r.isCustom).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
      children: [
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1.5,
          stripeColor: t.cobalt,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '01 // ${l10n.exportDataTitle.toUpperCase()}',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: t.cobalt,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  TerminalStatusChip(
                    label: '$customCount CUSTOM',
                    color: t.cobalt,
                    fontSize: 9,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                l10n.exportDataDesc,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(
                  minHeight: 220,
                  maxHeight: 360,
                ),
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: t.bg,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _exportCsv.isEmpty ? l10n.moduleNoDataYet : _exportCsv,
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w500,
                      color: _exportCsv.isEmpty ? t.muted : t.text,
                      height: 1.45,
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

  Widget _buildHistoryTab({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required List<PricingLiveRecord> records,
    required bool isLoading,
    required int customCount,
    required int pendingCount,
    required double compliance,
    required int violations,
  }) {
    final timeline = records
        .where((record) => record.isCustom && record.effectiveTimestamp != null)
        .take(20)
        .toList();

    return RefreshIndicator(
      onRefresh: _refreshAll,
      color: t.lime,
      backgroundColor: t.panel,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        children: [
          Row(
            children: [
              Expanded(
                child: TerminalKpiTile(
                  label: l10n.totalOperations,
                  value: isLoading ? '--' : records.length.toString(),
                  accent: t.cobalt,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: l10n.activeRatesLabel,
                  value: isLoading ? '--' : customCount.toString(),
                  accent: t.lime,
                  valueColor: t.lime,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TerminalKpiTile(
                  label: l10n.pendingUpdatesLabel,
                  value: isLoading ? '--' : pendingCount.toString(),
                  accent: t.orange,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: l10n.moduleMetricCompliance,
                  value: isLoading ? '--' : '${compliance.toStringAsFixed(1)}%',
                  accent: violations > 0 ? t.error : t.cobalt,
                  valueColor: violations > 0 ? t.error : t.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TerminalSectionBar(
            title: l10n.operationHistoryTitle,
            trailing: '${_events.length} SESSION',
            accent: t.lime,
          ),
          const SizedBox(height: 8),
          if (_events.isEmpty)
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              child: Text(
                l10n.moduleNoTrackedChanges,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
            )
          else
            for (final event in _events.take(12)) ...[
              _buildHistoryRow(
                t: t,
                title: event.action,
                detail: event.detail,
                summary:
                    '${event.successCount} OK / ${event.failedCount} FAILED',
                time: event.timestamp,
                accent: event.failedCount == 0
                    ? t.lime
                    : (event.successCount > 0 ? t.orange : t.error),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 12),
          TerminalSectionBar(
            title: l10n.priceHistoryTitle,
            trailing: '${timeline.length} ITEMS',
            accent: t.cobalt,
          ),
          const SizedBox(height: 8),
          if (timeline.isEmpty)
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              child: Text(
                l10n.moduleNoTrackedChanges,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
            )
          else
            for (final record in timeline) ...[
              _buildHistoryRow(
                t: t,
                title: record.supportItemNumber,
                detail: record.supportItemName,
                summary:
                    '\$${record.customPrice?.toStringAsFixed(2) ?? '-'} • ${record.source.toUpperCase()}',
                time: record.effectiveTimestamp!,
                accent: t.cobalt,
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }

  Widget _buildHistoryRow({
    required TerminalThemeContext t,
    required String title,
    required String detail,
    required String summary,
    required DateTime time,
    required Color accent,
  }) {
    final stamp =
        '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')} '
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: accent,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                stamp,
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w600,
                  color: t.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            detail,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.display(size: 13, weight: FontWeight.w700, color: t.text),
          ),
          const SizedBox(height: 4),
          Text(
            summary,
            style: t
                .mono(size: 10, weight: FontWeight.w700, color: t.muted)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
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
}

class _BulkEvent {
  final String action;
  final String detail;
  final int successCount;
  final int failedCount;
  final DateTime timestamp;

  const _BulkEvent({
    required this.action,
    required this.detail,
    required this.successCount,
    required this.failedCount,
    required this.timestamp,
  });
}
