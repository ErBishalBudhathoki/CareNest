import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/expenses/models/expense_analytics_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';

/// Recurring expense templates: stats, due processing and template management.
class ExpenseRecurringTab extends ConsumerStatefulWidget {
  final String organizationId;
  final bool isAdmin;
  final String userEmail;
  final VoidCallback onDataChanged;

  const ExpenseRecurringTab({
    super.key,
    required this.organizationId,
    required this.isAdmin,
    required this.userEmail,
    required this.onDataChanged,
  });

  @override
  ConsumerState<ExpenseRecurringTab> createState() => _ExpenseRecurringTabState();
}

class _ExpenseRecurringTabState extends ConsumerState<ExpenseRecurringTab> {
  static const _frequencies = ['daily', 'weekly', 'biweekly', 'monthly', 'quarterly', 'yearly'];
  static const _categories = [
    'Travel',
    'Supplies',
    'Professional Services',
    'Client Support',
    'Administration',
    'Other',
  ];
  bool _processing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(expenseProvider.notifier).fetchRecurring(widget.organizationId);
    });
  }

  Future<void> _processDue() async {
    setState(() => _processing = true);
    final result = await ref
        .read(expenseProvider.notifier)
        .processRecurringExpenses(widget.organizationId);
    if (!mounted) return;
    setState(() => _processing = false);
    final created = result['created'] ?? 0;
    final errors = (result['errors'] as List?)?.length ?? 0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result['success'] == true
              ? 'Processed recurring expenses: $created created${errors > 0 ? ' ($errors errors)' : ''}'
              : (result['message'] ?? 'Could not process recurring expenses'),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            result['success'] == true ? BauhausDesign.success : BauhausDesign.error,
      ),
    );
    await ref.read(expenseNotifier).fetchRecurring(widget.organizationId);
    widget.onDataChanged();
  }

  Future<void> _openCreateDialog() async {
    final descriptionController = TextEditingController();
    final amountController = TextEditingController();
    String category = 'Administration';
    String frequency = 'monthly';
    DateTime startDate = DateTime.now();
    bool requiresApproval = true;
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final scheme = Theme.of(dialogContext).colorScheme;
          return AlertDialog(
            backgroundColor: scheme.surface,
            shape: const RoundedRectangleBorder(),
            title: Text(
              'New recurring expense',
              style: BauhausDesign.getTextTheme(dialogContext).titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    key: const Key('recurring-description'),
                    controller: descriptionController,
                    decoration: const InputDecoration(labelText: 'Description *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('recurring-amount'),
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Amount (AUD) *'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    isExpanded: true,
                    dropdownColor: scheme.surface,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setDialogState(() => category = v ?? category),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: frequency,
                    isExpanded: true,
                    dropdownColor: scheme.surface,
                    decoration: const InputDecoration(labelText: 'Frequency'),
                    items: _frequencies
                        .map((f) => DropdownMenuItem(value: f, child: Text(f[0].toUpperCase() + f.substring(1))))
                        .toList(),
                    onChanged: (v) => setDialogState(() => frequency = v ?? frequency),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Start: ${DateFormat('dd/MM/yyyy').format(startDate)}',
                          style: BauhausDesign.getTextTheme(dialogContext).bodyMedium?.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: startDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) setDialogState(() => startDate = picked);
                        },
                        child: const Text('Change'),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Requires approval',
                          style: BauhausDesign.getTextTheme(dialogContext).bodyMedium?.copyWith(
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      BauhausSwitch(
                        value: requiresApproval,
                        onChanged: (v) =>
                            setDialogState(() => requiresApproval = v),
                        semanticLabel: 'Requires approval',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                key: const Key('recurring-save'),
                style: FilledButton.styleFrom(
                  backgroundColor: BauhausDesign.primary,
                  foregroundColor: scheme.onPrimary,
                  shape: const RoundedRectangleBorder(),
                ),
                onPressed: () async {
                  final description = descriptionController.text.trim();
                  final amount = double.tryParse(amountController.text.trim()) ?? 0;
                  if (description.isEmpty || amount <= 0) return;
                  final ok = await ref.read(expenseProvider.notifier).createRecurringTemplate({
                    'organizationId': widget.organizationId,
                    'name': description,
                    'description': description,
                    'amount': amount,
                    'category': category,
                    'frequency': frequency,
                    'startDate': startDate.toIso8601String(),
                    'requiresApproval': requiresApproval,
                    'submittedBy': widget.userEmail,
                  });
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop(ok);
                },
                child: Text(
                  'Save',
                  style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          );
        },
      ),
    );
    if (created == true && mounted) {
      await ref.read(expenseProvider.notifier).fetchRecurring(widget.organizationId);
      widget.onDataChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = ref.watch(expenseProvider);
    final currency = NumberFormat.currency(symbol: '\$');
    final dateFormat = DateFormat('dd MMM yyyy');
    final templates = state.recurringTemplates;
    final stats = state.recurringStats ?? const RecurringStats();

    if (state.recurringLoading && templates.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: BauhausDesign.primary));
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(expenseProvider.notifier).fetchRecurring(widget.organizationId),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recurring expenses',
                  style: BauhausDesign.getTextTheme(context).headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              IconButton(
                onPressed: _openCreateDialog,
                icon: Icon(Icons.add_circle_outline, color: scheme.onSurface),
                tooltip: 'New recurring expense',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  label: 'Active',
                  value: '${stats.active}',
                  caption: stats.paused > 0 ? '${stats.paused} paused' : 'templates',
                  color: BauhausDesign.success,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  label: 'Monthly',
                  value: currency.format(stats.monthlyEquivalent),
                  caption: 'equivalent',
                  color: BauhausDesign.info,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  label: 'Next run',
                  value: stats.nextRunDate != null ? dateFormat.format(stats.nextRunDate!) : '—',
                  caption: 'upcoming',
                  color: BauhausDesign.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  label: 'Total',
                  value: '${stats.total}',
                  caption: 'templates',
                  color: BauhausDesign.secondary,
                ),
              ),
            ],
          ),
          if (widget.isAdmin) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: BauhausDesign.primary,
                  foregroundColor: scheme.onPrimary,
                  shape: const RoundedRectangleBorder(),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: _processing ? null : _processDue,
                icon: _processing
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: scheme.onPrimary),
                      )
                    : Icon(Icons.play_arrow_rounded, color: scheme.onPrimary),
                label: Text(
                  'Process due now',
                  style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          if (templates.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border.all(color: scheme.outline, width: 2),
              ),
              child: Column(
                children: [
                  Icon(Icons.autorenew, size: 40, color: scheme.onSurfaceVariant),
                  const SizedBox(height: 10),
                  Text(
                    'No recurring expenses',
                    style: BauhausDesign.getTextTheme(context).titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Set up rent, subscriptions or insurance once and they will be logged automatically.',
                    textAlign: TextAlign.center,
                    style: BauhausDesign.getTextTheme(context).bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            ...templates.map(
              (t) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _RecurringCard(
                  template: t,
                  currency: currency,
                  dateFormat: dateFormat,
                  canCancel: t.status == 'active' &&
                      (widget.isAdmin ||
                          t.submittedBy.toLowerCase() == widget.userEmail.toLowerCase()),
                  onCancel: () async {
                    final ok = await ref
                        .read(expenseProvider.notifier)
                        .cancelRecurringTemplate(t.id);
                    if (ok && mounted) {
                      await ref.read(expenseProvider.notifier).fetchRecurring(widget.organizationId);
                      widget.onDataChanged();
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Convenience alias so the notifier can be read in one place.
final expenseNotifier = expenseProvider.notifier;

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final Color color;
  const _StatBox({
    required this.label,
    required this.value,
    required this.caption,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline, width: 2),
        boxShadow: [
          BoxShadow(color: scheme.outline.withValues(alpha: 0.3), offset: const Offset(3, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 24, height: 6, color: color),
          const SizedBox(height: 8),
          Text(
            label,
            style: BauhausLabel(context),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
          ),
          Text(
            caption,
            style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle BauhausLabel(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return BauhausDesign.getTextTheme(context).labelSmall!.copyWith(
    fontWeight: FontWeight.w700,
    color: scheme.onSurfaceVariant,
    letterSpacing: 0.4,
  );
}

class _RecurringCard extends StatelessWidget {
  final RecurringTemplate template;
  final NumberFormat currency;
  final DateFormat dateFormat;
  final bool canCancel;
  final VoidCallback onCancel;
  const _RecurringCard({
    required this.template,
    required this.currency,
    required this.dateFormat,
    required this.canCancel,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = switch (template.status) {
      'active' => BauhausDesign.success,
      'paused' => BauhausDesign.warning,
      _ => BauhausDesign.error,
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline, width: 2),
        boxShadow: [
          BoxShadow(color: scheme.outline.withValues(alpha: 0.3), offset: const Offset(3, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  template.description,
                  style: BauhausDesign.getTextTheme(context).labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                currency.format(template.amount),
                style: BauhausDesign.getTextTheme(context).titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Chip(text: template.frequency),
              _Chip(text: template.category),
              _Chip(text: template.status, color: statusColor),
              if (template.requiresApproval) const _Chip(text: 'needs approval'),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.event_outlined, size: 14, color: scheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  template.nextRunDate != null
                      ? 'Next run ${dateFormat.format(template.nextRunDate!)}'
                      : 'No upcoming run',
                  style: BauhausDesign.getTextTheme(context).bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (template.submittedBy.isNotEmpty)
                Flexible(
                  child: Text(
                    template.submittedBy,
                    style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          if (canCancel) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onCancel,
                icon: Icon(Icons.cancel_outlined, size: 16, color: BauhausDesign.error),
                label: Text(
                  'Cancel template',
                  style: BauhausDesign.getTextTheme(context).labelMedium?.copyWith(
                    color: BauhausDesign.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final Color? color;
  const _Chip({required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = color ?? scheme.surfaceContainerHighest;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color != null ? color!.withValues(alpha: 0.18) : bg,
        border: Border.all(color: scheme.outline, width: 1),
      ),
      child: Text(
        text,
        style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: color ?? scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
