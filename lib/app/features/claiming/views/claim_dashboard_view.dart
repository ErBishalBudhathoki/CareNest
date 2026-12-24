import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/claiming/models/claim_import_result.dart';
import 'package:carenest/app/features/claiming/models/claim_models.dart';
import 'package:carenest/app/features/claiming/viewmodels/claim_viewmodel.dart';
import 'package:carenest/app/features/documents/services/document_send_service.dart';
import 'package:carenest/app/features/documents/widgets/send_document_sheet.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// NDIS claiming dashboard (Phase 6): generate a Bulk Payment Request CSV for
/// NDIA-managed claims and import the returned results file.
class ClaimDashboardView extends ConsumerStatefulWidget {
  const ClaimDashboardView({super.key});

  @override
  ConsumerState<ClaimDashboardView> createState() => _ClaimDashboardViewState();
}

class _ClaimDashboardViewState extends ConsumerState<ClaimDashboardView> {
  DateTimeRange? _range;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(claimViewModelProvider.notifier).load();
    });
  }

  String _iso(DateTime d) => d.toIso8601String().split('T').first;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(claimViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          AppLocalizations.of(context)!.ndisClaiming,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Pick period & generate',
            icon: Icon(
              Icons.playlist_add_check,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            onPressed: state.isLoading ? null : _pickRangeAndGenerate,
          ),
        ],
      ),
      body: state.isLoading && state.batches.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => ref.read(claimViewModelProvider.notifier).load(),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    sliver: SliverList.list(
                      children: [
                        if (state.error != null)
                          _buildError(context, state.error!),
                        if (state.lastImport != null)
                          _buildImportResult(context, state.lastImport!),
                        if (state.validation != null &&
                            state.validation!.errors.isNotEmpty)
                          _buildValidation(context, state.validation!),
                        if (state.lastCsv != null && state.lastCsv!.isNotEmpty)
                          _buildCsvActions(context, state.lastCsv!),
                        Text(
                          'Batches',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        if (state.batches.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Text(
                              'No claim batches yet.\nTap the checkmark to generate one.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverList.builder(
                      itemCount: state.batches.length,
                      itemBuilder: (context, index) =>
                          _buildBatchCard(state.batches[index]),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  /// Reconciliation outcome of the last results import. A `partial` or
  /// `failed` import is a real business outcome, not an error: it has to stay
  /// on screen with the accepted/rejected/unmatched counts, because a claim
  /// officer has to re-submit or chase the rejected lines.
  Widget _buildImportResult(BuildContext context, ClaimImportResult result) {
    final theme = Theme.of(context);
    final clean = result.isClean;
    return Card(
      color: clean
          ? theme.colorScheme.primaryContainer
          : theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              clean
                  ? 'Results imported'
                  : 'Results imported — attention needed',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(result.summaryLine),
            if (result.batchStatus.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Batch status: ${result.batchStatus}'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, String message) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(padding: const EdgeInsets.all(12), child: Text(message)),
    );
  }

  Widget _buildValidation(BuildContext context, ClaimValidation validation) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pre-export validation failed',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            ...validation.errors
                .take(20)
                .map((e) => Text('• ${e.field}: ${e.message}')),
            if (validation.warnings.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...validation.warnings.take(5).map((w) => Text('⚠ ${w.message}')),
            ],
          ],
        ),
      ),
    );
  }

  static bool _isPickerCancel(Object error) {
    if (error is! PlatformException) return false;
    final code = error.code.toLowerCase();
    final message = (error.message ?? '').toLowerCase();
    return code == 'cancel' ||
        code == 'cancelled' ||
        code == 'canceled' ||
        code == 'already_active' ||
        message.contains('cancel');
  }

  Future<void> _saveCsv(String csv) async {
    if (csv.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('There is no CSV content to save.')),
        );
      }
      return;
    }
    try {
      final path = await FilePicker.saveFile(
        dialogTitle: 'Save claim batch CSV',
        fileName:
            'claim_batch_${DateTime.now().millisecondsSinceEpoch}.csv',
        type: FileType.custom,
        allowedExtensions: const ['csv'],
        bytes: Uint8List.fromList(utf8.encode(csv)),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            path == null
                ? 'Save cancelled'
                : 'Claim batch CSV saved',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isPickerCancel(e)
                ? 'Save cancelled'
                : 'Could not save CSV: $e',
          ),
        ),
      );
    }
  }

  Future<void> _sendCsv(String csv) async {
    final state = ref.read(claimViewModelProvider);
    final batch = state.activeBatch;
    if (batch == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Generate a claim batch before sending the CSV.'),
          ),
        );
      }
      return;
    }
    final batchLabel = batch.id.length > 8
        ? batch.id.substring(batch.id.length - 8)
        : batch.id;
    String fmtPeriodDate(String? raw) {
      if (raw == null || raw.isEmpty) return '';
      final parsed = DateTime.tryParse(raw);
      if (parsed == null) return raw;
      final d = parsed.toUtc();
      final m = d.month.toString().padLeft(2, '0');
      final day = d.day.toString().padLeft(2, '0');
      return '${d.year}-$m-$day';
    }

    final periodFrom = fmtPeriodDate(batch.period?.from);
    final periodTo = fmtPeriodDate(batch.period?.to);
    final periodText =
        '$periodFrom${periodFrom.isNotEmpty && periodTo.isNotEmpty ? ' to ' : ''}$periodTo';
    final fileName = 'claim_batch_$batchLabel.csv';
    final bytes = utf8.encode(csv);
    final adminEmail = ref.read(app_providers.userEmailProvider) ?? '';
    final api = ref.read(app_providers.apiMethodProvider);
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    await showSendDocumentSheet(
      context,
      documentTitle: 'NDIS claim batch $batchLabel',
      contextSummary:
          '${periodText.isNotEmpty ? '$periodText · ' : ''}'
          '${batch.totals.lines} lines · ${currency.format(batch.totals.amount)}',
      attachmentName: fileName,
      attachmentSizeBytes: bytes.length,
      defaultRecipient: adminEmail,
      adminEmail: adminEmail,
      sendLabel: 'SEND CLAIM CSV',
      onSend: (recipient, note) => DocumentSendService(api).send(
        type: 'claim_batch',
        documentId: batch.id,
        recipientEmail: recipient,
        message: note,
        csvContent: csv,
        fileName: fileName,
      ),
      onSent: () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Claim CSV sent')),
          );
        }
      },
    );
  }

  Widget _buildCsvActions(BuildContext context, String csv) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.table_view_outlined),
        title: Text(AppLocalizations.of(context)!.generatedCsvReady),
        subtitle: Text('${csv.split('\n').length - 1} rows'),
        trailing: Wrap(
          spacing: 4,
          children: [
            IconButton(
              tooltip: 'Copy CSV',
              icon: const Icon(Icons.copy),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csv));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.csvCopiedToClipboard,
                      ),
                    ),
                  );
                }
              },
            ),
            IconButton(
              tooltip: 'Save CSV',
              icon: const Icon(Icons.download_rounded),
              onPressed: () => _saveCsv(csv),
            ),
            IconButton(
              tooltip: 'Send CSV',
              icon: const Icon(Icons.send_rounded),
              onPressed: () => _sendCsv(csv),
            ),
            IconButton(
              tooltip: 'View CSV',
              icon: const Icon(Icons.visibility_outlined),
              onPressed: () => _showCsv(csv),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBatchCard(ClaimBatch batch) {
    final theme = Theme.of(context);
    final period = batch.period;
    return Card(
      child: ListTile(
        leading: Icon(
          _statusIcon(batch.status),
          color: _statusColor(theme, batch.status),
        ),
        title: Text(
          'Batch ${batch.id.substring(0, batch.id.length.clamp(0, 8))}',
        ),
        subtitle: Text(
          '${batch.status} · ${batch.totals.lines} lines · '
          '\$${batch.totals.amount.toStringAsFixed(2)}'
          '${batch.remittance != null && batch.remittance!.paidAmount > 0 ? '\nPaid \$${batch.remittance!.paidAmount.toStringAsFixed(2)} · '
                    'Outstanding \$${(batch.totals.amount - batch.remittance!.paidAmount).clamp(0, double.infinity).toStringAsFixed(2)}' : ''}'
          '${period?.from != null ? '\n${period!.from!.substring(0, 10)} → ${period.to!.substring(0, 10)}' : ''}',
        ),
        isThreeLine:
            period?.from != null ||
            (batch.remittance != null && batch.remittance!.paidAmount > 0),
        onTap: () => _showBatchDetail(batch.id),
        trailing: PopupMenuButton<String>(
          tooltip: 'Claim actions',
          onSelected: (action) {
            switch (action) {
              case 'submit':
                _submitBatch(batch.id);
                break;
              case 'results':
                _importResults(batch.id);
                break;
              case 'remittance':
                _recordRemittance(batch);
                break;
              case 'resubmit':
                _resubmitRejected(batch.id);
                break;
            }
          },
          itemBuilder: (context) => [
            if (['generated', 'partial', 'failed'].contains(batch.status))
              PopupMenuItem(
                value: 'submit',
                child: Text(AppLocalizations.of(context)!.markSubmitted),
              ),
            if (batch.status != 'paid')
              PopupMenuItem(
                value: 'results',
                child: Text(AppLocalizations.of(context)!.importResultsFile),
              ),
            if ([
              'submitted',
              'reconciled',
              'partial',
              'failed',
              'paid',
            ].contains(batch.status))
              PopupMenuItem(
                value: 'remittance',
                child: Text(AppLocalizations.of(context)!.recordPayment),
              ),
            if (['partial', 'failed'].contains(batch.status) &&
                batch.resubmittedBatchId == null)
              PopupMenuItem(
                value: 'resubmit',
                child: Text(AppLocalizations.of(context)!.resubmitRejected),
              ),
          ],
        ),
      ),
    );
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'submitted':
        return Icons.outbox_outlined;
      case 'reconciled':
        return Icons.verified_outlined;
      case 'paid':
        return Icons.payments_outlined;
      case 'partial':
        return Icons.rule_folder_outlined;
      case 'failed':
        return Icons.error_outline;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  Color _statusColor(ThemeData theme, String status) {
    switch (status) {
      case 'submitted':
        return theme.colorScheme.secondary;
      case 'reconciled':
        return theme.colorScheme.primary;
      case 'paid':
        return theme.colorScheme.primary;
      case 'partial':
        return theme.colorScheme.tertiary;
      case 'failed':
        return theme.colorScheme.error;
      default:
        return theme.colorScheme.onSurfaceVariant;
    }
  }

  Future<void> _submitBatch(String batchId) async {
    final controller = TextEditingController();
    final portalReference = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.markClaimBatchSubmitted),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Portal reference (optional)',
            hintText: 'PACE / myplace receipt reference',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(AppLocalizations.of(context)!.markSubmitted),
          ),
        ],
      ),
    );
    if (portalReference == null || !mounted) return;

    final ok = await ref
        .read(claimViewModelProvider.notifier)
        .submitBatch(batchId, portalReference: portalReference);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Batch marked submitted.'
              : ref.read(claimViewModelProvider).error ?? 'Submit failed.',
        ),
      ),
    );
  }

  Future<void> _recordRemittance(ClaimBatch batch) async {
    final amountController = TextEditingController(
      text: batch.totals.amount.toStringAsFixed(2),
    );
    final referenceController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.recordNdiaPayment),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Paid amount',
                prefixText: '\$ ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: referenceController,
              decoration: const InputDecoration(
                labelText: 'Remittance reference (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(AppLocalizations.of(context)!.savePayment),
          ),
        ],
      ),
    );
    if (result != true || !mounted) return;

    final paidAmount = double.tryParse(amountController.text.trim());
    if (paidAmount == null || paidAmount < 0) return;
    final ok = await ref
        .read(claimViewModelProvider.notifier)
        .recordRemittance(
          batch.id,
          paidAmount: paidAmount,
          reference: referenceController.text.trim(),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Payment recorded.'
              : ref.read(claimViewModelProvider).error ??
                    'Payment recording failed.',
        ),
      ),
    );
  }

  Future<void> _resubmitRejected(String batchId) async {
    final ok = await ref
        .read(claimViewModelProvider.notifier)
        .resubmitRejected(batchId);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Rejected lines resubmitted in a new batch.'
              : ref.read(claimViewModelProvider).error ??
                    'Resubmission failed.',
        ),
      ),
    );
  }

  Future<void> _pickRangeAndGenerate() async {
    final now = DateTime.now();
    final picked = await showBauhausDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialStart: _range?.start ?? DateTime(now.year, now.month, 1),
      initialEnd: _range?.end ?? now,
    );
    if (picked == null || !mounted) return;
    setState(() => _range = picked);

    final csv = await ref
        .read(claimViewModelProvider.notifier)
        .generate(from: _iso(picked.start), to: _iso(picked.end));
    if (csv != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.claimBatchGenerated),
        ),
      );
    }
  }

  Future<void> _importResults(String batchId) async {
    final controller = TextEditingController();
    final content = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.importResultsFile),
        content: TextField(
          controller: controller,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Paste the Bulk Payment Results File (CSV) contents',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(AppLocalizations.of(context)!.importAction),
          ),
        ],
      ),
    );

    if (content == null || content.isEmpty || !mounted) return;
    final result = await ref
        .read(claimViewModelProvider.notifier)
        .importResults(batchId, content);
    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.isClean
                ? 'Results imported. ${result.summaryLine}'
                : 'Results imported with issues — ${result.summaryLine}',
          ),
          backgroundColor: result.isClean
              ? null
              : Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _showBatchDetail(String batchId) async {
    await ref.read(claimViewModelProvider.notifier).openBatch(batchId);
    if (!mounted) return;
    final state = ref.read(claimViewModelProvider);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Claim lines (${state.activeLines.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (state.activeBatch?.remittance != null) ...[
              const SizedBox(height: 4),
              Text(
                '${state.activeBatch!.remittance!.status.replaceAll('_', ' ')} · '
                'Paid \$${state.activeBatch!.remittance!.paidAmount.toStringAsFixed(2)} '
                'of \$${state.activeBatch!.totals.amount.toStringAsFixed(2)}'
                '${state.activeBatch!.remittance!.reference.isNotEmpty ? ' · ${state.activeBatch!.remittance!.reference}' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 8),
            ...state.activeLines.map((line) {
              final paid = line.paidAmount > 0
                  ? '\nPaid \$${line.paidAmount.toStringAsFixed(2)}'
                        '${line.remittanceReference.isNotEmpty ? ' · ${line.remittanceReference}' : ''}'
                  : '';
              final rejected = line.rejectionReason.isNotEmpty
                  ? '\nRejected: ${line.rejectionReason}'
                  : '';
              return ListTile(
                dense: true,
                leading: Icon(
                  line.status == 'rejected'
                      ? Icons.close
                      : line.paidAmount > 0
                      ? Icons.payments_outlined
                      : Icons.check,
                  color: line.status == 'rejected'
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.primary,
                ),
                title: Text(line.supportNumber),
                subtitle: Text(
                  '${line.claimReference}\n'
                  '${line.quantity} × \$${line.unitPrice.toStringAsFixed(2)} '
                  '= \$${line.requestedAmount.toStringAsFixed(2)}'
                  '$paid$rejected',
                ),
                isThreeLine: true,
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _showCsv(String csv) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.bulkPaymentRequestCsv),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(csv, style: const TextStyle(fontSize: 11)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context)!.close),
          ),
        ],
      ),
    );
  }
}
