import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/earnings/viewmodels/earnings_viewmodel.dart';
import 'package:carenest/app/features/earnings/models/earnings_data.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';

import 'package:carenest/app/features/earnings/services/employee_invoice_service.dart';
import 'package:carenest/app/features/auth/providers/user_provider.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

/// Colours for the period toggle's track and one of its halves.
///
/// The track was `onPrimary`, which is #1a1a1a in light mode, while the
/// unselected half is transparent and labels with `onSurface`, also #1a1a1a.
/// The inactive Weekly/Monthly option was near-black text on a near-black track
/// and was not visible at all. Public so a test can assert the pairing rather
/// than the pixels, the same reasoning as resolveActionButtonColors.
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

({Color track, Color fill, Color label}) resolveEarningsToggleColors(
  ColorScheme colorScheme,
  bool isSelected,
) => (
  // Surface, so the transparent unselected half has something readable behind
  // it in both brightness modes.
  track: colorScheme.surface,
  // Selected inverts: an onSurface fill carrying a surface label.
  fill: isSelected ? colorScheme.onSurface : Colors.transparent,
  label: isSelected ? colorScheme.surface : colorScheme.onSurface,
);

class EarningsChartHighlightNotifier extends Notifier<double?> {
  @override
  double? build() => null;

  @override
  set state(double? val) => super.state = val;
}

final earningsChartHighlightProvider =
    NotifierProvider.autoDispose<EarningsChartHighlightNotifier, double?>(
      EarningsChartHighlightNotifier.new,
    );

class _EarningsDashboardViewBody extends ConsumerWidget {
  final String? organizationId;
  final String? organizationName;

  const _EarningsDashboardViewBody({
    this.organizationId,
    this.organizationName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(earningsViewModelProvider);
    final viewModel = ref.read(earningsViewModelProvider.notifier);

    final range = _calculateRange(state.period, state.anchorDate);
    final rangeLabel = _formatRangeLabel(state.period, range.start, range.end);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: TerminalTheme.primaryFor(context),
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        centerTitle: true,
        title: Text(
          l10n?.earningsDashboardTitle ?? 'Earnings Dashboard',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.download_rounded,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            tooltip: l10n?.generatePayslip ?? 'Generate payslip',
            onPressed: () {
              final now = DateTime.now();
              final startOfMonth = DateTime(now.year, now.month, 1);
              final endOfMonth = DateTime(now.year, now.month + 1, 0);

              ref
                  .read(employeeInvoiceServiceProvider)
                  .generateAndOpenInvoice(
                    context,
                    ref.read(currentUserProvider).value?.email ?? '',
                    startOfMonth,
                    endOfMonth,
                  );
            },
          ),
        ],
      ),
      body: state.isLoading
          ? BauhausLoadingState(
              message: l10n?.loadingEarnings ?? 'Loading earnings',
            )
          : state.error != null
          ? Center(child: Text('Error: ${state.error}'))
          : LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 800;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildEarningsHero(context, state, rangeLabel),
                      const SizedBox(height: 12),
                      _buildPeriodControls(
                        context: context,
                        period: state.period,
                        rangeLabel: rangeLabel,
                        onPeriodChanged: viewModel.setPeriod,
                        onPrevious: viewModel.goToPreviousPeriod,
                        onNext: viewModel.goToNextPeriod,
                        onRefresh: viewModel.refresh,
                      ),
                      const SizedBox(height: 16),
                      _buildFinancialBreakdown(context, state),
                      const SizedBox(height: 16),
                      _buildPayoutHistory(context, state),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(
                              color: Theme.of(context).colorScheme.onSurface,
                              width: 4,
                            ),
                          ),
                        ),
                        child: Text(
                          state.period == EarningsPeriod.weekly
                              ? (l10n?.earningsHistoryThisWeek ?? 'This week')
                              : (l10n?.earningsHistoryThisMonth ??
                                    'This month'),
                          style: TerminalTheme.textTheme(context).headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 220,
                        child: _buildChart(
                          state.summary?.history ?? [],
                          context,
                          ref,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildHistoryList(
                        state.summary?.history ?? const [],
                        context,
                      ),
                      const SizedBox(height: 20),
                      _buildTaxFrequencyControls(
                        context: context,
                        value: state.taxFrequency,
                        onChanged: viewModel.setTaxFrequency,
                      ),
                      const SizedBox(height: 12),
                      _buildTaxEstimator(
                        context,
                        viewModel,
                        state.summary?.totalEarnings ?? 0,
                        state.taxFrequency,
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  /// Stitch earnings hero: hard-shadowed HUD with the cycle total, period
  /// caption and hours logged.
  Widget _buildEarningsHero(
    BuildContext context,
    dynamic state,
    String rangeLabel,
  ) {
    final t = TerminalTheme.forContext(context);
    final summary = state.summary;
    final currency = _audCurrencyFormat();
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 2),
        boxShadow: [BoxShadow(color: t.line, offset: const Offset(4, 4))],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'EARNINGS COMMAND',
            style: t.mono(size: 11, color: t.muted, letterSpacing: 1.2),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              currency.format(summary?.totalEarnings ?? 0),
              style: t
                  .mono(size: 36, color: t.lime)
                  .copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.0,
                  ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'PERIOD: ${rangeLabel.toUpperCase()}',
            style: t.mono(size: 11, color: t.muted, letterSpacing: 0.8),
          ),
          const SizedBox(height: 2),
          Text(
            '${(summary?.totalHours ?? 0).toStringAsFixed(1)} HRS LOGGED',
            style: t.mono(size: 11, color: t.muted, letterSpacing: 0.8),
          ),
        ],
      ),
    );
  }

  /// Stitch "FINANCIAL BREAKDOWN / CURRENT CYCLE" rows. Only real fields are
  /// shown: hours @ pay rate for the cycle and the projected pay line.
  Widget _buildFinancialBreakdown(BuildContext context, dynamic state) {
    final t = TerminalTheme.forContext(context);
    final summary = state.summary;
    final projection = state.projection;
    final currency = _audCurrencyFormat();

    final rows = <(String, String, String, Color)>[
      (
        'Hours logged',
        '${(summary?.totalHours ?? 0).toStringAsFixed(1)} hrs @ ${currency.format(summary?.payRate ?? 0)}/HR',
        currency.format(summary?.totalEarnings ?? 0),
        t.lime,
      ),
      if (projection != null)
        (
          'Projected pay',
          '${projection.projectedHours.toStringAsFixed(1)} hrs scheduled',
          currency.format(projection.projectedEarnings),
          t.cobalt,
        ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'FINANCIAL BREAKDOWN',
                  style: t.display(
                    size: 13,
                    weight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.line),
                ),
                child: Text(
                  'CURRENT CYCLE',
                  style: t.mono(size: 10, color: t.muted, letterSpacing: 0.8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Container(height: 1, color: t.line),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rows[i].$1,
                        style: t.display(size: 13, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(rows[i].$2, style: t.mono(size: 11, color: t.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  rows[i].$3,
                  style: t
                      .mono(size: 15, color: rows[i].$4)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Stitch "RECENT PAYOUT HISTORY": per-period rows with hours and earnings.
  Widget _buildPayoutHistory(BuildContext context, dynamic state) {
    final t = TerminalTheme.forContext(context);
    final history = state.periodHistory;
    final currency = _audCurrencyFormat();
    final items = (history?.items ?? const []).take(5).toList();

    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'RECENT PAYOUT HISTORY',
            style: t.display(
              size: 13,
              weight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Text(
              'No payout history for this bucket.',
              style: t.mono(size: 11, color: t.muted),
            )
          else
            for (final item in items) ...[
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item.periodStart} → ${item.periodEnd}',
                          style: t.display(size: 12, weight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.hours.toStringAsFixed(1)} hrs @ ${currency.format(history?.payRate ?? 0)}/HR',
                          style: t.mono(size: 10, color: t.muted),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    currency.format(item.earnings),
                    style: t
                        .mono(size: 14, color: t.lime)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(height: 1, color: t.line),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }

  _Range _calculateRange(EarningsPeriod period, DateTime anchor) {
    final normalized = DateTime(anchor.year, anchor.month, anchor.day);
    if (period == EarningsPeriod.weekly) {
      final start = normalized.subtract(Duration(days: normalized.weekday - 1));
      final end = start.add(const Duration(days: 6));
      return _Range(start: start, end: end);
    }
    final start = DateTime(normalized.year, normalized.month, 1);
    final end = DateTime(normalized.year, normalized.month + 1, 0);
    return _Range(start: start, end: end);
  }

  String _formatRangeLabel(
    EarningsPeriod period,
    DateTime start,
    DateTime end,
  ) {
    final df = DateFormat('dd/MM');
    if (period == EarningsPeriod.weekly) {
      return '${df.format(start)} – ${df.format(end)}';
    }
    return DateFormat('MMMM yyyy').format(start);
  }

  /// Stitch design strip: "EARNINGS COMMAND" with the active period label.
  Widget _buildEarningsTelemetryStrip(BuildContext context, String rangeLabel) {
    final t = TerminalTheme.forContext(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          Container(width: 8, height: 8, color: t.lime),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'EARNINGS COMMAND',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 11,
                weight: FontWeight.w700,
                letterSpacing: 1.1,
                color: t.text,
              ),
            ),
          ),
          Flexible(
            child: Text(
              rangeLabel.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: t.mono(size: 11, color: t.muted, letterSpacing: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodControls({
    required BuildContext context,
    required EarningsPeriod period,
    required String rangeLabel,
    required void Function(EarningsPeriod period) onPeriodChanged,
    required VoidCallback onPrevious,
    required VoidCallback onNext,
    required Future<void> Function() onRefresh,
  }) {
    // Custom Bauhaus inspired toggle
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RefreshIndicator(
          // The only explicit escape hatch to fresh data; everything else is
          // served from cache.
          onRefresh: onRefresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                      width: 2,
                    ),
                    boxShadow: const [],
                    color: resolveEarningsToggleColors(
                      Theme.of(context).colorScheme,
                      true,
                    ).track,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildToggleItem(
                        context: context,
                        label: AppLocalizations.of(context)!.weeklyToggle,
                        isSelected: period == EarningsPeriod.weekly,
                        onTap: () => onPeriodChanged(EarningsPeriod.weekly),
                      ),
                      Container(
                        width: 2,
                        height: 40,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      _buildToggleItem(
                        context: context,
                        label: AppLocalizations.of(context)!.monthlyToggle,
                        isSelected: period == EarningsPeriod.monthly,
                        onTap: () => onPeriodChanged(EarningsPeriod.monthly),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildNavButton(context, Icons.arrow_back, onPrevious),
                    const SizedBox(width: 8),
                    Text(
                      rangeLabel.toUpperCase(),
                      style: TerminalTheme.textTheme(context).headlineMedium
                          ?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                    ),
                    const SizedBox(width: 8),
                    _buildNavButton(context, Icons.arrow_forward, onNext),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildToggleItem({
    required BuildContext context,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colors = resolveEarningsToggleColors(
      Theme.of(context).colorScheme,
      isSelected,
    );
    return InkWell(
      onTap: onTap,
      child: Container(
        color: colors.fill,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Text(
          label,
          style: TerminalTheme.textTheme(
            context,
          ).titleMedium?.copyWith(color: colors.label),
        ),
      ),
    );
  }

  Widget _buildNavButton(
    BuildContext context,
    IconData icon,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
          color: Theme.of(context).colorScheme.surface,
        ),
        child: Icon(
          icon,
          size: 20,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _buildTaxFrequencyControls({
    required BuildContext context,
    required TaxFrequency value,
    required void Function(TaxFrequency frequency) onChanged,
  }) {
    String label(TaxFrequency f) {
      switch (f) {
        case TaxFrequency.weekly:
          return AppLocalizations.of(context)!.taxFreqWeekly;
        case TaxFrequency.fortnightly:
          return AppLocalizations.of(context)!.taxFreqFortnightly;
        case TaxFrequency.monthly:
          return AppLocalizations.of(context)!.taxFreqMonthly;
        case TaxFrequency.annually:
          return AppLocalizations.of(context)!.taxFreqAnnually;
      }
    }

    return Row(
      children: [
        Text(
          AppLocalizations.of(context)!.taxFrequencyLabel,
          style: TerminalTheme.textTheme(context).headlineMedium?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(
              color: Theme.of(context).colorScheme.onSurface,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(0),
            boxShadow: const [],
            color: Theme.of(context).colorScheme.surface,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<TaxFrequency>(
              value: value,
              icon: Icon(
                Icons.arrow_drop_down,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              dropdownColor: Theme.of(context).colorScheme.surface,
              onChanged: (v) {
                if (v == null) return;
                onChanged(v);
              },
              items: TaxFrequency.values
                  .map(
                    (f) => DropdownMenuItem(
                      value: f,
                      child: Text(
                        label(f).toUpperCase(),
                        style: TerminalTheme.textTheme(context).bodyMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
    EarningsSummary summary,
    BuildContext context, {
    required String title,
    String? periodLabel,
  }) {
    final currencyFormat = _audCurrencyFormat();
    final t = TerminalTheme.forContext(context);

    // Stitch earnings hero: hard-shadowed HUD panel, mono readouts,
    // period caption under the big amount.
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 2),
        boxShadow: [BoxShadow(color: t.line, offset: const Offset(4, 4))],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: t.mono(size: 11, color: t.muted, letterSpacing: 1.2),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              currencyFormat.format(summary.totalEarnings),
              style: t
                  .mono(size: 34, color: t.lime)
                  .copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.0,
                  ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context)!.totalEarningsTitle.toUpperCase(),
            style: t.mono(size: 10, color: t.muted, letterSpacing: 1.0),
          ),
          if (periodLabel != null) ...[
            const SizedBox(height: 2),
            Text(
              'PERIOD: ${periodLabel.toUpperCase()}',
              style: t.mono(size: 10, color: t.muted, letterSpacing: 1.0),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 14),
          Container(height: 1, color: t.line),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${summary.totalHours.toStringAsFixed(1)} ${AppLocalizations.of(context)!.hoursAbbrev} LOGGED',
                      style: t.mono(size: 12, color: t.text),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppLocalizations.of(context)!.payRateTitle(
                        currencyFormat.format(summary.payRate),
                        summary.payType == 'Hourly' ? 'HR' : 'YR',
                      ),
                      style: t.mono(size: 11, color: t.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.primaryContainer,
                  border: Border.all(color: t.line),
                ),
                child: Text(
                  AppLocalizations.of(context)!.activeCaps,
                  style: t.mono(
                    size: 11,
                    color: t.onPrimaryContainer,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProjectedPayCard(
    ProjectedEarnings projection,
    BuildContext context,
  ) {
    final currencyFormat = _audCurrencyFormat();

    return Container(
      decoration: BauhausDesign.cardDecorationFor(
        context,
      ).copyWith(color: Theme.of(context).colorScheme.surface),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.trending_up,
                color: TerminalTheme.secondaryFor(context),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppLocalizations.of(context)!.projectedPayUpcoming,
                  style: TerminalTheme.textTheme(context).headlineMedium
                      ?.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                currencyFormat.format(projection.projectedEarnings),
                style: TerminalTheme.textTheme(context).displayMedium?.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: TerminalTheme.secondaryFor(context),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  '${projection.projectedHours.toStringAsFixed(1)} ${AppLocalizations.of(context)!.hoursAbbrev} ${AppLocalizations.of(context)!.scheduledSuffix}',
                  style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          if (projection.breakdown.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              AppLocalizations.of(context)!.upcomingShifts,
              style: TerminalTheme.textTheme(context).headlineMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...projection.breakdown
                .take(3)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat(
                            'MMM dd',
                          ).format(DateTime.parse(item.date)),
                          style: TerminalTheme.textTheme(context).bodyMedium
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                        Text(
                          '${item.hours} ${AppLocalizations.of(context)!.hoursAbbrev}',
                          style: TerminalTheme.textTheme(context).labelLarge
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Widget _buildChart(
    List<EarningsHistoryItem> history,
    BuildContext context,
    WidgetRef ref,
  ) {
    if (history.isEmpty) {
      return Center(
        child: Text(
          AppLocalizations.of(context)!.noDataForChart,
          style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      );
    }

    final spots = history
        .asMap()
        .entries
        .map((entry) => FlSpot(entry.key.toDouble(), entry.value.earnings))
        .toList();
    final maxEarnings = spots
        .map((spot) => spot.y)
        .fold<double>(0.0, (prev, next) => next > prev ? next : prev);
    final maxY = math.max(1, maxEarnings * 1.2).toDouble();
    final highlighted = ref.watch(earningsChartHighlightProvider);
    final displayValue = highlighted ?? maxEarnings;
    final notifier = ref.read(earningsChartHighlightProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colorScheme.inverseSurface,
            colorScheme.inverseSurface.withValues(alpha: 0.82),
          ],
        ),
        boxShadow: const [],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(
                left: 12,
                right: 12,
                bottom: 12,
                top: 16,
              ),
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxY,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 &&
                              value.toInt() < history.length) {
                            final date = DateTime.parse(
                              history[value.toInt()].date,
                            );
                            return Text(
                              DateFormat('dd').format(date),
                              style: TerminalTheme.textTheme(context).labelSmall
                                  ?.copyWith(
                                    color: colorScheme.onInverseSurface
                                        .withValues(alpha: 0.7),
                                    fontSize: 10,
                                  ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    getTouchedSpotIndicator: (barData, spotIndexes) =>
                        spotIndexes
                            .map(
                              (index) => TouchedSpotIndicatorData(
                                FlLine(
                                  color: colorScheme.onInverseSurface
                                      .withValues(alpha: 0.3),
                                  strokeWidth: 1,
                                ),
                                const FlDotData(show: false),
                              ),
                            )
                            .toList(),
                    touchSpotThreshold: 30,
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => colorScheme.inverseSurface,
                      getTooltipItems: (spots) => spots
                          .map(
                            (spot) => LineTooltipItem(
                              'AUD ${spot.y.toStringAsFixed(0)}',
                              TextStyle(
                                color: colorScheme.onInverseSurface,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    touchCallback: (event, response) {
                      final spot = response?.lineBarSpots?.first;
                      if (spot != null) {
                        notifier.state = spot.y;
                        return;
                      }
                      if (event is FlPanEndEvent ||
                          event is FlTapUpEvent ||
                          event is FlLongPressEnd) {
                        notifier.state = null;
                      }
                    },
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: colorScheme.error,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            colorScheme.error.withValues(alpha: 0.2),
                            colorScheme.error.withValues(alpha: 0.8),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      shadow: Shadow(
                        blurRadius: 0,
                        color: colorScheme.error.withValues(alpha: 0.6),
                        offset: Offset(4, 4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 16,
            top: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'EXPENSES',
                  style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
                    color: colorScheme.onInverseSurface.withValues(alpha: 0.7),
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'AUD ${displayValue.toStringAsFixed(0)}',
                  style: TerminalTheme.textTheme(context).headlineSmall
                      ?.copyWith(
                        color: colorScheme.onInverseSurface,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList(
    List<EarningsHistoryItem> history,
    BuildContext context,
  ) {
    if (history.isEmpty) return const SizedBox.shrink();
    final currencyFormat = _audCurrencyFormat();

    return Container(
      decoration: BauhausDesign.cardDecorationFor(context),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: history
            .map(
              (item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        DateFormat(
                          'EEE, MMM d',
                        ).format(DateTime.parse(item.date)).toUpperCase(),
                        style: TerminalTheme.textTheme(context).labelLarge
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${item.hours.toStringAsFixed(1)}${AppLocalizations.of(context)!.hoursAbbrev.toUpperCase()}',
                      style: TerminalTheme.textTheme(context).bodyMedium,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      currencyFormat.format(item.earnings),
                      style: TerminalTheme.textTheme(context).bodyMedium
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: TerminalTheme.primaryFor(context),
                          ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildPayHistory(
    EarningsPeriodHistory? history,
    BuildContext context,
  ) {
    if (history == null || history.items.isEmpty) {
      return const SizedBox.shrink();
    }
    final currencyFormat = _audCurrencyFormat();
    final isWeekly = history.bucket == 'week';

    String labelForItem(EarningsPeriodHistoryItem item) {
      final start = DateTime.tryParse(item.periodStart);
      final end = DateTime.tryParse(item.periodEnd);
      if (start == null) return item.periodStart;
      if (!isWeekly) return DateFormat('MMM yyyy').format(start).toUpperCase();
      if (end == null) return DateFormat('dd/MM').format(start).toUpperCase();
      return '${DateFormat('dd/MM').format(start)} – ${DateFormat('dd/MM').format(end)}'
          .toUpperCase();
    }

    return Container(
      decoration: BauhausDesign.cardDecorationFor(context),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context)!.payHistoryTitle,
            style: TerminalTheme.textTheme(context).headlineMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          ...history.items.reversed
              .take(8)
              .map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          labelForItem(item),
                          style: TerminalTheme.textTheme(context).bodyMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${item.hours.toStringAsFixed(1)}H',
                        style: TerminalTheme.textTheme(context).bodyMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        currencyFormat.format(item.earnings),
                        style: TerminalTheme.textTheme(context).bodyMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildTaxEstimator(
    BuildContext context,
    EarningsViewModel viewModel,
    double periodEarnings,
    TaxFrequency frequency,
  ) {
    final currencyFormat = _audCurrencyFormat();
    String frequencyLabel;
    switch (frequency) {
      case TaxFrequency.weekly:
        frequencyLabel = AppLocalizations.of(context)!.taxFreqWeekly;
        break;
      case TaxFrequency.fortnightly:
        frequencyLabel = AppLocalizations.of(context)!.taxFreqFortnightly;
        break;
      case TaxFrequency.monthly:
        frequencyLabel = AppLocalizations.of(context)!.taxFreqMonthly;
        break;
      case TaxFrequency.annually:
        frequencyLabel = AppLocalizations.of(context)!.taxFreqAnnually;
        break;
    }
    final estimated = viewModel.calculateTax(periodEarnings, frequency);

    return Container(
      decoration: BauhausDesign.cardDecorationFor(context),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(
              context,
            )!.taxEstimatorTitle(frequencyLabel.toUpperCase()),
            style: TerminalTheme.textTheme(context).headlineMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context)!.taxEstimatorSubtitle,
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          _buildTaxRow(
            context,
            AppLocalizations.of(context)!.grossIncome,
            estimated['gross']!,
            currencyFormat,
            isBold: true,
          ),
          Divider(color: Theme.of(context).colorScheme.onSurface, thickness: 1),
          _buildTaxRow(
            context,
            AppLocalizations.of(context)!.estimatedTax,
            estimated['tax']!,
            currencyFormat,
            color: TerminalTheme.errorFor(context),
          ),
          Divider(color: Theme.of(context).colorScheme.onSurface, thickness: 1),
          _buildTaxRow(
            context,
            AppLocalizations.of(context)!.netPay,
            estimated['net']!,
            currencyFormat,
            color: TerminalTheme.primaryFor(context),
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget _buildTaxRow(
    BuildContext context,
    String label,
    double value,
    NumberFormat format, {
    Color? color,
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label.toUpperCase(),
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            ),
          ),
          Text(
            format.format(value),
            style: TerminalTheme.textTheme(context).bodyLarge?.copyWith(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: color ?? Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  NumberFormat _audCurrencyFormat() {
    return NumberFormat.currency(locale: 'en_AU', symbol: 'AUD ');
  }
}

class _Range {
  final DateTime start;
  final DateTime end;

  const _Range({required this.start, required this.end});
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [EarningsDashboardView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class EarningsDashboardView extends StatelessWidget {
  final String? organizationId;
  final String? organizationName;

  const EarningsDashboardView({
    super.key,
    this.organizationId,
    this.organizationName,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _EarningsDashboardViewBody(
        organizationId: organizationId,
        organizationName: organizationName,
      ),
    );
  }
}
