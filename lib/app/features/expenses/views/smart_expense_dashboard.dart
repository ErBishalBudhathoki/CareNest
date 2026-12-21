import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/expenses/models/expense_analytics_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/features/expenses/views/quick_expense_capture_view.dart';
import 'package:carenest/app/features/mileage/views/mileage_tracker_view.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';

/// Smart expense tools: real receipt capture, AI categorisation, policy check
/// and mileage — with live stats from the expense analytics endpoint.
class SmartExpenseDashboard extends ConsumerStatefulWidget {
  final String? organizationId;

  const SmartExpenseDashboard({super.key, this.organizationId});

  @override
  ConsumerState<SmartExpenseDashboard> createState() =>
      _SmartExpenseDashboardState();
}

class _SmartExpenseDashboardState extends ConsumerState<SmartExpenseDashboard> {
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
      final analytics =
          await ref.read(expenseRepositoryProvider).getExpenseAnalytics(orgId);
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? BauhausDesign.error : BauhausDesign.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = _analytics?.summary ?? const ExpenseSummary();
    final categories = _analytics?.categories ?? const <CategorySpend>[];
    final otherCount = categories
        .where((c) => c.category.toLowerCase() == 'other')
        .fold<int>(0, (sum, c) => sum + c.count);
    final categorised = (s.totalCount - otherCount).clamp(0, s.totalCount);
    final currency = NumberFormat.currency(symbol: '\$');

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(
          'SMART EXPENSE MANAGEMENT',
          style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
            color: scheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: BauhausDesign.primary,
        foregroundColor: scheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: scheme.outline, width: 2)),
        iconTheme: IconThemeData(color: scheme.onPrimary),
      ),
      body: _isLoading
          ? const Center(child: BauhausLoadingState())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: BauhausDesign.error.withValues(alpha: 0.12),
                          border: Border.all(color: BauhausDesign.error, width: 2),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: BauhausDesign.error, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Could not load expense stats: $_error',
                                style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                                  color: scheme.onSurface,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    const BauhausSectionHeader(title: 'EXPENSE OVERVIEW'),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 16.0;
                        final columns = constraints.maxWidth >= 560 ? 2 : 1;
                        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
                        final stats = [
                          _ExpenseStatItem(
                            label: 'With receipts',
                            value: '${s.withReceiptsCount}',
                            icon: Icons.receipt_long_outlined,
                            color: BauhausDesign.primary,
                          ),
                          _ExpenseStatItem(
                            label: 'Categorised',
                            value: '$categorised',
                            icon: Icons.auto_awesome_outlined,
                            color: BauhausDesign.secondary,
                          ),
                          _ExpenseStatItem(
                            label: 'Missing receipts',
                            value: '${s.missingReceiptsCount}',
                            icon: Icons.warning_amber_outlined,
                            color: BauhausDesign.warning,
                          ),
                          _ExpenseStatItem(
                            label: 'Total expenses',
                            value: currency.format(s.totalAmount),
                            icon: Icons.attach_money_outlined,
                            color: BauhausDesign.success,
                          ),
                        ];
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: stats
                              .map(
                                (stat) => SizedBox(
                                  width: width,
                                  child: _buildStatCard(
                                    label: stat.label,
                                    value: stat.value,
                                    icon: stat.icon,
                                    color: stat.color,
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 32),
                    const BauhausSectionHeader(title: 'EXPENSE TOOLS'),
                    const SizedBox(height: 16),
                    _buildFeatureCard(
                      title: 'Scan Receipt',
                      description: 'Capture a receipt — OCR reads merchant, date and total',
                      icon: Icons.camera_alt_outlined,
                      color: BauhausDesign.primary,
                      onTap: _scanReceipt,
                    ),
                    const SizedBox(height: 16),
                    _buildFeatureCard(
                      title: 'Categorize Expense',
                      description: 'AI suggests the expense category from merchant and items',
                      icon: Icons.category_outlined,
                      color: BauhausDesign.secondary,
                      onTap: _categorizeExpense,
                    ),
                    const SizedBox(height: 16),
                    _buildFeatureCard(
                      title: 'Policy Check',
                      description: 'Validate amount, receipt and age against policy',
                      icon: Icons.policy_outlined,
                      color: BauhausDesign.warning,
                      onTap: _checkPolicy,
                    ),
                    const SizedBox(height: 16),
                    _buildFeatureCard(
                      title: 'Calculate Mileage',
                      description: 'Log trips and reimbursable kilometres',
                      icon: Icons.route_outlined,
                      color: BauhausDesign.success,
                      onTap: _calculateMileage,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return BauhausCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    label.toUpperCase(),
                    style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(icon, color: color, size: 20),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: BauhausDesign.getTextTheme(context).headlineMedium?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return BauhausCard(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                border: Border.all(color: color, width: 2),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.toUpperCase(),
                    style: BauhausDesign.getTextTheme(context).titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward, color: scheme.onSurface),
          ],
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
        builder: (_) => QuickExpenseCaptureView(
          adminEmail: email,
          organizationId: orgId,
        ),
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
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          backgroundColor: scheme.surface,
          shape: const RoundedRectangleBorder(),
          title: Text(
            'Categorize expense',
            style: BauhausDesign.getTextTheme(dialogContext).titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('categorize-merchant'),
                controller: merchantController,
                decoration: const InputDecoration(labelText: 'Merchant / description'),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('categorize-amount'),
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('categorize-run'),
              style: FilledButton.styleFrom(
                backgroundColor: BauhausDesign.primary,
                foregroundColor: scheme.onPrimary,
                shape: const RoundedRectangleBorder(),
              ),
              onPressed: () async {
                final merchant = merchantController.text.trim();
                if (merchant.isEmpty) return;
                final amount = double.tryParse(amountController.text.trim()) ?? 0;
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
                final confidence = (data is Map ? data['confidence'] : null) ?? 0;
                if (dialogContext.mounted) {
                  Navigator.pop(
                    dialogContext,
                    category.toString().isEmpty
                        ? 'Could not categorise: ${response['message'] ?? 'unknown error'}'
                        : 'Suggested category: $category (${(double.tryParse('$confidence') ?? 0 * 100).toStringAsFixed(0)}%)',
                  );
                }
              },
              child: Text('Suggest', style: TextStyle(color: scheme.onPrimary)),
            ),
          ],
        );
      },
    );
    if (result != null && mounted) _snack(result, isError: result.startsWith('Could not'));
  }

  Future<void> _checkPolicy() async {
    final amountController = TextEditingController();
    String category = 'Travel';
    const categories = ['Travel', 'Supplies', 'Professional Services', 'Client Support', 'Administration', 'Other'];
    final api = ref.read(app_providers.apiMethodProvider);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            backgroundColor: scheme.surface,
            shape: const RoundedRectangleBorder(),
            title: Text(
              'Policy check',
              style: BauhausDesign.getTextTheme(dialogContext).titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: category,
                  isExpanded: true,
                  dropdownColor: scheme.surface,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => category = v ?? category),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('policy-amount'),
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount (AUD)'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                key: const Key('policy-run'),
                style: FilledButton.styleFrom(
                  backgroundColor: BauhausDesign.primary,
                  foregroundColor: scheme.onPrimary,
                  shape: const RoundedRectangleBorder(),
                ),
                onPressed: () async {
                  final amount = double.tryParse(amountController.text.trim()) ?? 0;
                  final response = await api.validateExpensePolicy(
                    expenseData: {
                      'category': category,
                      'amount': amount,
                      'date': DateTime.now().toIso8601String(),
                    },
                  );
                  final data = response['data'];
                  String message = 'Could not validate: ${response['message'] ?? 'unknown error'}';
                  if (data is Map) {
                    final violations = (data['violations'] as List?) ?? const [];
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
                  if (dialogContext.mounted) Navigator.pop(dialogContext, message);
                },
                child: Text('Check', style: TextStyle(color: scheme.onPrimary)),
              ),
            ],
          ),
        );
      },
    );
    if (result != null && mounted) _snack(result, isError: result.startsWith('Could not'));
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
  final IconData icon;
  final Color color;

  _ExpenseStatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
}
