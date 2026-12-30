import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/core/providers/organization_provider.dart';
import 'package:carenest/app/features/client_portal/views/client_invoice_detail_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/viewmodels/payment_viewmodel.dart';
import 'package:carenest/app/features/invoice/viewmodels/stripe_dashboard_viewmodel.dart';
import 'package:carenest/app/shared/utils/user_messages.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

/// In-app Stripe revenue dashboard for organisation billing staff.
///
/// Read-only overview of the linked Stripe account (health, balance, payouts,
/// revenue, payments, refunds/disputes), plus a dev-gated refund action.
/// Opened from Payment Settings' "View Stripe Dashboard" button.
class StripeDashboardView extends ConsumerStatefulWidget {
  const StripeDashboardView({super.key});

  @override
  ConsumerState<StripeDashboardView> createState() =>
      _StripeDashboardViewState();
}

class _StripeDashboardViewState extends ConsumerState<StripeDashboardView>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final orgId = _resolveOrganizationId();
      if (orgId != null) _invalidateAll(orgId);
    }
  }

  String? _resolveOrganizationId() {
    final fromOrg = ref.read(organizationProvider).currentOrganization?.id;
    if (fromOrg != null && fromOrg.trim().isNotEmpty) return fromOrg.trim();
    try {
      final fromProvider = ref.read(app_providers.organizationIdProvider);
      if (fromProvider != null && fromProvider.trim().isNotEmpty) {
        return fromProvider.trim();
      }
    } catch (_) {}
    try {
      final fromPrefs = ref
          .read(app_providers.sharedPreferencesProvider)
          .getOrganizationId();
      if (fromPrefs != null && fromPrefs.trim().isNotEmpty) {
        return fromPrefs.trim();
      }
    } catch (_) {}
    return null;
  }

  void _invalidateAll(String organizationId) {
    ApiMethod.invalidateResponseCache(const ['billing/dashboard/']);
    ref.invalidate(stripeDashboardOverviewProvider(organizationId));
    ref.invalidate(stripeDashboardBalanceProvider(organizationId));
    ref.invalidate(stripeDashboardPayoutsProvider(organizationId));
    ref.invalidate(stripeDashboardRevenueProvider(organizationId));
    ref.invalidate(stripeDashboardPaymentsProvider(organizationId));
    ref.invalidate(stripeDashboardRiskProvider(organizationId));
  }

  Future<void> _refresh(String organizationId) async {
    _invalidateAll(organizationId);
    try {
      await ref.read(stripeDashboardOverviewProvider(organizationId).future);
    } catch (_) {
      if (mounted) {
        showErrorSnack(
          context,
          AppLocalizations.of(context)!.stripeDashboardRefreshFailed,
        );
      }
    }
  }

  String _money(dynamic amount, [String currency = 'AUD']) {
    final value = double.tryParse('$amount') ?? 0;
    final symbol = currency.toUpperCase() == 'AUD' ? '\$' : '$currency ';
    return '$symbol${value.toStringAsFixed(2)}';
  }

  String _moneyCompact(dynamic amount) {
    final value = double.tryParse('$amount') ?? 0;
    return '\$${NumberFormat('#,##0.00').format(value)}';
  }

  String _extractPrimaryAmount(dynamic entries) {
    final list = (entries as List?) ?? [];
    final aud = list.cast<Map?>().firstWhere(
      (e) => '${e?['currency']}'.toUpperCase() == 'AUD',
      orElse: () => list.isNotEmpty ? list.first : null,
    );
    if (aud == null) return '\$0.00';
    return _moneyCompact(aud['amount']);
  }

  String _formatDateLabel(dynamic raw) {
    if (raw == null) return '—';
    final parsed = DateTime.tryParse('$raw');
    if (parsed != null) {
      return DateFormat('dd MMM yyyy').format(parsed.toLocal()).toUpperCase();
    }
    return '$raw'.split('T').first.toUpperCase();
  }

  Color _statusColor(TerminalThemeContext t, String status) {
    switch (status.toLowerCase()) {
      case 'paid':
      case 'succeeded':
        return t.lime;
      case 'partial':
      case 'pending':
      case 'in_transit':
        return t.orange;
      case 'overdue':
      case 'failed':
      case 'needs_response':
      case 'lost':
        return t.error;
      default:
        return t.muted;
    }
  }

  String _statusLabel(AppLocalizations l10n, String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return l10n.stripePaid;
      case 'partial':
        return l10n.stripePartial;
      case 'pending':
        return l10n.stripePendingStatus;
      case 'overdue':
        return l10n.stripeOverdue;
      case 'refunded':
        return l10n.stripeRefunded;
      case 'in_transit':
        return 'IN TRANSIT';
      default:
        return status.replaceAll('_', ' ').toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final organizationId = _resolveOrganizationId();

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.stripeDashboardTitle,
        centerTitle: false,
        actions: [
          if (organizationId != null)
            IconButton(
              tooltip: l10n.retryButton,
              icon: Icon(Icons.refresh_sharp, color: t.onPrimary, size: 20),
              onPressed: () => _refresh(organizationId),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              widthFactor: 1,
              child: Text(
                'SYS // LIVE',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.onPrimary.withValues(alpha: 0.78),
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
      body: organizationId == null
          ? Padding(
              padding: const EdgeInsets.all(14),
              child: TerminalNoticeBanner(
                message: l10n.stripeDashboardRefreshFailed,
                isError: true,
              ),
            )
          : RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: () => _refresh(organizationId),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeroBanner(context, t, l10n, organizationId),
                    const SizedBox(height: 12),
                    _buildKpiStrip(t, l10n, organizationId),
                    const SizedBox(height: 14),
                    _buildOverviewSection(context, t, l10n, organizationId),
                    const SizedBox(height: 14),
                    _buildRevenueSection(t, l10n, organizationId),
                    const SizedBox(height: 14),
                    _buildPayoutsSection(t, l10n, organizationId),
                    const SizedBox(height: 14),
                    _buildPaymentsSection(context, t, l10n, organizationId),
                    const SizedBox(height: 14),
                    _buildRiskSection(context, t, l10n, organizationId),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeroBanner(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    String organizationId,
  ) {
    final overview = ref.watch(stripeDashboardOverviewProvider(organizationId));
    final org = ref.read(organizationProvider).currentOrganization;
    final data = overview.asData?.value;
    final charges = data?['chargesEnabled'] == true;
    final payouts = data?['payoutsEnabled'] == true;
    final isLive = charges && payouts;
    final hasErr = overview.hasError;
    final accent = isLive
        ? t.lime
        : (hasErr ? t.error : (data == null ? t.secondary : t.orange));
    final bg = isLive ? t.primaryContainer : t.panel;
    final titleColor = isLive ? t.onPrimaryContainer : accent;
    final businessName = (data?['businessName'] as String?)?.trim();
    final displayBiz = (businessName != null && businessName.isNotEmpty)
        ? businessName
        : (org?.name.trim().isNotEmpty == true ? org!.name.trim() : null);
    final acctId = org?.stripeAccountId?.trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: accent, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 9, height: 9, color: titleColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isLive
                      ? 'LIVE PAYOUTS'
                      : (hasErr
                            ? 'STATUS UNAVAILABLE'
                            : (data == null
                                  ? 'CHECKING ACCOUNT'
                                  : 'ACTION REQUIRED')),
                  style: t.display(
                    size: 16,
                    weight: FontWeight.w800,
                    color: titleColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            [
              if (displayBiz != null) displayBiz.toUpperCase(),
              if (acctId != null && acctId.isNotEmpty) acctId.toUpperCase(),
              if (displayBiz == null && (acctId == null || acctId.isEmpty))
                l10n.stripeDashboardSubtitle.toUpperCase(),
            ].join('  •  '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t
                .mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: isLive
                      ? t.onPrimaryContainer.withValues(alpha: 0.9)
                      : t.text,
                  letterSpacing: 0.5,
                )
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiStrip(
    TerminalThemeContext t,
    AppLocalizations l10n,
    String organizationId,
  ) {
    final balance = ref.watch(stripeDashboardBalanceProvider(organizationId));
    final revenue = ref.watch(stripeDashboardRevenueProvider(organizationId));

    final availableVal = balance.asData != null
        ? _extractPrimaryAmount(balance.asData!.value['available'])
        : (balance.hasError ? 'ERR' : '—');
    final pendingVal = balance.asData != null
        ? _extractPrimaryAmount(balance.asData!.value['pending'])
        : (balance.hasError ? 'ERR' : '—');
    final volumeVal = revenue.asData != null
        ? _moneyCompact(revenue.asData!.value['total'])
        : (revenue.hasError ? 'ERR' : '—');

    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _kpiCell(t, l10n.stripeAvailable, availableVal, t.lime),
            Container(width: 1, color: t.line),
            _kpiCell(t, l10n.stripePending, pendingVal, t.orange),
            Container(width: 1, color: t.line),
            _kpiCell(t, '30D VOLUME', volumeVal, t.text),
          ],
        ),
      ),
    );
  }

  Widget _kpiCell(
    TerminalThemeContext t,
    String label,
    String value,
    Color valueColor,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 9,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: t
                    .mono(
                      size: 13.5,
                      weight: FontWeight.w800,
                      color: valueColor,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadingBox(TerminalThemeContext t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Center(
        heightFactor: 1,
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2, color: t.lime),
        ),
      ),
    );
  }

  Widget _errorBox(
    TerminalThemeContext t,
    Object error,
    VoidCallback onRetry,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalNoticeBanner(
          message: friendlyStripeError(error),
          isError: true,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TerminalActionButton(
            label: l10n.retryButton,
            icon: Icons.refresh_sharp,
            outlined: true,
            expand: false,
            height: 36,
            borderColor: t.error,
            foreground: t.error,
            onPressed: onRetry,
          ),
        ),
      ],
    );
  }

  // ---------- section 1: account health ----------

  Widget _buildOverviewSection(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    String organizationId,
  ) {
    final overview = ref.watch(stripeDashboardOverviewProvider(organizationId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '01 // ${l10n.stripeAccountHealth}',
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        overview.when(
          loading: () => _loadingBox(t),
          error: (e, _) => _errorBox(
            t,
            e,
            () =>
                ref.invalidate(stripeDashboardOverviewProvider(organizationId)),
            l10n,
          ),
          data: (data) {
            final charges = data['chargesEnabled'] == true;
            final payouts = data['payoutsEnabled'] == true;
            final details = data['detailsSubmitted'] == true;
            final requirements =
                (data['requirementsDue'] as List?)?.cast<Map>() ?? [];
            return TerminalPanel(
              color: t.panel,
              borderColor: t.line,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TerminalStatusChip(
                        label: charges
                            ? l10n.stripeChargesEnabled
                            : l10n.stripeChargesDisabled,
                        color: charges ? t.lime : t.error,
                        showLed: true,
                      ),
                      TerminalStatusChip(
                        label: payouts
                            ? l10n.stripePayoutsEnabled
                            : l10n.stripePayoutsDisabled,
                        color: payouts ? t.lime : t.orange,
                        showLed: true,
                      ),
                      TerminalStatusChip(
                        label: details
                            ? l10n.stripeDetailsDone
                            : l10n.stripeDetailsPending,
                        color: details ? t.lime : t.orange,
                        showLed: true,
                      ),
                    ],
                  ),
                  if (requirements.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Divider(color: t.line, height: 1, thickness: 1),
                    const SizedBox(height: 10),
                    Text(
                      l10n.stripeRequirementsTitle.toUpperCase(),
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.orange,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final req in requirements)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Container(width: 6, height: 6, color: t.orange),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${req['label'] ?? req['code']}',
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w600,
                                  color: t.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 10),
                    TerminalActionButton(
                      label: l10n.stripeCompleteVerification,
                      icon: Icons.verified_user_outlined,
                      background: t.orange,
                      onPressed: () => _relaunchOnboarding(organizationId),
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    Text(
                      l10n.stripeRequirementsNone,
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _relaunchOnboarding(String organizationId) async {
    try {
      final url = await ref
          .read(paymentViewModelProvider.notifier)
          .createOnboardingLink(organizationId);
      final uri = Uri.tryParse(url);
      if (uri == null ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not launch Stripe URL');
      }
      if (mounted) {
        showInfoSnack(
          context,
          AppLocalizations.of(context)!.stripeVerificationLaunched,
        );
      }
    } catch (e) {
      if (mounted) showErrorSnack(context, friendlyStripeError(e));
    }
  }

  // ---------- section 2: revenue chart ----------

  Widget _buildRevenueSection(
    TerminalThemeContext t,
    AppLocalizations l10n,
    String organizationId,
  ) {
    final revenue = ref.watch(stripeDashboardRevenueProvider(organizationId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '02 // ${l10n.stripeRevenue30d}',
          trailing: 'LAST 30 DAYS',
          accent: t.secondary,
        ),
        const SizedBox(height: 8),
        revenue.when(
          loading: () => _loadingBox(t),
          error: (e, _) => _errorBox(
            t,
            e,
            () =>
                ref.invalidate(stripeDashboardRevenueProvider(organizationId)),
            l10n,
          ),
          data: (data) {
            final series = (data['series'] as List? ?? []).cast<Map>();
            final maxY = series.fold<double>(
              0,
              (m, e) => (double.tryParse('${e['total']}') ?? 0) > m
                  ? (double.tryParse('${e['total']}') ?? 0)
                  : m,
            );
            return TerminalPanel(
              color: t.panel,
              borderColor: t.line,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          _money(data['total'], '${data['currency'] ?? 'AUD'}'),
                          style: t
                              .mono(
                                size: 22,
                                weight: FontWeight.w800,
                                color: t.lime,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ),
                      Text(
                        '${data['invoiceCount'] ?? 0} '
                        '${l10n.stripeRevenueInvoices.toUpperCase()}',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 170,
                    child: BarChart(
                      BarChartData(
                        maxY: maxY <= 0 ? 10 : maxY * 1.15,
                        barTouchData: BarTouchData(
                          enabled: true,
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => t.bg,
                            tooltipBorder: BorderSide(color: t.lime, width: 1),
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              return BarTooltipItem(
                                '\$${rod.toY.toStringAsFixed(2)}',
                                t.mono(
                                  size: 10,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                ),
                              );
                            },
                          ),
                        ),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (_) =>
                              FlLine(color: t.line, strokeWidth: 1),
                        ),
                        borderData: FlBorderData(
                          show: true,
                          border: Border(
                            bottom: BorderSide(color: t.line, width: 1),
                          ),
                        ),
                        titlesData: FlTitlesData(
                          show: true,
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 22,
                              getTitlesWidget: (value, _) {
                                final i = value.toInt();
                                if (i < 0 || i >= series.length || i % 5 != 0) {
                                  return const SizedBox.shrink();
                                }
                                final raw = '${series[i]['date'] ?? ''}';
                                final day = raw.split('-');
                                final label = day.length >= 3
                                    ? '${day[2]}/${day[1]}'
                                    : raw;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 5),
                                  child: Text(
                                    label,
                                    style: t
                                        .mono(
                                          size: 8.5,
                                          weight: FontWeight.w600,
                                          color: t.muted,
                                        )
                                        .copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          for (var i = 0; i < series.length; i++)
                            BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY:
                                      double.tryParse(
                                        '${series[i]['total']}',
                                      ) ??
                                      0,
                                  color: t.lime,
                                  width: 6,
                                  borderRadius: BorderRadius.zero,
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  // ---------- section 3: payout ledger ----------

  Widget _buildPayoutsSection(
    TerminalThemeContext t,
    AppLocalizations l10n,
    String organizationId,
  ) {
    final payouts = ref.watch(stripeDashboardPayoutsProvider(organizationId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '03 // ${l10n.stripePayoutHistory}',
          trailing: 'LAST 30 DAYS',
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        payouts.when(
          loading: () => _loadingBox(t),
          error: (e, _) => _errorBox(
            t,
            e,
            () =>
                ref.invalidate(stripeDashboardPayoutsProvider(organizationId)),
            l10n,
          ),
          data: (data) {
            final list = (data['payouts'] as List? ?? []).cast<Map>();
            final bank = data['bankLabel'] as String?;
            final next = list.cast<Map?>().firstWhere(
              (p) => p?['status'] == 'pending' || p?['status'] == 'in_transit',
              orElse: () => null,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (next != null) ...[
                  TerminalPanel(
                    color: t.primaryContainer,
                    borderColor: t.lime,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.schedule_sharp,
                          size: 18,
                          color: t.onPrimaryContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.stripeNextPayout.toUpperCase(),
                                style: t.mono(
                                  size: 9.5,
                                  weight: FontWeight.w800,
                                  color: t.onPrimaryContainer,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              Text(
                                _money(next['amount'], '${next['currency']}'),
                                style: t
                                    .mono(
                                      size: 16,
                                      weight: FontWeight.w800,
                                      color: t.onPrimaryContainer,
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
                        TerminalStatusChip(
                          label: _statusLabel(l10n, '${next['status']}'),
                          color: t.orange,
                          filled: true,
                          fontSize: 9.5,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (list.isEmpty)
                  TerminalPanel(
                    color: t.panel,
                    borderColor: t.line,
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      l10n.stripeNoPayouts,
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  )
                else
                  for (final payout in list) ...[
                    _payoutCard(t, l10n, payout, bank),
                    const SizedBox(height: 8),
                  ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _payoutCard(
    TerminalThemeContext t,
    AppLocalizations l10n,
    Map payout,
    String? bankLabel,
  ) {
    final statusRaw = '${payout['status'] ?? ''}';
    final accent = _statusColor(t, statusRaw);
    return TerminalPanel(
      color: t.card,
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
                  _formatDateLabel(payout['arrivalDate']),
                  style: t
                      .mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              TerminalStatusChip(
                label: _statusLabel(l10n, statusRaw),
                color: accent,
                fontSize: 9.5,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  _money(payout['amount'], '${payout['currency'] ?? 'AUD'}'),
                  style: t
                      .mono(size: 21, weight: FontWeight.w800, color: t.text)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              if (bankLabel != null && bankLabel.trim().isNotEmpty)
                Text(
                  bankLabel.trim(),
                  style: t
                      .mono(size: 10, weight: FontWeight.w600, color: t.muted)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
            ],
          ),
          if (payout['failureMessage'] != null) ...[
            const SizedBox(height: 6),
            Text(
              '${payout['failureMessage']}',
              style: t.mono(size: 10, weight: FontWeight.w600, color: t.error),
            ),
          ],
        ],
      ),
    );
  }

  // ---------- section 4: recent payments (+ dev refund) ----------

  Widget _buildPaymentsSection(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    String organizationId,
  ) {
    final payments = ref.watch(stripeDashboardPaymentsProvider(organizationId));
    final overview = ref.watch(stripeDashboardOverviewProvider(organizationId));
    final refundsEnabled = overview.asData?.value['refundsEnabled'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '04 // ${l10n.stripeRecentPayments}',
          trailing: payments.asData != null
              ? '${payments.asData!.value.length} ITEMS'
              : null,
          accent: t.secondary,
        ),
        const SizedBox(height: 8),
        payments.when(
          loading: () => _loadingBox(t),
          error: (e, _) => _errorBox(
            t,
            e,
            () =>
                ref.invalidate(stripeDashboardPaymentsProvider(organizationId)),
            l10n,
          ),
          data: (list) {
            if (list.isEmpty) {
              return TerminalPanel(
                color: t.panel,
                borderColor: t.line,
                padding: const EdgeInsets.all(14),
                child: Text(
                  l10n.stripeNoPayments,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              );
            }
            return Column(
              children: [
                for (final payment in list) ...[
                  _paymentRow(
                    context,
                    t,
                    l10n,
                    organizationId,
                    payment,
                    refundsEnabled,
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _paymentRow(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    String organizationId,
    Map payment,
    bool refundsEnabled,
  ) {
    final statusRaw = '${payment['status'] ?? ''}';
    final accent = _statusColor(t, statusRaw);
    final canRefund =
        refundsEnabled &&
        (statusRaw == 'paid' || statusRaw == 'partial') &&
        (double.tryParse('${payment['paidAmount']}') ?? 0) > 0;
    final rawClient = '${payment['clientName'] ?? ''}'.trim();
    final clientLabel = rawClient.isNotEmpty ? rawClient : 'Client';

    return TerminalPanel(
      color: t.card,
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
                  '${payment['invoiceNumber'] ?? 'INV'} · $clientLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: _statusLabel(l10n, statusRaw),
                color: accent,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.stripePaid.toUpperCase()}: ${_money(payment['paidAmount'])} · '
                  '${l10n.stripeStatus.toUpperCase()}: ${_money(payment['balanceDue'])}',
                  style: t
                      .mono(size: 10, weight: FontWeight.w600, color: t.muted)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              Text(
                _money(payment['totalAmount']),
                style: t
                    .mono(size: 13, weight: FontWeight.w800, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          if (canRefund) ...[
            const SizedBox(height: 10),
            TerminalActionButton(
              label: l10n.stripeRefund,
              icon: Icons.undo_sharp,
              outlined: true,
              expand: false,
              height: 36,
              borderColor: t.error,
              foreground: t.error,
              onPressed: () => _showRefundDialog(
                context,
                organizationId,
                '${payment['invoiceId']}',
                '${payment['invoiceNumber']}',
                double.tryParse('${payment['paidAmount']}') ?? 0,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showRefundDialog(
    BuildContext context,
    String organizationId,
    String invoiceId,
    String invoiceNumber,
    double paidAmount,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.danger,
        icon: Icons.undo_sharp,
        title: Text('${l10n.stripeRefundTitle} $invoiceNumber'.toUpperCase()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${l10n.stripePaid.toUpperCase()}: ${_money(paidAmount)}',
              style: t
                  .mono(size: 11, weight: FontWeight.w700, color: t.muted)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
            const SizedBox(height: 10),
            BauhausTextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              label: 'REFUND AMOUNT (OPTIONAL)',
              hintText: l10n.stripeRefundAmountHint,
            ),
          ],
        ),
        actions: [
          TerminalActionButton(
            label: l10n.stripeRefundCancel,
            outlined: true,
            expand: false,
            height: 40,
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
          TerminalActionButton(
            label: l10n.stripeRefundConfirm,
            background: t.error,
            expand: false,
            height: 40,
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
        ],
      ),
    );
    final raw = controller.text.trim();
    controller.dispose();
    if (confirmed != true || !mounted) return;
    final amount = raw.isEmpty ? null : double.tryParse(raw);
    if (raw.isNotEmpty && (amount == null || amount <= 0)) {
      showErrorSnack(context, l10n.stripeRefundFailed);
      return;
    }
    try {
      await ref
          .read(stripeDashboardViewModelProvider.notifier)
          .issueRefund(
            organizationId: organizationId,
            invoiceId: invoiceId,
            amount: amount,
          );
      if (mounted) showSuccessSnack(context, l10n.stripeRefundIssued);
    } catch (e) {
      if (mounted) showErrorSnack(context, friendlyStripeError(e));
    }
  }

  // ---------- section 5: refunds & disputes ----------

  Widget _buildRiskSection(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    String organizationId,
  ) {
    final risk = ref.watch(stripeDashboardRiskProvider(organizationId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '05 // ${l10n.stripeRiskTitle}',
          accent: t.orange,
        ),
        const SizedBox(height: 8),
        risk.when(
          loading: () => _loadingBox(t),
          error: (e, _) => _errorBox(
            t,
            e,
            () => ref.invalidate(stripeDashboardRiskProvider(organizationId)),
            l10n,
          ),
          data: (data) {
            final refunds = (data['refunds'] as List? ?? []).cast<Map>();
            final disputes = (data['disputes'] as List? ?? []).cast<Map>();
            if (refunds.isEmpty && disputes.isEmpty) {
              return TerminalPanel(
                color: t.panel,
                borderColor: t.line,
                padding: const EdgeInsets.all(14),
                child: Text(
                  l10n.stripeRiskEmpty,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              );
            }
            return Column(
              children: [
                for (final item in [...disputes, ...refunds]) ...[
                  _riskRow(context, t, l10n, item),
                  const SizedBox(height: 8),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _riskRow(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    Map item,
  ) {
    final isDispute = item['kind'] == 'dispute';
    final invoiceId = item['invoiceId'] as String?;
    final statusRaw = '${item['status'] ?? ''}';
    final accent = isDispute ? t.error : t.orange;
    final refLabel = '${item['invoiceNumber'] ?? 'N/A'}';

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isDispute ? Icons.gavel_sharp : Icons.undo_sharp,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${isDispute ? 'DISPUTE' : 'REFUND'} · $refLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _money(item['amount'], '${item['currency'] ?? 'AUD'}'),
                style: t
                    .mono(size: 13, weight: FontWeight.w800, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item['reason'] ?? statusRaw}'
                  '${item['dueBy'] != null ? ' · ${l10n.stripeDisputeRespondBy} ${_formatDateLabel(item['dueBy'])}' : ''}',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: _statusLabel(l10n, statusRaw),
                color: _statusColor(t, statusRaw),
                fontSize: 9,
              ),
            ],
          ),
          if (invoiceId != null) ...[
            const SizedBox(height: 10),
            TerminalActionButton(
              label: l10n.stripeViewInvoice,
              icon: Icons.receipt_long_sharp,
              background: t.secondary,
              expand: false,
              height: 36,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ClientInvoiceDetailView(invoiceId: invoiceId),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
