import 'package:carenest/app/features/expenses/models/expense_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/features/expenses/views/add_expense_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../presentation/widgets/enhanced_file_viewer_widget.dart';

class _ExpenseDetailViewBody extends ConsumerWidget {
  final ExpenseModel expense;
  final String adminEmail;
  final String organizationId;
  final String? organizationName;

  const _ExpenseDetailViewBody({
    required this.expense,
    required this.adminEmail,
    required this.organizationId,
    this.organizationName,
  });

  Color _statusColor(TerminalThemeContext t, String status) {
    switch (status) {
      case 'approved':
        return t.lime;
      case 'rejected':
        return t.error;
      case 'pending':
      default:
        return t.orange;
    }
  }

  String _statusLabel(AppLocalizations l10n, String status) {
    switch (status) {
      case 'approved':
        return l10n.approved;
      case 'rejected':
        return l10n.statusRejected;
      case 'pending':
      default:
        return l10n.statsPendingApproval;
    }
  }

  Future<void> _approve(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    await ref
        .read(expenseProvider.notifier)
        .approveExpense(expense.id, adminEmail);
    if (context.mounted) {
      final bg = t.lime;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.expenseApprovedSnack,
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(bg),
            ),
          ),
          backgroundColor: bg,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
      Navigator.pop(context, true);
    }
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    await ref
        .read(expenseProvider.notifier)
        .rejectExpense(expense.id, adminEmail);
    if (context.mounted) {
      final bg = t.error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.expenseRejectedSnack,
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(bg),
            ),
          ),
          backgroundColor: bg,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final currencyFormat = NumberFormat.currency(symbol: '\$');
    final dateFormat = DateFormat('dd/MM/yyyy');
    final l10n = AppLocalizations.of(context)!;
    final statusAccent = _statusColor(t, expense.status);
    final statusText = _statusLabel(l10n, expense.status);
    final receiptFiles = _getReceiptFiles();

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.expensesDetailsTitle,
        subtitle: 'EXPENSE // RECORD',
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(Icons.edit, color: t.onPrimary, size: 20),
            tooltip: 'Edit',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddExpenseView(
                    adminEmail: adminEmail,
                    organizationId: organizationId,
                    organizationName: organizationName,
                    expenseToEdit: expense,
                  ),
                ),
              ).then((updated) {
                if (!context.mounted) return;
                if (updated == true) {
                  Navigator.pop(context, true);
                }
              });
            },
          ),
          PopupMenuButton<String>(
            color: t.panel,
            icon: Icon(Icons.more_vert, color: t.onPrimary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: t.line, width: 1.5),
            ),
            onSelected: (value) async {
              if (value == 'delete') {
                _showDeleteConfirmation(context, ref);
              } else if (value == 'approve') {
                await _approve(context, ref);
              } else if (value == 'reject') {
                await _reject(context, ref);
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              if (expense.status == 'pending')
                PopupMenuItem<String>(
                  value: 'approve',
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: t.lime, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        l10n.approveAction,
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                    ],
                  ),
                ),
              if (expense.status == 'pending')
                PopupMenuItem<String>(
                  value: 'reject',
                  child: Row(
                    children: [
                      Icon(Icons.cancel, color: t.error, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        l10n.rejectAction,
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                    ],
                  ),
                ),
              PopupMenuItem<String>(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: t.error, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      l10n.deleteAction,
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w700,
                        color: t.error,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          children: [
            // Hero total claimed card
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              borderWidth: 1.5,
              stripeColor: statusAccent,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOTAL CLAIMED',
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.9,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              currencyFormat.format(expense.amount),
                              style: t
                                  .mono(
                                    size: 28,
                                    weight: FontWeight.w800,
                                    color: t.text,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    height: 1.05,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      TerminalStatusChip(
                        label: statusText,
                        color: statusAccent,
                        filled: true,
                        showLed: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: t.line, height: 1, thickness: 1),
                  const SizedBox(height: 10),
                  Text(
                    expense.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 16,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      TerminalStatusChip(
                        label: expense.category,
                        color: t.muted,
                        fontSize: 9.5,
                      ),
                      TerminalStatusChip(
                        label: dateFormat.format(expense.date),
                        color: t.muted,
                        fontSize: 9.5,
                      ),
                      if (expense.isRecurring)
                        TerminalStatusChip(
                          label: expense.recurringFrequency != null
                              ? expense.recurringFrequency!
                              : 'Recurring',
                          color: t.cobalt,
                          fontSize: 9.5,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (_hasReceiptFiles()) ...[
              const SizedBox(height: 14),
              TerminalSectionBar(
                title: l10n.attachedFilesLabel,
                trailing: '${receiptFiles.length} FILE(S)',
                accent: t.lime,
              ),
              const SizedBox(height: 8),
              TerminalPanel(
                color: t.card,
                borderColor: t.line,
                padding: const EdgeInsets.all(12),
                child: EnhancedFileViewerWidget(
                  filePaths: receiptFiles,
                  description: _getFileDescription(),
                ),
              ),
            ],
            if (expense.description != null &&
                expense.description!.isNotEmpty) ...[
              const SizedBox(height: 14),
              TerminalSectionBar(
                title: l10n.expenseDescriptionLabel,
                accent: t.cobalt,
              ),
              const SizedBox(height: 8),
              TerminalPanel(
                color: t.card,
                borderColor: t.line,
                padding: const EdgeInsets.all(14),
                child: Text(
                  expense.description!,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w500,
                    color: t.text,
                    height: 1.45,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TerminalSectionBar(title: 'Ledger Metadata', accent: t.muted),
            const SizedBox(height: 8),
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildLedgerRow(
                    context,
                    l10n.submittedByLabel,
                    expense.submittedBy,
                  ),
                  if (expense.approvedBy != null) ...[
                    Divider(color: t.line, height: 1, thickness: 1),
                    _buildLedgerRow(
                      context,
                      l10n.reviewedByLabel,
                      expense.approvedBy!,
                    ),
                  ],
                  Divider(color: t.line, height: 1, thickness: 1),
                  _buildLedgerRow(context, 'CATEGORY', expense.category),
                  Divider(color: t.line, height: 1, thickness: 1),
                  _buildLedgerRow(
                    context,
                    'DATE',
                    dateFormat.format(expense.date),
                  ),
                  Divider(color: t.line, height: 1, thickness: 1),
                  _buildLedgerRow(
                    context,
                    l10n.createdLabel,
                    dateFormat.format(expense.createdAt),
                  ),
                  if (expense.updatedAt != null) ...[
                    Divider(color: t.line, height: 1, thickness: 1),
                    _buildLedgerRow(
                      context,
                      l10n.lastUpdatedLabel,
                      dateFormat.format(expense.updatedAt!),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: expense.status == 'pending'
          ? TerminalBottomActionBar(
              child: Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: l10n.rejectAction,
                      outlined: true,
                      borderColor: t.error,
                      foreground: t.error,
                      icon: Icons.close,
                      uppercase: false,
                      onPressed: () => _reject(context, ref),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalActionButton(
                      label: l10n.approveAction,
                      background: t.lime,
                      icon: Icons.check,
                      uppercase: false,
                      onPressed: () => _approve(context, ref),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  bool _hasReceiptFiles() {
    return (expense.receiptFiles != null && expense.receiptFiles!.isNotEmpty) ||
        (expense.receiptPhotos != null && expense.receiptPhotos!.isNotEmpty) ||
        (expense.receiptUrl != null && expense.receiptUrl!.isNotEmpty);
  }

  List<String> _getReceiptFiles() {
    if (expense.receiptFiles != null && expense.receiptFiles!.isNotEmpty) {
      return expense.receiptFiles!;
    } else if (expense.receiptPhotos != null &&
        expense.receiptPhotos!.isNotEmpty) {
      return expense.receiptPhotos!;
    } else if (expense.receiptUrl != null && expense.receiptUrl!.isNotEmpty) {
      return [expense.receiptUrl!];
    }
    return [];
  }

  String? _getFileDescription() {
    return expense.fileDescription ?? expense.photoDescription;
  }

  Widget _buildLedgerRow(BuildContext context, String label, String value) {
    final t = TerminalTheme.forContext(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label.toUpperCase(),
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: t
                  .mono(size: 12, weight: FontWeight.w700, color: t.text)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        final l10n = AppLocalizations.of(dialogContext)!;
        final t = TerminalTheme.forContext(dialogContext);
        return AlertDialog(
          backgroundColor: t.panel,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.error, width: 1.5),
          ),
          title: Text(
            l10n.deleteExpenseTitle.toUpperCase(),
            style: t.display(size: 16, weight: FontWeight.w800, color: t.text),
          ),
          content: Text(
            l10n.deleteExpenseMessage,
            style: t.mono(
              size: 12,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.4,
            ),
          ),
          actions: [
            TerminalActionButton(
              label: l10n.cancelButton,
              outlined: true,
              expand: false,
              height: 40,
              uppercase: false,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            TerminalActionButton(
              label: l10n.deleteButton,
              background: t.error,
              expand: false,
              height: 40,
              uppercase: false,
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await ref
                    .read(expenseProvider.notifier)
                    .deleteExpense(expense.id);
                if (context.mounted) {
                  final bg = t.error;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n.expenseDeletedSnack,
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w700,
                          color: terminalInkOn(bg),
                        ),
                      ),
                      backgroundColor: bg,
                      behavior: SnackBarBehavior.floating,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                  );
                  Navigator.pop(context, true);
                }
              },
            ),
          ],
        );
      },
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [ExpenseDetailView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class ExpenseDetailView extends StatelessWidget {
  final ExpenseModel expense;
  final String adminEmail;
  final String organizationId;
  final String? organizationName;

  const ExpenseDetailView({
    super.key,
    required this.expense,
    required this.adminEmail,
    required this.organizationId,
    this.organizationName,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ExpenseDetailViewBody(
        expense: expense,
        adminEmail: adminEmail,
        organizationId: organizationId,
        organizationName: organizationName,
      ),
    );
  }
}
