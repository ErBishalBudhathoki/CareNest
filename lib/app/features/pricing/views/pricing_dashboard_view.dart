import 'package:carenest/app/features/auth/models/user_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/pricing/models/pricing_analytics_models.dart';
import 'package:carenest/app/features/pricing/providers/pricing_live_data_providers.dart';
import 'package:carenest/app/features/pricing/views/bulk_operations_view.dart';
import 'package:carenest/app/features/pricing/views/employee_pay_rate_view.dart';
import 'package:carenest/app/features/pricing/views/ndis_pricing_management_view.dart';
import 'package:carenest/app/features/pricing/views/price_history_view.dart';
import 'package:carenest/app/features/pricing/views/pricing_analytics_view.dart';
import 'package:carenest/app/features/pricing/views/pricing_configuration_view.dart';
import 'package:carenest/app/features/pricing/views/service_rate_management_view.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Main Pricing Dashboard — Dark Kinetic Terminal hub wired to live Riverpod
/// pricing records, employee rates, and analytics telemetry.
class PricingDashboardView extends ConsumerStatefulWidget {
  final String adminEmail;
  final String organizationId;
  final String organizationName;

  const PricingDashboardView({
    super.key,
    required this.adminEmail,
    required this.organizationId,
    required this.organizationName,
  });

  @override
  ConsumerState<PricingDashboardView> createState() =>
      _PricingDashboardViewState();
}

class _PricingDashboardViewState extends ConsumerState<PricingDashboardView> {
  Future<void> _refresh() async {
    final orgId = widget.organizationId.trim();
    if (orgId.isEmpty) return;
    ref.invalidate(pricingLiveRecordsProvider(orgId));
    ref.invalidate(pricingOrgEmployeesProvider(orgId));
    ref.invalidate(pricingOrgAnalyticsProvider(orgId));
  }

  String _formatSyncStamp(List<PricingLiveRecord> records) {
    DateTime? latest;
    for (final r in records) {
      final stamp = r.effectiveTimestamp;
      if (stamp != null && (latest == null || stamp.isAfter(latest))) {
        latest = stamp;
      }
    }
    final dt = (latest ?? DateTime.now()).toLocal();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return 'SYNC // $hh:$mm';
  }

  void _navigateTo(String route) {
    final admin = widget.adminEmail;
    final orgId = widget.organizationId;
    final orgName = widget.organizationName;

    Widget destination;
    switch (route) {
      case 'ndis':
        destination = NdisPricingManagementView(
          adminEmail: admin,
          organizationId: orgId,
          organizationName: orgName,
        );
        break;
      case 'service_rates':
        destination = ServiceRateManagementView(
          adminEmail: admin,
          organizationId: orgId,
          organizationName: orgName,
        );
        break;
      case 'employee_rates':
        destination = EmployeePayRateView(
          organizationId: orgId,
          adminEmail: admin,
        );
        break;
      case 'bulk':
        destination = BulkOperationsView(
          adminEmail: admin,
          organizationId: orgId,
          organizationName: orgName,
        );
        break;
      case 'analytics':
        destination = PricingAnalyticsView(
          adminEmail: admin,
          organizationId: orgId,
          organizationName: orgName,
        );
        break;
      case 'history':
        destination = PriceHistoryView(
          adminEmail: admin,
          organizationId: orgId,
          organizationName: orgName,
        );
        break;
      case 'config':
        destination = PricingConfigurationView(
          adminEmail: admin,
          organizationId: orgId,
          organizationName: orgName,
        );
        break;
      default:
        return;
    }

    Navigator.of(context).push(MaterialPageRoute(builder: (_) => destination));
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final orgId = widget.organizationId.trim();
    final hasOrgContext = orgId.isNotEmpty;

    final recordsAsync = hasOrgContext
        ? ref.watch(pricingLiveRecordsProvider(orgId))
        : const AsyncData<List<PricingLiveRecord>>(<PricingLiveRecord>[]);
    final employeesAsync = hasOrgContext
        ? ref.watch(pricingOrgEmployeesProvider(orgId))
        : const AsyncData<List<User>>(<User>[]);
    final analyticsAsync = hasOrgContext
        ? ref.watch(pricingOrgAnalyticsProvider(orgId))
        : const AsyncData<PricingAnalytics?>(null);

    final records = recordsAsync.value ?? const <PricingLiveRecord>[];
    final employees = employeesAsync.value ?? const <User>[];
    final analytics = analyticsAsync.value;
    final isLoading =
        recordsAsync.isLoading ||
        employeesAsync.isLoading ||
        analyticsAsync.isLoading;

    final totalItems = records.length;
    final customItems = records.where((r) => r.isCustom).length;
    final missingRates = employees
        .where((e) => e.payRate <= 0 && e.detailedRates == null)
        .length;
    final violations = analytics?.metrics.nonCompliantItems ?? 0;
    final pendingReview = violations > 0 ? violations : missingRates;
    final compliance =
        analytics?.metrics.complianceRate ??
        (totalItems == 0
            ? 0.0
            : ((totalItems - violations) / totalItems).clamp(0.0, 1.0) * 100);

    final recentChanges = records
        .where((r) => r.isCustom)
        .take(5)
        .toList(growable: false);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'PRICING',
        centerTitle: false,
        actions: [
          Center(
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
          IconButton(
            icon: Icon(Icons.tune, color: t.onPrimary, size: 20),
            tooltip: l10n.pricingConfigurationTitle,
            onPressed: () => _navigateTo('config'),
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
            if (recordsAsync.hasError ||
                employeesAsync.hasError ||
                analyticsAsync.hasError) ...[
              TerminalNoticeBanner(message: l10n.errorOccurred),
              const SizedBox(height: 12),
            ],
            _buildKpiStrip(
              t: t,
              isLoading: isLoading,
              overridesCount: customItems,
              pendingReview: pendingReview,
              compliance: compliance,
            ),
            const SizedBox(height: 14),
            _buildPricingAlertBanner(
              t: t,
              isLoading: isLoading,
              syncStamp: _formatSyncStamp(records),
              violations: violations,
              missingRates: missingRates,
              customItems: customItems,
              totalItems: totalItems,
            ),
            const SizedBox(height: 18),
            _buildModulesSection(
              t: t,
              l10n: l10n,
              totalItems: totalItems,
              pendingReview: pendingReview,
              missingRates: missingRates,
              customItems: customItems,
            ),
            if (recentChanges.isNotEmpty) ...[
              const SizedBox(height: 18),
              _buildRecentChangesSection(t, l10n, recentChanges),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildKpiStrip({
    required TerminalThemeContext t,
    required bool isLoading,
    required int overridesCount,
    required int pendingReview,
    required double compliance,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _kpiTile(
              t: t,
              label: 'OVERRIDES',
              value: isLoading ? '--' : overridesCount.toString(),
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
              label: 'PENDING REVIEW',
              value: isLoading ? '--' : pendingReview.toString(),
              bg: t.panel,
              borderColor: t.line,
              labelColor: t.muted,
              valueColor: pendingReview > 0 ? t.orange : t.text,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _kpiTile(
              t: t,
              label: 'CAP COMPLIANCE',
              value: isLoading ? '--' : '${compliance.toStringAsFixed(0)}%',
              bg: t.primaryContainer,
              borderColor: t.lime,
              labelColor: t.onPrimaryContainer,
              valueColor: t.onPrimaryContainer,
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
      padding: const EdgeInsets.all(10),
      constraints: const BoxConstraints(minHeight: 82),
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
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: labelColor,
              letterSpacing: 0.5,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t
                .mono(size: 22, weight: FontWeight.w800, color: valueColor)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingAlertBanner({
    required TerminalThemeContext t,
    required bool isLoading,
    required String syncStamp,
    required int violations,
    required int missingRates,
    required int customItems,
    required int totalItems,
  }) {
    final hasAlert = violations > 0 || missingRates > 0;
    final accent = hasAlert ? t.orange : t.lime;

    String message;
    if (isLoading) {
      message = 'Syncing NDIS Price Guide 25/26 rates and employee awards...';
    } else if (violations > 0) {
      message =
          '$violations pricing item(s) exceed configured cap thresholds across $customItems custom override(s). Review before billing.';
    } else if (missingRates > 0) {
      message =
          '$missingRates employee rate record(s) need SCHADS base or penalty rates configured across your organisation.';
    } else {
      message =
          'NDIS Price Guide 25/26 synced — $customItems custom override(s) active across $totalItems catalogue items with zero cap violations.';
    }

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1.5,
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: hasAlert ? 'PRICING ALERT' : 'SYSTEM NOMINAL',
                color: accent,
                filled: true,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              ),
              const Spacer(),
              Text(
                syncStamp,
                style: t
                    .mono(size: 10, weight: FontWeight.w700, color: t.muted)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: t.display(
              size: 12.5,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () => _navigateTo(
                violations > 0
                    ? 'ndis'
                    : (missingRates > 0 ? 'service_rates' : 'analytics'),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                child: Text(
                  hasAlert ? 'REVIEW ->' : 'ANALYTICS ->',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: accent,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModulesSection({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required int totalItems,
    required int pendingReview,
    required int missingRates,
    required int customItems,
  }) {
    final modules = [
      _DashboardModule(
        title: 'NDIS CATALOGUE',
        subtitle: totalItems > 0
            ? 'OFFICIAL PRICE GUIDE 25/26 • $totalItems ITEMS'
            : 'OFFICIAL PRICE GUIDE 25/26',
        icon: Icons.menu_book_outlined,
        accent: t.lime,
        route: 'ndis',
      ),
      _DashboardModule(
        title: 'SERVICE RATES',
        subtitle: missingRates > 0
            ? 'PLAN CAPS & RATES • $missingRates MISSING'
            : 'WEEKDAY, WEEKEND & HOLIDAY RATES',
        icon: Icons.fact_check_outlined,
        accent: t.orange,
        subtitleColor: missingRates > 0 ? t.orange : null,
        route: 'service_rates',
      ),
      _DashboardModule(
        title: 'EMPLOYEE RATES',
        subtitle: 'SCHADS AWARD PAY RATES',
        icon: Icons.badge_outlined,
        accent: t.cobalt,
        route: 'employee_rates',
      ),
      _DashboardModule(
        title: 'BULK ADJUST',
        subtitle: 'BATCH RATE INDEXATION & SYNC',
        icon: Icons.tune,
        accent: t.lime,
        route: 'bulk',
      ),
      _DashboardModule(
        title: 'ANALYTICS',
        subtitle: pendingReview > 0
            ? 'VARIANCE & MARGIN • $pendingReview FLAG(S)'
            : 'CAP VS APPLIED RATE TELEMETRY',
        icon: Icons.analytics_outlined,
        accent: t.cobalt,
        route: 'analytics',
      ),
      _DashboardModule(
        title: 'HISTORY',
        subtitle: customItems > 0
            ? 'AUDIT LOG • $customItems CUSTOM ENTRY'
            : 'AUDIT LOG & RATE CHANGES',
        icon: Icons.history,
        accent: t.muted,
        route: 'history',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '01 // PRICING MODULES',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            Text(
              '0${modules.length} UNITS',
              style: t
                  .mono(size: 10.5, weight: FontWeight.w700, color: t.muted)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < modules.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _buildModuleRow(t, modules[i]),
        ],
      ],
    );
  }

  Widget _buildModuleRow(TerminalThemeContext t, _DashboardModule module) {
    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => _navigateTo(module.route),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: module.accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(module.icon, color: module.accent, size: 22),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                module.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 14.5,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                  letterSpacing: 0.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                module.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: module.subtitleColor ?? t.muted,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.chevron_right, color: t.muted, size: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecentChangesSection(
    TerminalThemeContext t,
    AppLocalizations l10n,
    List<PricingLiveRecord> changes,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '02 // RECENT OVERRIDES',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
            ),
            Text(
              '${changes.length} ITEMS',
              style: t.mono(size: 10.5, weight: FontWeight.w700, color: t.muted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < changes.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          _buildRecentRow(t, l10n, changes[i]),
        ],
      ],
    );
  }

  Widget _buildRecentRow(
    TerminalThemeContext t,
    AppLocalizations l10n,
    PricingLiveRecord record,
  ) {
    final stamp = record.effectiveTimestamp;
    final dateText = stamp == null
        ? l10n.naLabel
        : '${stamp.day.toString().padLeft(2, '0')}/${stamp.month.toString().padLeft(2, '0')}';
    final stripe = record.exceedsNdisCap == true ? t.orange : t.lime;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: stripe,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.supportItemNumber,
                  style: t
                      .mono(size: 10, weight: FontWeight.w800, color: t.lime)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  record.supportItemName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                record.customPrice == null
                    ? l10n.naLabel
                    : '\$${record.customPrice!.toStringAsFixed(2)}',
                style: t
                    .mono(size: 12, weight: FontWeight.w800, color: stripe)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              Text(
                dateText,
                style: t.mono(size: 9.5, weight: FontWeight.w600, color: t.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashboardModule {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color? subtitleColor;
  final String route;

  const _DashboardModule({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    this.subtitleColor,
    required this.route,
  });
}
