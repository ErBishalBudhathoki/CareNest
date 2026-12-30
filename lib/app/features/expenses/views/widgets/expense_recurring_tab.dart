import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/expenses/models/expense_analytics_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';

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
  ConsumerState<ExpenseRecurringTab> createState() =>
      _ExpenseRecurringTabState();
}

class _ExpenseRecurringTabState extends ConsumerState<ExpenseRecurringTab> {
  static const _frequencies = [
    'daily',
    'weekly',
    'biweekly',
    'monthly',
    'quarterly',
    'yearly',
  ];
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
    final ok = result['success'] == true;
    final t = TerminalTheme.forContext(context);
    final bg = ok ? t.lime : t.error;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Processed recurring expenses: $created created${errors > 0 ? ' ($errors errors)' : ''}'
              : (result['message'] ?? 'Could not process recurring expenses'),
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
          final t = TerminalTheme.forContext(dialogContext);
          return AlertDialog(
            backgroundColor: t.panel,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: t.lime, width: 1.5),
            ),
            title: Text(
              'NEW RECURRING EXPENSE',
              style: t.display(
                size: 16,
                weight: FontWeight.w800,
                color: t.text,
                letterSpacing: 0.6,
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
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w600,
                      color: t.text,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Description *',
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
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('recurring-amount'),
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
                      labelText: 'Amount (AUD) *',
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
                  const SizedBox(height: 10),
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
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) =>
                        setDialogState(() => category = v ?? category),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: frequency,
                    isExpanded: true,
                    dropdownColor: t.panel,
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w600,
                      color: t.text,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Frequency',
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
                    items: _frequencies
                        .map(
                          (f) => DropdownMenuItem(
                            value: f,
                            child: Text(f[0].toUpperCase() + f.substring(1)),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setDialogState(() => frequency = v ?? frequency),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Start: ${DateFormat('dd/MM/yyyy').format(startDate)}',
                          style: t.mono(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: t.text,
                          ),
                        ),
                      ),
                      TerminalActionButton(
                        label: 'Change',
                        outlined: true,
                        expand: false,
                        height: 34,
                        uppercase: false,
                        onPressed: () async {
                          final picked = await showBauhausDatePicker(
                            context: dialogContext,
                            initialDate: startDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setDialogState(() => startDate = picked);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Requires approval',
                          style: t.mono(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: t.text,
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
              TerminalActionButton(
                label: 'Cancel',
                outlined: true,
                expand: false,
                height: 40,
                uppercase: false,
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              TerminalActionButton(
                key: const Key('recurring-save'),
                label: 'Save',
                expand: false,
                height: 40,
                uppercase: false,
                onPressed: () async {
                  final description = descriptionController.text.trim();
                  final amount =
                      double.tryParse(amountController.text.trim()) ?? 0;
                  if (description.isEmpty || amount <= 0) return;
                  final ok = await ref
                      .read(expenseProvider.notifier)
                      .createRecurringTemplate({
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
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop(ok);
                  }
                },
              ),
            ],
          );
        },
      ),
    );
    if (created == true && mounted) {
      await ref
          .read(expenseProvider.notifier)
          .fetchRecurring(widget.organizationId);
      widget.onDataChanged();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(expenseProvider);
    final currency = NumberFormat.currency(symbol: '\$');
    final dateFormat = DateFormat('dd MMM yyyy');
    final templates = state.recurringTemplates;
    final stats = state.recurringStats ?? const RecurringStats();

    if (state.recurringLoading && templates.isEmpty) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }

    return RefreshIndicator(
      color: t.lime,
      backgroundColor: t.panel,
      onRefresh: () => ref
          .read(expenseProvider.notifier)
          .fetchRecurring(widget.organizationId),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          96 + MediaQuery.of(context).padding.bottom,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: TerminalSectionBar(
                  title: 'Recurring templates',
                  trailing: 'AUTO-DISPATCH',
                  accent: t.lime,
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: 'New recurring expense',
                child: TerminalActionButton(
                  label: '+ ADD',
                  expand: false,
                  height: 36,
                  onPressed: _openCreateDialog,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TerminalKpiTile(
                  label: 'Active',
                  value: '${stats.active}',
                  detail: stats.paused > 0
                      ? '${stats.paused} paused'
                      : 'templates',
                  accent: t.lime,
                  valueColor: t.lime,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TerminalKpiTile(
                  label: 'Monthly',
                  value: currency.format(stats.monthlyEquivalent),
                  detail: 'equivalent',
                  accent: t.cobalt,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TerminalKpiTile(
                  label: 'Next run',
                  value: stats.nextRunDate != null
                      ? dateFormat.format(stats.nextRunDate!)
                      : '—',
                  detail: 'upcoming',
                  accent: t.lime,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TerminalKpiTile(
                  label: 'Total',
                  value: '${stats.total}',
                  detail: 'templates',
                  accent: t.orange,
                ),
              ),
            ],
          ),
          if (widget.isAdmin) ...[
            const SizedBox(height: 14),
            TerminalActionButton(
              label: 'Process due now',
              icon: Icons.play_arrow_rounded,
              isLoading: _processing,
              uppercase: false,
              onPressed: _processing ? null : _processDue,
            ),
          ],
          const SizedBox(height: 18),
          if (templates.isEmpty)
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              stripeColor: t.line,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(Icons.autorenew, size: 38, color: t.muted),
                  const SizedBox(height: 10),
                  Text(
                    'No recurring expenses',
                    style: t.display(
                      size: 16,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Set up rent, subscriptions or insurance once and they will be logged automatically.',
                    textAlign: TextAlign.center,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w500,
                      color: t.muted,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            )
          else
            ...templates.map(
              (tpl) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RecurringCard(
                  template: tpl,
                  currency: currency,
                  dateFormat: dateFormat,
                  canCancel:
                      tpl.status == 'active' &&
                      (widget.isAdmin ||
                          tpl.submittedBy.toLowerCase() ==
                              widget.userEmail.toLowerCase()),
                  onCancel: () async {
                    final ok = await ref
                        .read(expenseProvider.notifier)
                        .cancelRecurringTemplate(tpl.id);
                    if (ok && mounted) {
                      await ref
                          .read(expenseProvider.notifier)
                          .fetchRecurring(widget.organizationId);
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
    final t = TerminalTheme.forContext(context);
    final statusColor = switch (template.status) {
      'active' => t.lime,
      'paused' => t.orange,
      _ => t.error,
    };
    final freqColor = template.status == 'active' ? t.cobalt : t.muted;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: statusColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  template.description,
                  style: t.display(
                    size: 14.5,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: template.status,
                color: statusColor,
                showLed: true,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TerminalStatusChip(
                label: template.frequency,
                color: freqColor,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              ),
              TerminalStatusChip(
                label: template.category,
                color: t.muted,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              ),
              if (template.requiresApproval)
                TerminalStatusChip(
                  label: 'needs approval',
                  color: t.orange,
                  fontSize: 9,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.event_outlined, size: 13, color: t.muted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  template.nextRunDate != null
                      ? 'NEXT: ${dateFormat.format(template.nextRunDate!).toUpperCase()}'
                      : 'NO UPCOMING RUN',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w600,
                    color: t.muted,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              if (template.submittedBy.isNotEmpty)
                Flexible(
                  child: Text(
                    template.submittedBy,
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w500,
                      color: t.muted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'AMOUNT',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.7,
                ),
              ),
              const Spacer(),
              Text(
                currency.format(template.amount),
                style: t
                    .mono(size: 15, weight: FontWeight.w800, color: t.text)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          if (canCancel) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TerminalActionButton(
                label: 'Cancel template',
                icon: Icons.cancel_outlined,
                outlined: true,
                borderColor: t.error,
                foreground: t.error,
                expand: false,
                height: 36,
                uppercase: false,
                onPressed: onCancel,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
