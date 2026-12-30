import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/expenses/models/expense_analytics_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/features/expenses/views/quick_expense_capture_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/mileage/views/mileage_tracker_view.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';

/// Smart expense tools: real receipt capture, AI categorisation, policy check
/// and mileage — with live stats from the expense analytics endpoint.
class _SmartExpenseDashboardBody extends ConsumerStatefulWidget {
  final String? organizationId;

  const _SmartExpenseDashboardBody({this.organizationId});

  @override
  ConsumerState<_SmartExpenseDashboardBody> createState() =>
      _SmartExpenseDashboardState();
}

class _SmartExpenseDashboardState
    extends ConsumerState<_SmartExpenseDashboardBody> {
  bool _isLoading = true;
  String? _error;
  ExpenseAnalytics? _analytics;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final orgId = widget.organizationId;
    if (orgId == null || orgId.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final analytics = await ref
          .read(expenseRepositoryProvider)
          .getExpenseAnalytics(orgId);
      if (!mounted) return;
      setState(() {
        _analytics = analytics;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _snack(String message, {bool isError = false}) {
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
        behavior: SnackBarBehavior.floating,
        backgroundColor: bg,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final s = _analytics?.summary ?? const ExpenseSummary();
    final categories = _analytics?.categories ?? const <CategorySpend>[];
    final otherCount = categories
        .where((c) => c.category.toLowerCase() == 'other')
        .fold<int>(0, (sum, c) => sum + c.count);
    final categorised = (s.totalCount - otherCount).clamp(0, s.totalCount);
    final receiptsTotal = s.withReceiptsCount + s.missingReceiptsCount;
    final receiptCoverage = receiptsTotal > 0
        ? s.withReceiptsCount / receiptsTotal
        : 0.0;
    final currency = NumberFormat.currency(symbol: '\$');
    final pctLabel = '${(receiptCoverage * 100).round()}%';

    return Scaffold(
      backgroundColor: t.bg,
      appBar: const TerminalAppBar(
        title: 'Smart Expense Management',
        subtitle: 'NDIS LEDGER · OCR & POLICY ENGINE',
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: t.lime,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'LOADING EXPENSE TELEMETRY...',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  24 + MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_error != null) ...[
                      TerminalNoticeBanner(
                        message: 'Could not load expense stats: $_error',
                        isError: true,
                        label: 'SYNC ERROR',
                      ),
                      const SizedBox(height: 14),
                    ],
                    TerminalContextBanner(
                      label: 'NDIS LEDGER · LIVE TELEMETRY',
                      title: currency.format(s.totalAmount),
                      subtitle:
                          '${s.totalCount} total expense${s.totalCount == 1 ? '' : 's'} · ${s.withReceiptsCount} with receipts',
                      accent: t.lime,
                      trailing: TerminalStatusChip(
                        label: s.missingReceiptsCount > 0
                            ? '${s.missingReceiptsCount} MISSING'
                            : 'SYNC: LIVE',
                        color: s.missingReceiptsCount > 0 ? t.orange : t.lime,
                        showLed: true,
                      ),
                      footer: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'RECEIPT COVERAGE',
                                style: t.mono(
                                  size: 9.5,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '$pctLabel  (${s.withReceiptsCount}/$receiptsTotal)',
                                style: t.mono(
                                  size: 10,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TerminalProgressBar(
                            value: receiptCoverage,
                            color: s.missingReceiptsCount > 0
                                ? t.orange
                                : t.lime,
                            height: 6,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    TerminalSectionBar(
                      title: 'Expense Overview',
                      trailing: 'LIVE FEED',
                      accent: t.lime,
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 10.0;
                        final columns = constraints.maxWidth >= 300 ? 2 : 1;
                        final width =
                            (constraints.maxWidth - gap * (columns - 1)) /
                            columns;
                        final stats = [
                          _ExpenseStatItem(
                            label: 'With receipts',
                            value: '${s.withReceiptsCount}',
                            detail: '$pctLabel matched',
                            icon: Icons.receipt_long_outlined,
                            color: t.lime,
                            valueColor: t.lime,
                          ),
                          _ExpenseStatItem(
                            label: 'Categorised',
                            value: '$categorised',
                            detail: 'of ${s.totalCount} items',
                            icon: Icons.auto_awesome_outlined,
                            color: t.cobalt,
                          ),
                          _ExpenseStatItem(
                            label: 'Missing receipts',
                            value: '${s.missingReceiptsCount}',
                            detail: s.missingReceiptsCount > 0
                                ? 'action needed'
                                : 'all clear',
                            icon: Icons.warning_amber_outlined,
                            color: t.orange,
                            valueColor: s.missingReceiptsCount > 0
                                ? t.orange
                                : t.text,
                          ),
                          _ExpenseStatItem(
                            label: 'Total expenses',
                            value: currency.format(s.totalAmount),
                            detail: 'period ledger',
                            icon: Icons.attach_money_outlined,
                            color: t.lime,
                          ),
                        ];
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: stats
                              .map(
                                (stat) => SizedBox(
                                  width: width,
                                  child: TerminalKpiTile(
                                    label: stat.label,
                                    value: stat.value,
                                    detail: stat.detail,
                                    icon: stat.icon,
                                    accent: stat.color,
                                    valueColor: stat.valueColor,
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    TerminalSectionBar(
                      title: 'Expense Tools',
                      trailing: '4 MODULES',
                      accent: t.cobalt,
                    ),
                    const SizedBox(height: 12),
                    _buildFeatureCard(
                      title: 'Scan Receipt',
                      description:
                          'Capture a receipt — OCR reads merchant, date and total',
                      tag: 'OCR',
                      icon: Icons.camera_alt_outlined,
                      color: t.lime,
                      onTap: _scanReceipt,
                    ),
                    const SizedBox(height: 10),
                    _buildFeatureCard(
                      title: 'Categorize Expense',
                      description:
                          'AI suggests the expense category from merchant and items',
                      tag: 'AI MATCH',
                      icon: Icons.category_outlined,
                      color: t.cobalt,
                      onTap: _categorizeExpense,
                    ),
                    const SizedBox(height: 10),
                    _buildFeatureCard(
                      title: 'Policy Check',
                      description:
                          'Validate amount, receipt and age against policy',
                      tag: 'COMPLIANCE',
                      icon: Icons.policy_outlined,
                      color: t.orange,
                      onTap: _checkPolicy,
                    ),
                    const SizedBox(height: 10),
                    _buildFeatureCard(
                      title: 'Calculate Mileage',
                      description: 'Log trips and reimbursable kilometres',
                      tag: 'TRAVEL',
                      icon: Icons.route_outlined,
                      color: t.lime,
                      onTap: _calculateMileage,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required String description,
    required String tag,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: TerminalPanel(
          color: t.card,
          borderColor: t.line,
          stripeColor: color,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: t.isLight ? 0.12 : 0.14),
                  border: Border.all(color: color, width: 1.5),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title.toUpperCase(),
                            style: t.display(
                              size: 14,
                              weight: FontWeight.w800,
                              color: t.text,
                              letterSpacing: 0.4,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        TerminalStatusChip(
                          label: tag,
                          color: color,
                          fontSize: 8.5,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w500,
                        color: t.muted,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.arrow_forward, color: t.muted, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _scanReceipt() async {
    final orgId = widget.organizationId;
    if (orgId == null || orgId.isEmpty) {
      _snack('Organization ID is required', isError: true);
      return;
    }
    final prefs = SharedPreferencesUtils();
    await prefs.init();
    final email = prefs.getUserEmail() ?? '';
    if (!mounted) return;
    final saved = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            QuickExpenseCaptureView(adminEmail: email, organizationId: orgId),
      ),
    );
    if (saved == true) _load();
  }

  Future<void> _categorizeExpense() async {
    final merchantController = TextEditingController();
    final amountController = TextEditingController();
    final api = ref.read(app_providers.apiMethodProvider);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final t = TerminalTheme.forContext(dialogContext);
        return AlertDialog(
          backgroundColor: t.panel,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.lime, width: 1.5),
          ),
          title: Text(
            'CATEGORIZE EXPENSE',
            style: t.display(
              size: 17,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.6,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('categorize-merchant'),
                controller: merchantController,
                style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
                decoration: InputDecoration(
                  labelText: 'Merchant / description',
                  filled: true,
                  fillColor: t.card,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: t.line, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: t.lime, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('categorize-amount'),
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
                decoration: InputDecoration(
                  labelText: 'Amount',
                  filled: true,
                  fillColor: t.card,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: t.line, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                    borderSide: BorderSide(color: t.lime, width: 2),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TerminalActionButton(
              label: 'Cancel',
              outlined: true,
              expand: false,
              height: 40,
              uppercase: false,
              onPressed: () => Navigator.pop(dialogContext),
            ),
            TerminalActionButton(
              key: const Key('categorize-run'),
              label: 'Suggest',
              expand: false,
              height: 40,
              uppercase: false,
              onPressed: () async {
                final merchant = merchantController.text.trim();
                if (merchant.isEmpty) return;
                final amount =
                    double.tryParse(amountController.text.trim()) ?? 0;
                final response = await api.categorizeExpense(
                  expenseData: {
                    'merchant': merchant,
                    'description': merchant,
                    'amount': amount,
                    'items': <Map<String, dynamic>>[],
                  },
                );
                final data = response['data'];
                final category = (data is Map ? data['category'] : null) ?? '';
                final confidence =
                    (data is Map ? data['confidence'] : null) ?? 0;
                if (dialogContext.mounted) {
                  Navigator.pop(
                    dialogContext,
                    category.toString().isEmpty
                        ? 'Could not categorise: ${response['message'] ?? 'unknown error'}'
                        : 'Suggested category: $category (${(double.tryParse('$confidence') ?? 0 * 100).toStringAsFixed(0)}%)',
                  );
                }
              },
            ),
          ],
        );
      },
    );
    if (result != null && mounted) {
      _snack(result, isError: result.startsWith('Could not'));
    }
  }

  Future<void> _checkPolicy() async {
    final amountController = TextEditingController();
    String category = 'Travel';
    const categories = [
      'Travel',
      'Supplies',
      'Professional Services',
      'Client Support',
      'Administration',
      'Other',
    ];
    final api = ref.read(app_providers.apiMethodProvider);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final t = TerminalTheme.forContext(dialogContext);
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            backgroundColor: t.panel,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: t.lime, width: 1.5),
            ),
            title: Text(
              'POLICY CHECK',
              style: t.display(
                size: 17,
                weight: FontWeight.w800,
                color: t.text,
                letterSpacing: 0.6,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  isExpanded: true,
                  dropdownColor: t.panel,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Category',
                    filled: true,
                    fillColor: t.card,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: t.line, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: t.lime, width: 2),
                    ),
                  ),
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) =>
                      setDialogState(() => category = v ?? category),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('policy-amount'),
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Amount (AUD)',
                    filled: true,
                    fillColor: t.card,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: t.line, width: 1.5),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: t.lime, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TerminalActionButton(
                label: 'Cancel',
                outlined: true,
                expand: false,
                height: 40,
                uppercase: false,
                onPressed: () => Navigator.pop(dialogContext),
              ),
              TerminalActionButton(
                key: const Key('policy-run'),
                label: 'Check',
                expand: false,
                height: 40,
                uppercase: false,
                onPressed: () async {
                  final amount =
                      double.tryParse(amountController.text.trim()) ?? 0;
                  final response = await api.validateExpensePolicy(
                    expenseData: {
                      'category': category,
                      'amount': amount,
                      'date': DateTime.now().toIso8601String(),
                    },
                  );
                  final data = response['data'];
                  String message =
                      'Could not validate: ${response['message'] ?? 'unknown error'}';
                  if (data is Map) {
                    final violations =
                        (data['violations'] as List?) ?? const [];
                    final warnings = (data['warnings'] as List?) ?? const [];
                    if (violations.isEmpty && warnings.isEmpty) {
                      message = 'Compliant — no policy issues found';
                    } else {
                      final parts = <String>[
                        for (final v in violations)
                          if (v is Map) '${v['message'] ?? v}',
                        for (final w in warnings)
                          if (w is Map) '${w['message'] ?? w}',
                      ];
                      message = parts.isEmpty ? 'Checked' : parts.join('\n');
                    }
                  }
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, message);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
    if (result != null && mounted) {
      _snack(result, isError: result.startsWith('Could not'));
    }
  }

  void _calculateMileage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MileageTrackerView()),
    );
  }
}

class _ExpenseStatItem {
  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;
  final Color? valueColor;

  _ExpenseStatItem({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
    this.valueColor,
  });
}

/// Dark Kinetic Terminal wrapper: applies the terminal theme above
/// [SmartExpenseDashboard] so the screen and anything it opens (dialogs, sheets)
/// render in the terminal palette.
class SmartExpenseDashboard extends StatelessWidget {
  final String? organizationId;

  const SmartExpenseDashboard({super.key, this.organizationId});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _SmartExpenseDashboardBody(organizationId: organizationId),
    );
  }
}
