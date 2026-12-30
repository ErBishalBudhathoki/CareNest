import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/domain/models/ndis_item.dart';
import 'package:carenest/app/features/invoice/providers/ndis_providers.dart';
import 'package:carenest/app/features/pricing/models/pricing_analytics_models.dart';
import 'package:carenest/app/features/pricing/repositories/pricing_repository.dart';
import 'package:carenest/app/features/pricing/views/bulk_operations_view.dart';
import 'package:carenest/app/features/pricing/views/ndis_pricing_management_view.dart';
import 'package:carenest/app/features/pricing/views/price_history_view.dart';
import 'package:carenest/app/features/pricing/views/pricing_configuration_view.dart';
import 'package:carenest/app/features/pricing/views/pricing_dashboard_view.dart';
import 'package:carenest/app/features/pricing/views/service_rate_management_view.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final organizationEmployeeRateSnapshotProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, organizationId) async {
      if (organizationId.trim().isEmpty) return const [];
      final api = ref.read(app_providers.apiMethodProvider);
      final response = await api.getOrganizationEmployees(organizationId);
      final people = (response['employees'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      return people;
    });

final pricingAnalyticsSnapshotProvider = FutureProvider.autoDispose
    .family<PricingAnalytics?, String>((ref, organizationId) async {
      if (organizationId.trim().isEmpty) return null;
      try {
        final repo = ref.read(pricingRepositoryProvider);
        return await repo.fetchPricingAnalytics(organizationId: organizationId);
      } catch (_) {
        return null;
      }
    });

class _ManagedPriceRule {
  final String itemNumber;
  final String itemName;
  final String unit;
  final String scope; // 'CLIENT' or 'ORG'
  final String scopeLabel;
  final String scopeName;
  final double rate;
  final double cap;
  final bool isCustom;
  final bool isExpired;
  final bool isExpiringSoon;
  final int? daysUntilExpiry;
  final DateTime? expiryDate;

  const _ManagedPriceRule({
    required this.itemNumber,
    required this.itemName,
    required this.unit,
    required this.scope,
    required this.scopeLabel,
    required this.scopeName,
    required this.rate,
    required this.cap,
    required this.isCustom,
    required this.isExpired,
    required this.isExpiringSoon,
    this.daysUntilExpiry,
    this.expiryDate,
  });

  double? get variancePct => cap > 0 ? ((rate - cap) / cap) * 100 : null;
}

class PricingManagementView extends ConsumerStatefulWidget {
  final String adminEmail;
  final String? organizationId;
  final String? organizationName;

  const PricingManagementView({
    super.key,
    required this.adminEmail,
    this.organizationId,
    this.organizationName,
  });

  @override
  ConsumerState<PricingManagementView> createState() =>
      _PricingManagementViewState();
}

class _PricingManagementViewState extends ConsumerState<PricingManagementView> {
  static const List<String> _filterTabs = ['ALL', 'CUSTOM', 'EXPIRED'];
  final TextEditingController _searchController = TextEditingController();
  int _selectedFilterIndex = 0;
  int _visibleLimit = 30;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) setState(() => _visibleLimit = 30);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isFallbackPricingSource(String? source) {
    if (source == null) return false;
    final normalized = source.trim().toLowerCase();
    return normalized == 'base-rate' ||
        normalized == 'fallback-base-rate' ||
        normalized == 'fallback' ||
        normalized == 'ndis_default';
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) {
      final cleaned = value.replaceAll(RegExp(r'[^0-9.\-]'), '');
      return double.tryParse(cleaned) ?? 0;
    }
    return 0;
  }

  DateTime? _extractDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    if (raw is Map && raw['\$date'] != null) {
      return DateTime.tryParse(raw['\$date'].toString());
    }
    return null;
  }

  String _formatDate(DateTime dt) {
    const months = [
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
    final d = dt.day.toString().padLeft(2, '0');
    return '$d ${months[dt.month - 1]} ${dt.year}';
  }

  String _formatUnit(String unit) {
    final normalized = unit.trim().toUpperCase();
    if (normalized.isEmpty || normalized == 'H' || normalized == 'HOUR') {
      return 'HR';
    }
    if (normalized == 'KM') return 'KM';
    if (normalized == 'EA' || normalized == 'EACH') return 'EA';
    return normalized;
  }

  List<_ManagedPriceRule> _buildRules({
    required List<NDISItem> ndisItems,
    required Map<String, dynamic> pricingLookup,
  }) {
    final now = DateTime.now();
    final orgName = (widget.organizationName ?? '').trim().isNotEmpty
        ? widget.organizationName!.trim()
        : 'Organisation';

    final rules = <_ManagedPriceRule>[];
    for (final item in ndisItems) {
      final raw = pricingLookup[item.itemNumber];
      final map = raw is Map
          ? Map<String, dynamic>.from(raw)
          : const <String, dynamic>{};

      final source = map['source']?.toString();
      final customPrice = _toDouble(
        map['price'] ?? map['customPrice'] ?? map['fixedPrice'],
      );
      final standardPrice = item.getApplicablePrice();
      final cap = _toDouble(map['priceCap']) > 0
          ? _toDouble(map['priceCap'])
          : standardPrice;
      final isCustom = customPrice > 0 && !_isFallbackPricingSource(source);
      final rate = isCustom ? customPrice : standardPrice;
      if (rate <= 0 && cap <= 0) continue;

      final clientId = (map['clientId'] ?? '').toString().trim();
      final rawClientName = (map['clientName'] ?? '').toString().trim();
      final businessName = (map['businessName'] ?? '').toString().trim();
      final isClientScope = clientId.isNotEmpty || rawClientName.isNotEmpty;

      // Never display raw IDs or emails for people — use name or neutral label.
      final String scopeLabel;
      final String scopeName;
      if (isClientScope) {
        scopeLabel = 'CLIENT';
        scopeName =
            rawClientName.isNotEmpty && !rawClientName.contains('@')
                ? rawClientName
                : 'Participant';
      } else if (businessName.isNotEmpty) {
        scopeLabel = 'BUSINESS';
        scopeName = businessName;
      } else {
        scopeLabel = 'ORGANISATION';
        scopeName = orgName;
      }

      final expiryDate = _extractDate(
        map['expiryDate'] ??
            map['expiresAt'] ??
            map['validUntil'] ??
            map['effectiveTo'],
      );
      int? daysUntilExpiry;
      bool isExpired = false;
      bool isExpiringSoon = false;
      if (expiryDate != null) {
        final diff = expiryDate.toLocal().difference(now).inDays;
        daysUntilExpiry = diff;
        isExpired = expiryDate.toLocal().isBefore(now);
        isExpiringSoon = !isExpired && diff <= 14;
      }

      rules.add(
        _ManagedPriceRule(
          itemNumber: item.itemNumber,
          itemName: map['supportItemName']?.toString().trim().isNotEmpty == true
              ? map['supportItemName'].toString()
              : item.itemName,
          unit: _formatUnit(item.unit),
          scope: isClientScope ? 'CLIENT' : 'ORG',
          scopeLabel: scopeLabel,
          scopeName: scopeName,
          rate: rate,
          cap: cap,
          isCustom: isCustom,
          isExpired: isExpired,
          isExpiringSoon: isExpiringSoon,
          daysUntilExpiry: daysUntilExpiry,
          expiryDate: expiryDate?.toLocal(),
        ),
      );
    }

    // Prioritize expired/expiring/custom rules at top of ledger.
    rules.sort((a, b) {
      int score(_ManagedPriceRule r) {
        if (r.isExpired) return 0;
        if (r.isExpiringSoon) return 1;
        if (r.isCustom) return 2;
        return 3;
      }

      final cmp = score(a).compareTo(score(b));
      if (cmp != 0) return cmp;
      return a.itemNumber.compareTo(b.itemNumber);
    });

    return rules;
  }

  Future<void> _refresh() async {
    final orgId = widget.organizationId?.trim() ?? '';
    ref.invalidate(ndisItemsProvider);
    if (orgId.isNotEmpty) {
      ref.invalidate(ndisPricingProvider(orgId));
      ref.invalidate(organizationEmployeeRateSnapshotProvider(orgId));
      ref.invalidate(pricingAnalyticsSnapshotProvider(orgId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final organizationId = widget.organizationId?.trim() ?? '';
    final hasOrgContext = organizationId.isNotEmpty;

    final ndisItemsAsync = ref.watch(ndisItemsProvider);
    final pricingLookupAsync = hasOrgContext
        ? ref.watch(ndisPricingProvider(organizationId))
        : const AsyncData<Map<String, dynamic>>({});
    final employeesAsync = hasOrgContext
        ? ref.watch(organizationEmployeeRateSnapshotProvider(organizationId))
        : const AsyncData<List<Map<String, dynamic>>>([]);
    final analyticsAsync = hasOrgContext
        ? ref.watch(pricingAnalyticsSnapshotProvider(organizationId))
        : const AsyncData<PricingAnalytics?>(null);

    final ndisItems = ndisItemsAsync.value ?? const <NDISItem>[];
    final pricingLookup = pricingLookupAsync.value ?? const <String, dynamic>{};
    final employees = employeesAsync.value ?? const <Map<String, dynamic>>[];
    final analytics = analyticsAsync.value;
    final isLoading =
        ndisItemsAsync.isLoading || pricingLookupAsync.isLoading;

    final allRules = _buildRules(
      ndisItems: ndisItems,
      pricingLookup: pricingLookup,
    );
    final customCount = allRules.where((r) => r.isCustom).length;
    final missingRates = employees
        .where((e) => _toDouble(e['payRate']) <= 0)
        .length;
    final violations = analytics?.metrics.nonCompliantItems ?? 0;

    final query = _searchController.text.trim().toLowerCase();
    final filteredRules = allRules.where((rule) {
      final matchesTab = switch (_selectedFilterIndex) {
        1 => rule.isCustom,
        2 => rule.isExpired,
        _ => true,
      };
      if (!matchesTab) return false;
      if (query.isEmpty) return true;
      return rule.itemNumber.toLowerCase().contains(query) ||
          rule.itemName.toLowerCase().contains(query) ||
          rule.scopeName.toLowerCase().contains(query) ||
          rule.scope.toLowerCase().contains(query);
    }).toList();

    final displayedRules = filteredRules.take(_visibleLimit).toList();

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.pricingManagementTitle,
        centerTitle: false,
        actions: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: t.onPrimary, width: 1.5),
              ),
              child: Text(
                'RULES // $customCount',
                maxLines: 1,
                softWrap: false,
                style: t
                    .mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.onPrimary,
                      letterSpacing: 0.5,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: t.onPrimary, size: 20),
            tooltip: l10n.pricingConfigurationTitle,
            onPressed: _openPricingSettings,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: t.lime,
        backgroundColor: t.panel,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            if (!hasOrgContext) ...[
              TerminalNoticeBanner(
                message: l10n.orgContextMissingError,
                label: 'CTX',
              ),
              const SizedBox(height: 12),
            ],
            BauhausTextField(
              controller: _searchController,
              hintText: 'SEARCH ITEM CODE, CLIENT OR ORG...',
              prefixIcon: Icon(Icons.search, color: t.muted, size: 18),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.close, color: t.muted, size: 16),
                      onPressed: () => _searchController.clear(),
                    )
                  : null,
            ),
            const SizedBox(height: 10),
            _buildSegmentedTabs(t),
            const SizedBox(height: 14),
            _buildModuleQuickStrip(
              t: t,
              l10n: l10n,
              missingRates: missingRates,
              violations: violations,
              customCount: customCount,
            ),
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
            else if (displayedRules.isEmpty)
              TerminalPanel(
                color: t.panel,
                borderColor: t.line,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 28,
                ),
                child: Column(
                  children: [
                    Text(
                      'NO MATCHING PRICE RULES',
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Adjust search query or filter tab.',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              for (var i = 0; i < displayedRules.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _buildRuleCard(t, displayedRules[i]),
              ],
              if (filteredRules.length > displayedRules.length) ...[
                const SizedBox(height: 12),
                TerminalActionButton(
                  label:
                      'LOAD MORE (${filteredRules.length - displayedRules.length} REMAINING)',
                  outlined: true,
                  height: 40,
                  onPressed: () => setState(() => _visibleLimit += 30),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedTabs(TerminalThemeContext t) {
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _filterTabs.length; i++) ...[
            if (i > 0) Container(width: 1, height: 38, color: t.line),
            Expanded(
              child: InkWell(
                onTap: () => setState(() {
                  _selectedFilterIndex = i;
                  _visibleLimit = 30;
                }),
                child: Container(
                  height: 38,
                  alignment: Alignment.center,
                  color: i == _selectedFilterIndex ? t.lime : t.panel,
                  child: Text(
                    _filterTabs[i],
                    maxLines: 1,
                    softWrap: false,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: i == _selectedFilterIndex ? t.onPrimary : t.muted,
                      letterSpacing: 0.7,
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

  Widget _buildModuleQuickStrip({
    required TerminalThemeContext t,
    required AppLocalizations l10n,
    required int missingRates,
    required int violations,
    required int customCount,
  }) {
    final chips = [
      (label: 'DASHBOARD', accent: t.cobalt, route: 'dashboard'),
      (
        label: violations > 0 ? 'NDIS ($violations!)' : 'NDIS',
        accent: violations > 0 ? t.orange : t.lime,
        route: 'ndis',
      ),
      (
        label: missingRates > 0 ? 'RATES ($missingRates)' : 'RATES',
        accent: missingRates > 0 ? t.orange : t.lime,
        route: 'service_rates',
      ),
      (label: 'BULK', accent: t.cobalt, route: 'bulk_operations'),
      (
        label: customCount > 0 ? 'HISTORY ($customCount)' : 'HISTORY',
        accent: t.muted,
        route: 'price_history',
      ),
      (label: 'ACTIONS', accent: t.lime, route: 'quick_actions'),
    ];

    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final chip = chips[index];
          return InkWell(
            onTap: () => _navigateToModule(chip.route),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 3, height: 14, color: chip.accent),
                  const SizedBox(width: 7),
                  Text(
                    chip.label,
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRuleCard(TerminalThemeContext t, _ManagedPriceRule rule) {
    final variance = rule.variancePct;
    final overCap = variance != null && variance > 0.01;
    final stripeColor = rule.isExpired || overCap
        ? t.error
        : rule.isExpiringSoon
        ? t.orange
        : (rule.scope == 'CLIENT' ? t.cobalt : t.lime);
    final scopeColor = rule.scope == 'CLIENT' ? t.cobalt : t.lime;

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
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        rule.itemNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t
                            .mono(
                              size: 11.5,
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
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: scopeColor, width: 1),
                      ),
                      child: Text(
                        rule.scope,
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: scopeColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _navigateToModule('ndis'),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Icon(Icons.edit_outlined, size: 15, color: t.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            rule.itemName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.display(
              size: 14.5,
              weight: FontWeight.w800,
              color: t.text,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${rule.scopeLabel}: ${rule.scopeName.toUpperCase()}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10,
              weight: FontWeight.w600,
              color: t.muted,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'RATE: \$${rule.rate.toStringAsFixed(2)}/${rule.unit}',
                style: t
                    .mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: rule.isCustom && !rule.isExpired && !overCap
                          ? t.lime
                          : t.text,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'CAP: \$${rule.cap.toStringAsFixed(2)}/${rule.unit}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 10.5,
                        weight: FontWeight.w600,
                        color: t.muted,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              if (variance != null && variance.abs() >= 0.05) ...[
                const SizedBox(width: 6),
                Text(
                  '${variance > 0 ? '+' : ''}${variance.toStringAsFixed(1)}% VS CAP',
                  style: t
                      .mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: overCap ? t.error : t.lime,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ],
          ),
          if (rule.isExpired) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: t.error.withValues(alpha: t.isLight ? 0.1 : 0.14),
                border: Border.all(color: t.error, width: 1),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, size: 14, color: t.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      rule.expiryDate != null
                          ? 'EXPIRED • ${_formatDate(rule.expiryDate!)}'
                          : 'EXPIRED',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.error,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (rule.isExpiringSoon) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: t.orange.withValues(alpha: t.isLight ? 0.1 : 0.12),
                border: Border.all(color: t.orange, width: 1),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_outlined, size: 14, color: t.orange),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'EXPIRES IN ${rule.daysUntilExpiry ?? 0} DAYS'
                      '${rule.expiryDate != null ? ' • ${_formatDate(rule.expiryDate!)}' : ''}',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.orange,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (overCap) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: t.orange.withValues(alpha: t.isLight ? 0.1 : 0.12),
                border: Border.all(color: t.orange, width: 1),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_outlined, size: 14, color: t.orange),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'ABOVE NDIS CAP • REVIEW REQUIRED',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: t.orange,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openPricingSettings() {
    final orgId = widget.organizationId;
    final admin = widget.adminEmail;
    final orgName = widget.organizationName;

    if (orgId == null || orgId.isEmpty || orgName == null || orgName.isEmpty) {
      _showSnackBar(
        AppLocalizations.of(context)!.orgContextMissingError,
        isError: true,
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PricingConfigurationView(
          adminEmail: admin,
          organizationId: orgId,
          organizationName: orgName,
        ),
      ),
    );
  }

  void _navigateToModule(String route) {
    final l10n = AppLocalizations.of(context)!;
    Widget destination;

    switch (route) {
      case 'dashboard':
        destination = PricingDashboardView(
          adminEmail: widget.adminEmail,
          organizationId: widget.organizationId ?? '',
          organizationName: widget.organizationName ?? '',
        );
        break;
      case 'ndis':
        destination = NdisPricingManagementView(
          adminEmail: widget.adminEmail,
          organizationId: widget.organizationId ?? '',
          organizationName: widget.organizationName ?? '',
        );
        break;
      case 'service_rates':
        destination = ServiceRateManagementView(
          adminEmail: widget.adminEmail,
          organizationId: widget.organizationId ?? '',
          organizationName: widget.organizationName ?? '',
        );
        break;
      case 'bulk_operations':
        destination = BulkOperationsView(
          adminEmail: widget.adminEmail,
          organizationId: widget.organizationId ?? '',
          organizationName: widget.organizationName ?? '',
        );
        break;
      case 'price_history':
        destination = PriceHistoryView(
          adminEmail: widget.adminEmail,
          organizationId: widget.organizationId ?? '',
          organizationName: widget.organizationName ?? '',
        );
        break;
      case 'quick_actions':
        _showQuickActionsBottomSheet();
        return;
      default:
        _showSnackBar(l10n.errorOccurred, isError: true);
        return;
    }

    Navigator.of(context).push(MaterialPageRoute(builder: (_) => destination));
  }

  void _showQuickActionsBottomSheet() {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: t.line, width: 2),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(width: 40, height: 3, color: t.line),
              ),
              const SizedBox(height: 12),
              TerminalSectionBar(
                title: l10n.quickActionsTitle,
                accent: t.lime,
              ),
              const SizedBox(height: 12),
              _buildQuickActionTile(
                t,
                l10n.bulkPriceUpdateTitle,
                l10n.bulkPriceUpdateSubtitle,
                Icons.update,
                t.cobalt,
                () {
                  Navigator.pop(sheetContext);
                  _navigateToModule('bulk_operations');
                },
              ),
              const SizedBox(height: 8),
              _buildQuickActionTile(
                t,
                l10n.exportPricingDataTitle,
                l10n.exportPricingDataSubtitle,
                Icons.download,
                t.lime,
                () {
                  Navigator.pop(sheetContext);
                  _navigateToModule('bulk_operations');
                },
              ),
              const SizedBox(height: 8),
              _buildQuickActionTile(
                t,
                l10n.priceAnalyticsTitle,
                l10n.priceAnalyticsSubtitle,
                Icons.analytics_outlined,
                t.cobalt,
                () {
                  Navigator.pop(sheetContext);
                  _navigateToModule('dashboard');
                },
              ),
              const SizedBox(height: 8),
              _buildQuickActionTile(
                t,
                l10n.ndisComplianceCheckTitle,
                l10n.ndisComplianceCheckSubtitle,
                Icons.verified_outlined,
                t.orange,
                () {
                  Navigator.pop(sheetContext);
                  _navigateToModule('ndis');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionTile(
    TerminalThemeContext t,
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Material(
      color: t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Icon(icon, color: terminalInkOn(color), size: 18),
              ),
              const SizedBox(width: 12),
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
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: t.muted, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final t = TerminalTheme.forContext(context);
    final bg = isError ? t.error : t.panel;
    final fg = isError ? terminalInkOn(bg) : t.text;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(size: 11.5, weight: FontWeight.w700, color: fg),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: t.line, width: 1.5),
        ),
        margin: const EdgeInsets.all(14),
      ),
    );
  }
}
