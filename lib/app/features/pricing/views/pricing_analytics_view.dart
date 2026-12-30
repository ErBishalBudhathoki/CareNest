import 'package:carenest/app/features/auth/models/user_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/pricing/models/pricing_analytics_models.dart';
import 'package:carenest/app/features/pricing/providers/pricing_live_data_providers.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PricingAnalyticsView extends ConsumerStatefulWidget {
  final String adminEmail;
  final String organizationId;
  final String organizationName;

  const PricingAnalyticsView({
    super.key,
    required this.adminEmail,
    required this.organizationId,
    required this.organizationName,
  });

  @override
  ConsumerState<PricingAnalyticsView> createState() =>
      _PricingAnalyticsViewState();
}

class _PricingAnalyticsViewState extends ConsumerState<PricingAnalyticsView> {
  static const List<String> _periods = ['7D', '30D', 'QTD', 'YTD'];
  String _selectedPeriod = '30D';

  Future<void> _refresh() async {
    final orgId = widget.organizationId.trim();
    if (orgId.isEmpty) return;
    ref.invalidate(pricingOrgAnalyticsProvider(orgId));
    ref.invalidate(pricingLiveRecordsProvider(orgId));
    ref.invalidate(pricingOrgEmployeesProvider(orgId));
  }

  DateTime _periodStart(DateTime now) {
    switch (_selectedPeriod) {
      case '7D':
        return now.subtract(const Duration(days: 7));
      case 'QTD':
        final quarterMonth = ((now.month - 1) ~/ 3) * 3 + 1;
        return DateTime(now.year, quarterMonth, 1);
      case 'YTD':
        return DateTime(now.year, 1, 1);
      case '30D':
      default:
        return now.subtract(const Duration(days: 30));
    }
  }

  String _formatCompactCurrency(double amount) {
    if (amount >= 1000000) return '\$${(amount / 1000000).toStringAsFixed(1)}M';
    if (amount >= 1000) return '\$${(amount / 1000).toStringAsFixed(1)}K';
    return '\$${amount.toStringAsFixed(0)}';
  }

  String _resolveCategoryKey(PricingLiveRecord record) {
    final text =
        '${record.supportCategoryName} ${record.registrationGroupName} ${record.supportItemName}'
            .toLowerCase();
    if (text.contains('sil') || text.contains('supported independent')) {
      return 'SIL';
    }
    if (text.contains('capacity')) return 'CAPACITY';
    if (text.contains('capital')) return 'CAPITAL';
    if (text.contains('core') || text.contains('self-care')) return 'CORE';
    return 'OTHER';
  }

  List<_CategoryBarData> _buildCategoryBars(List<PricingLiveRecord> records) {
    final grouped = <String, List<PricingLiveRecord>>{};
    for (final record in records) {
      final cap = record.priceCap ?? record.standardPrice;
      if (cap <= 0) continue;
      final key = _resolveCategoryKey(record);
      grouped.putIfAbsent(key, () => []).add(record);
    }

    const orderedKeys = ['CORE', 'CAPACITY', 'CAPITAL', 'SIL', 'OTHER'];
    final bars = <_CategoryBarData>[];
    for (final key in orderedKeys) {
      final items = grouped[key];
      if (items == null || items.isEmpty) continue;
      final avgCap =
          items.fold<double>(
            0.0,
            (sum, r) => sum + (r.priceCap ?? r.standardPrice),
          ) /
          items.length;
      final avgApplied =
          items.fold<double>(
            0.0,
            (sum, r) => sum + (r.customPrice ?? r.standardPrice),
          ) /
          items.length;
      bars.add(
        _CategoryBarData(label: key, capRate: avgCap, appliedRate: avgApplied),
      );
      if (bars.length >= 4) break;
    }
    return bars;
  }

  List<_VarianceItem> _buildVarianceItems(List<PricingLiveRecord> records) {
    final items = <_VarianceItem>[];
    for (final r in records) {
      final cap = r.priceCap ?? r.standardPrice;
      final applied = r.customPrice ?? r.standardPrice;
      if (cap <= 0 || applied <= 0) continue;
      final variancePct = ((applied - cap) / cap) * 100;
      if (!r.isCustom && variancePct.abs() < 0.01) continue;
      items.add(
        _VarianceItem(
          code: r.supportItemNumber,
          name: r.supportItemName,
          cap: cap,
          applied: applied,
          variancePct: variancePct,
          exceedsCap: r.exceedsNdisCap == true || variancePct > 0.01,
          isEvening: r.supportItemName.toLowerCase().contains('evening'),
        ),
      );
    }
    items.sort(
      (a, b) => b.variancePct.abs().compareTo(a.variancePct.abs()),
    );
    return items.take(6).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final orgId = widget.organizationId.trim();
    final hasOrgContext = orgId.isNotEmpty;

    final analyticsAsync = hasOrgContext
        ? ref.watch(pricingOrgAnalyticsProvider(orgId))
        : const AsyncData<PricingAnalytics?>(null);
    final recordsAsync = hasOrgContext
        ? ref.watch(pricingLiveRecordsProvider(orgId))
        : const AsyncData<List<PricingLiveRecord>>(<PricingLiveRecord>[]);
    final employeesAsync = hasOrgContext
        ? ref.watch(pricingOrgEmployeesProvider(orgId))
        : const AsyncData<List<User>>(<User>[]);

    final isLoading =
        analyticsAsync.isLoading ||
        recordsAsync.isLoading ||
        employeesAsync.isLoading;
    final analytics = analyticsAsync.value;
    final allRecords = recordsAsync.value ?? const <PricingLiveRecord>[];
    final employees = employeesAsync.value ?? const [];

    final cutoff = _periodStart(DateTime.now());
    final periodRecords = allRecords.where((r) {
      final stamp = r.effectiveTimestamp;
      return stamp != null && !stamp.isBefore(cutoff);
    }).toList();
    final activeRecords = periodRecords.isNotEmpty ? periodRecords : allRecords;
    final usingAllFallback = periodRecords.isEmpty && allRecords.isNotEmpty;

    final pricedRecords = activeRecords
        .where((r) => (r.customPrice ?? r.standardPrice) > 0)
        .toList();
    final avgAppliedRate = pricedRecords.isEmpty
        ? 0.0
        : pricedRecords.fold<double>(
                0.0,
                (sum, r) => sum + (r.customPrice ?? r.standardPrice),
              ) /
              pricedRecords.length;

    final payRates = employees
        .map((e) => e.payRate)
        .where((rate) => rate > 0)
        .toList();
    final avgPayRate = payRates.isEmpty
        ? 0.0
        : payRates.reduce((a, b) => a + b) / payRates.length;

    final marginPct = (avgAppliedRate > 0 && avgPayRate > 0)
        ? ((avgAppliedRate - avgPayRate) / avgAppliedRate) * 100
        : (analytics?.metrics.complianceRate);

    final customWithCap = activeRecords.where((r) {
      final cap = r.priceCap ?? r.standardPrice;
      return r.isCustom && r.customPrice != null && cap > 0;
    }).toList();
    final avgVariancePct = customWithCap.isEmpty
        ? 0.0
        : customWithCap.fold<double>(0.0, (sum, r) {
                final cap = r.priceCap ?? r.standardPrice;
                return sum + (((r.customPrice! - cap) / cap) * 100);
              }) /
              customWithCap.length;

    final categoryBars = _buildCategoryBars(activeRecords);
    final varianceItems = _buildVarianceItems(activeRecords);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.pricingAnalyticsTitle,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: t.bg,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Text(
                  'NDIS // 25-26',
                  maxLines: 1,
                  softWrap: false,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.lime,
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
            if (!hasOrgContext) ...[
              TerminalNoticeBanner(
                message: l10n.orgContextMissingError,
                label: 'CTX',
              ),
              const SizedBox(height: 12),
            ],
            if (recordsAsync.hasError || analyticsAsync.hasError) ...[
              TerminalNoticeBanner(message: l10n.errorOccurred),
              const SizedBox(height: 12),
            ],
            _buildPeriodChips(t),
            const SizedBox(height: 12),
            _buildKpiStrip(
              t: t,
              isLoading: isLoading,
              avgRate: avgAppliedRate,
              hasAvgRate: pricedRecords.isNotEmpty,
              marginPct: marginPct,
              marginIsCompliance: avgPayRate <= 0 && analytics != null,
              variancePct: avgVariancePct,
              hasVariance: customWithCap.isNotEmpty,
            ),
            const SizedBox(height: 14),
            _buildCapVsAppliedPanel(
              t: t,
              isLoading: isLoading,
              bars: categoryBars,
              usingAllFallback: usingAllFallback,
            ),
            const SizedBox(height: 16),
            _buildVarianceSection(
              t: t,
              l10n: l10n,
              isLoading: isLoading,
              items: varianceItems,
            ),
            const SizedBox(height: 16),
            _buildRevenueAndCompliancePanel(
              t: t,
              l10n: l10n,
              isLoading: isLoading,
              analytics: analytics,
              totalCatalogCount: allRecords.length,
              customCount: allRecords.where((r) => r.isCustom).length,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodChips(TerminalThemeContext t) {
    return Row(
      children: [
        for (var i = 0; i < _periods.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedPeriod = _periods[i]),
              child: Container(
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _periods[i] == _selectedPeriod ? t.lime : t.panel,
                  border: Border.all(
                    color: _periods[i] == _selectedPeriod ? t.lime : t.line,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  _periods[i],
                  maxLines: 1,
                  softWrap: false,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: _periods[i] == _selectedPeriod
                        ? t.onPrimary
                        : t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildKpiStrip({
    required TerminalThemeContext t,
    required bool isLoading,
    required double avgRate,
    required bool hasAvgRate,
    required double? marginPct,
    required bool marginIsCompliance,
    required double variancePct,
    required bool hasVariance,
  }) {
    final avgRateText = isLoading || !hasAvgRate
        ? '--'
        : '\$${avgRate.toStringAsFixed(2)}';
    final marginText = isLoading || marginPct == null
        ? '--'
        : '${marginPct.toStringAsFixed(1)}%';
    final varianceSign = variancePct > 0 ? '+' : '';
    final varianceText = isLoading || !hasVariance
        ? '--'
        : '$varianceSign${variancePct.toStringAsFixed(1)}%';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _kpiTile(
              t: t,
              label: 'AVG RATE',
              value: avgRateText,
              bg: t.panel,
              borderColor: t.line,
              labelColor: t.muted,
              valueColor: t.text,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _kpiTile(
              t: t,
              label: marginIsCompliance ? 'COMPLIANCE' : 'MARGIN %',
              value: marginText,
              bg: t.primaryContainer,
              borderColor: t.lime,
              labelColor: t.onPrimaryContainer,
              valueColor: t.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _kpiTile(
              t: t,
              label: 'VARIANCE',
              value: varianceText,
              bg: t.panel,
              borderColor: t.line,
              labelColor: t.muted,
              valueColor: !hasVariance
                  ? t.muted
                  : (variancePct < 0 || variancePct > 0 ? t.orange : t.lime),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpiTile({
    required TerminalThemeContext t,
    required String label,
    required String value,
    required Color bg,
    required Color borderColor,
    required Color labelColor,
    required Color valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: labelColor,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 24,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                style: t
                    .mono(size: 20, weight: FontWeight.w800, color: valueColor)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCapVsAppliedPanel({
    required TerminalThemeContext t,
    required bool isLoading,
    required List<_CategoryBarData> bars,
    required bool usingAllFallback,
  }) {
    final maxRate = bars.fold<double>(1.0, (prev, b) {
      final candidate = b.capRate > b.appliedRate ? b.capRate : b.appliedRate;
      return candidate > prev ? candidate : prev;
    });

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '01 // CAP VS APPLIED RATE',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _legendChip(t, t.cobalt, 'STD CAP'),
              const SizedBox(width: 8),
              _legendChip(t, t.lime, 'APPLIED'),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 12),
          if (isLoading)
            LinearProgressIndicator(
              minHeight: 3,
              color: t.lime,
              backgroundColor: t.line,
            )
          else if (bars.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'NO CATEGORY RATE DATA AVAILABLE FOR THIS ORGANISATION.',
                style: t.mono(size: 10.5, weight: FontWeight.w600, color: t.muted),
              ),
            )
          else ...[
            for (var i = 0; i < bars.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _buildCategoryBarRow(t, bars[i], maxRate),
            ],
            if (usingAllFallback) ...[
              const SizedBox(height: 10),
              Text(
                'DISPLAYING FULL CATALOGUE SNAPSHOT FOR $_selectedPeriod',
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w600,
                  color: t.muted,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _legendChip(TerminalThemeContext t, Color swatch, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 9, height: 9, color: swatch),
        const SizedBox(width: 4),
        Text(
          label,
          style: t.mono(
            size: 9.5,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryBarRow(
    TerminalThemeContext t,
    _CategoryBarData bar,
    double maxRate,
  ) {
    final capFactor = (bar.capRate / maxRate).clamp(0.02, 1.0);
    final appliedFactor = (bar.appliedRate / maxRate).clamp(0.02, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                bar.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            Text(
              '\$${bar.capRate.toStringAsFixed(2)} / \$${bar.appliedRate.toStringAsFixed(2)}',
              style: t
                  .mono(size: 10.5, weight: FontWeight.w700, color: t.muted)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: t.bg,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: capFactor,
                child: Container(height: 10, color: t.cobalt),
              ),
              const SizedBox(height: 4),
              FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: appliedFactor,
                child: Container(height: 10, color: t.lime),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVarianceSection({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required bool isLoading,
    required List<_VarianceItem> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '02 // TOP VARIANCE ITEMS',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            Text(
              '${items.length} ITEMS',
              style: t
                  .mono(size: 10.5, weight: FontWeight.w700, color: t.muted)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (isLoading)
          TerminalPanel(
            color: t.card,
            borderColor: t.line,
            padding: const EdgeInsets.all(14),
            child: LinearProgressIndicator(
              minHeight: 3,
              color: t.lime,
              backgroundColor: t.line,
            ),
          )
        else if (items.isEmpty)
          TerminalPanel(
            color: t.card,
            borderColor: t.line,
            stripeColor: t.lime,
            padding: const EdgeInsets.all(14),
            child: Text(
              l10n.moduleNoTrackedChanges.toUpperCase(),
              style: t.mono(size: 11, weight: FontWeight.w700, color: t.muted),
            ),
          )
        else
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _buildVarianceCard(t, items[i]),
          ],
      ],
    );
  }

  Widget _buildVarianceCard(TerminalThemeContext t, _VarianceItem item) {
    final stripeColor = item.exceedsCap
        ? t.orange
        : (item.isEvening ? t.cobalt : t.lime);
    final badgeBg = item.exceedsCap
        ? t.orange
        : (item.isEvening ? t.cobalt : t.primaryContainer);
    final badgeFg = item.exceedsCap || item.isEvening
        ? terminalInkOn(badgeBg)
        : t.onPrimaryContainer;
    final sign = item.variancePct > 0 ? '+' : '';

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
            children: [
              Expanded(
                child: Text(
                  item.code,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(size: 11, weight: FontWeight.w700, color: t.muted)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  border: Border.all(color: stripeColor, width: 1),
                ),
                child: Text(
                  '$sign${item.variancePct.toStringAsFixed(1)}%',
                  style: t
                      .mono(size: 10.5, weight: FontWeight.w800, color: badgeFg)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.display(size: 14, weight: FontWeight.w700, color: t.text),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'CAP \$${item.cap.toStringAsFixed(2)}',
                style: t
                    .mono(size: 10.5, weight: FontWeight.w700, color: t.muted)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              const SizedBox(width: 8),
              Text(
                '->',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: stripeColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'APPLIED \$${item.applied.toStringAsFixed(2)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(size: 10.5, weight: FontWeight.w800, color: t.text)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueAndCompliancePanel({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required bool isLoading,
    required PricingAnalytics? analytics,
    required int totalCatalogCount,
    required int customCount,
  }) {
    final m = analytics?.metrics;
    final totalRevenue = m?.totalRevenue ?? 0.0;
    final customRevenue = m?.customRevenue ?? 0.0;
    final standardRevenue = m?.standardRevenue ?? 0.0;
    final ndisRevenue = m?.ndisRevenue ?? 0.0;
    final complianceRate = m?.complianceRate ??
        (totalCatalogCount == 0
            ? 0.0
            : (customCount / totalCatalogCount) * 100);
    final compliantItems = m?.compliantItems ?? 0;
    final nonCompliantItems = m?.nonCompliantItems ?? 0;

    return TerminalPanel(
      color: t.panel,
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
                  '03 // ${l10n.revenueBreakdown.toUpperCase()}',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Text(
                isLoading || totalRevenue <= 0
                    ? l10n.naLabel.toUpperCase()
                    : _formatCompactCurrency(totalRevenue),
                style: t
                    .mono(size: 11, weight: FontWeight.w800, color: t.lime)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line, width: 1),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _breakdownCell(
                      t,
                      'CUSTOM',
                      totalRevenue > 0
                          ? _formatCompactCurrency(customRevenue)
                          : '$customCount',
                      totalRevenue > 0
                          ? '${((customRevenue / totalRevenue) * 100).toStringAsFixed(0)}%'
                          : 'ITEMS',
                    ),
                  ),
                  Container(width: 1, color: t.line),
                  Expanded(
                    child: _breakdownCell(
                      t,
                      'STANDARD',
                      totalRevenue > 0
                          ? _formatCompactCurrency(standardRevenue)
                          : '${(totalCatalogCount - customCount).clamp(0, totalCatalogCount)}',
                      totalRevenue > 0
                          ? '${((standardRevenue / totalRevenue) * 100).toStringAsFixed(0)}%'
                          : 'ITEMS',
                    ),
                  ),
                  Container(width: 1, color: t.line),
                  Expanded(
                    child: _breakdownCell(
                      t,
                      'NDIS',
                      totalRevenue > 0
                          ? _formatCompactCurrency(ndisRevenue)
                          : '$totalCatalogCount',
                      totalRevenue > 0
                          ? '${((ndisRevenue / totalRevenue) * 100).toStringAsFixed(0)}%'
                          : 'TOTAL',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.moduleMetricCompliance.toUpperCase(),
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Text(
                isLoading ? '--' : '${complianceRate.toStringAsFixed(1)}%',
                style: t
                    .mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: nonCompliantItems > 0 ? t.orange : t.lime,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          TerminalProgressBar(
            value: isLoading ? 0 : complianceRate / 100,
            color: nonCompliantItems > 0 ? t.orange : t.lime,
            height: 6,
          ),
          if (m != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'COMPLIANT: $compliantItems',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                  ),
                ),
                Text(
                  'FLAGS: $nonCompliantItems',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: nonCompliantItems > 0 ? t.orange : t.lime,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _breakdownCell(
    TerminalThemeContext t,
    String label,
    String value,
    String meta,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 9,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t
                .mono(size: 14, weight: FontWeight.w800, color: t.text)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          Text(
            meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(size: 9, weight: FontWeight.w600, color: t.muted),
          ),
        ],
      ),
    );
  }
}

class _CategoryBarData {
  final String label;
  final double capRate;
  final double appliedRate;

  const _CategoryBarData({
    required this.label,
    required this.capRate,
    required this.appliedRate,
  });
}

class _VarianceItem {
  final String code;
  final String name;
  final double cap;
  final double applied;
  final double variancePct;
  final bool exceedsCap;
  final bool isEvening;

  const _VarianceItem({
    required this.code,
    required this.name,
    required this.cap,
    required this.applied,
    required this.variancePct,
    required this.exceedsCap,
    required this.isEvening,
  });
}
