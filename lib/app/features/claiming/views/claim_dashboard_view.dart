import 'dart:convert';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/claiming/models/claim_import_result.dart';
import 'package:carenest/app/features/claiming/models/claim_models.dart';
import 'package:carenest/app/features/claiming/viewmodels/claim_viewmodel.dart';
import 'package:carenest/app/features/documents/services/document_send_service.dart';
import 'package:carenest/app/features/documents/widgets/send_document_sheet.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Dark Kinetic Terminal NDIS claiming dashboard: generate Bulk Payment Request
/// CSVs, import returned results files, track remittances, and resubmit errors.
class ClaimDashboardView extends ConsumerStatefulWidget {
  const ClaimDashboardView({super.key});

  @override
  ConsumerState<ClaimDashboardView> createState() => _ClaimDashboardViewState();
}

enum _ClaimFilter { all, ready, submitted, paid, error }

class _ClaimDashboardViewState extends ConsumerState<ClaimDashboardView> {
  DateTimeRange? _range;
  _ClaimFilter _filter = _ClaimFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(claimViewModelProvider.notifier).load();
    });
  }

  String _iso(DateTime d) => d.toIso8601String().split('T').first;

  String _formatPeriod(ClaimPeriod? period) {
    final fromRaw = period?.from;
    final toRaw = period?.to;
    if (fromRaw == null || fromRaw.isEmpty) return '';
    final fmt = DateFormat('dd MMM');
    final fmtYear = DateFormat('dd MMM yyyy');
    final fromDate = DateTime.tryParse(fromRaw);
    final toDate = toRaw != null ? DateTime.tryParse(toRaw) : null;
    if (fromDate == null) {
      return toRaw != null && toRaw.isNotEmpty
          ? '${fromRaw.substring(0, fromRaw.length.clamp(0, 10))} - ${toRaw.substring(0, toRaw.length.clamp(0, 10))}'
          : fromRaw.substring(0, fromRaw.length.clamp(0, 10));
    }
    if (toDate == null) return fmtYear.format(fromDate).toUpperCase();
    return '${fmt.format(fromDate)} - ${fmtYear.format(toDate)}'.toUpperCase();
  }

  List<ClaimBatch> _applyFilter(List<ClaimBatch> batches) {
    switch (_filter) {
      case _ClaimFilter.all:
        return batches;
      case _ClaimFilter.ready:
        return batches.where((b) => b.status == 'generated').toList();
      case _ClaimFilter.submitted:
        return batches
            .where((b) => b.status == 'submitted' || b.status == 'reconciled')
            .toList();
      case _ClaimFilter.paid:
        return batches.where((b) => b.status == 'paid').toList();
      case _ClaimFilter.error:
        return batches
            .where((b) => b.status == 'partial' || b.status == 'failed')
            .toList();
    }
  }

  Color _statusAccent(TerminalThemeContext t, String status) {
    switch (status) {
      case 'generated':
      case 'reconciled':
      case 'paid':
        return t.lime;
      case 'submitted':
        return t.cobalt;
      case 'partial':
        return t.orange;
      case 'failed':
        return t.error;
      default:
        return t.muted;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'generated':
        return 'READY';
      case 'failed':
        return 'ERROR';
      default:
        return status.toUpperCase();
    }
  }

  ThemeData _fieldTheme(BuildContext context, TerminalThemeContext t) {
    final base = Theme.of(context);
    OutlineInputBorder outline(Color color, [double width = 1.0]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: color, width: width),
        );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        bodyMedium: t.mono(size: 12.5, weight: FontWeight.w600, color: t.text),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: t.bg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        hintStyle: t.mono(size: 11.5, weight: FontWeight.w500, color: t.muted),
        errorStyle: t.mono(size: 10.5, weight: FontWeight.w600, color: t.error),
        border: outline(t.line),
        enabledBorder: outline(t.line),
        focusedBorder: outline(t.lime, 1.5),
        errorBorder: outline(t.error, 1.5),
        focusedErrorBorder: outline(t.error, 1.5),
      ),
    );
  }

  void _showSnack(String message, {bool isError = false}) {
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
        backgroundColor: bg,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
    );
  }

  Widget _buildFilterStrip(TerminalThemeContext t) {
    const items = [
      (_ClaimFilter.all, 'ALL'),
      (_ClaimFilter.ready, 'READY'),
      (_ClaimFilter.submitted, 'SUBMITTED'),
      (_ClaimFilter.paid, 'PAID'),
      (_ClaimFilter.error, 'ERROR'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            InkWell(
              onTap: () => setState(() => _filter = items[i].$1),
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _filter == items[i].$1 ? t.lime : t.panel,
                  border: Border.all(
                    color: _filter == items[i].$1 ? t.lime : t.line,
                    width: 1,
                  ),
                ),
                child: Text(
                  items[i].$2,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: _filter == items[i].$1 ? t.onPrimary : t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(claimViewModelProvider);
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final compactMoney = NumberFormat.currency(
      locale: 'en_AU',
      symbol: r'$',
      decimalDigits: 0,
    );

    final readyTotal = state.batches
        .where((b) => b.status == 'generated')
        .fold<double>(0, (sum, b) => sum + b.totals.amount);
    final submittedCount = state.batches
        .where((b) => b.status == 'submitted')
        .length;
    final issueCount = state.batches
        .where((b) => b.status == 'partial' || b.status == 'failed')
        .length;

    final filtered = _applyFilter(state.batches);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.ndisClaiming,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              heightFactor: 1,
              child: Text(
                'BULK // CSV',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: t.onPrimary,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
      body: state.isLoading && state.batches.isEmpty
          ? BauhausLoadingState(message: 'LOADING CLAIM BATCHES...')
          : RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: () => ref.read(claimViewModelProvider.notifier).load(),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                    sliver: SliverList.list(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TerminalKpiTile(
                                label: 'READY',
                                value: compactMoney.format(readyTotal),
                                accent: t.lime,
                                valueColor: t.lime,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TerminalKpiTile(
                                label: 'SUBMITTED',
                                value: '$submittedCount',
                                accent: t.cobalt,
                                valueColor: t.cobalt,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TerminalKpiTile(
                                label: 'ISSUES',
                                value: '$issueCount',
                                accent: t.orange,
                                valueColor: t.orange,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildFilterStrip(t),
                        const SizedBox(height: 12),
                        if (state.error != null) ...[
                          TerminalNoticeBanner(
                            message: state.error!,
                            isError: true,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (state.lastImport != null) ...[
                          _buildImportResult(t, state.lastImport!),
                          const SizedBox(height: 12),
                        ],
                        if (state.validation != null &&
                            state.validation!.errors.isNotEmpty) ...[
                          _buildValidation(t, state.validation!),
                          const SizedBox(height: 12),
                        ],
                        if (state.lastCsv != null &&
                            state.lastCsv!.isNotEmpty) ...[
                          _buildCsvActions(context, t, state.lastCsv!),
                          const SizedBox(height: 12),
                        ],
                        if (filtered.isEmpty)
                          TerminalPanel(
                            color: t.panel,
                            borderColor: t.line,
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 28,
                                  color: t.muted,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  state.batches.isEmpty
                                      ? 'NO CLAIM BATCHES YET'
                                      : 'NO BATCHES IN THIS FILTER',
                                  textAlign: TextAlign.center,
                                  style: t.mono(
                                    size: 12,
                                    weight: FontWeight.w800,
                                    color: t.text,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  state.batches.isEmpty
                                      ? 'Tap Generate Batch below to build a Bulk Payment Request CSV.'
                                      : 'Switch filter tabs to inspect other claim statuses.',
                                  textAlign: TextAlign.center,
                                  style: t.mono(
                                    size: 11,
                                    weight: FontWeight.w500,
                                    color: t.muted,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                    sliver: SliverList.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildBatchCard(t, filtered[index]),
                      ),
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: 'GENERATE BATCH →',
          height: 48,
          isLoading: state.isLoading && state.batches.isNotEmpty,
          onPressed: state.isLoading ? null : _pickRangeAndGenerate,
        ),
      ),
    );
  }

  /// Reconciliation outcome of the last results import. Kept visible on screen
  /// so claim officers can act on rejected or unmatched lines.
  Widget _buildImportResult(TerminalThemeContext t, ClaimImportResult result) {
    final clean = result.isClean;
    final accent = clean ? t.lime : t.orange;
    return TerminalPanel(
      color: accent.withValues(alpha: t.isLight ? 0.12 : 0.14),
      borderColor: accent,
      borderWidth: 1.5,
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: clean ? 'RECONCILED' : 'ATTENTION',
                color: accent,
                filled: true,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  clean
                      ? 'Results imported'
                      : 'Results imported — attention needed',
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            result.summaryLine,
            style: t.mono(size: 11, weight: FontWeight.w600, color: t.text),
          ),
          if (result.batchStatus.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              'BATCH STATUS: ${result.batchStatus.toUpperCase()}',
              style: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildValidation(TerminalThemeContext t, ClaimValidation validation) {
    return TerminalPanel(
      color: t.error.withValues(alpha: t.isLight ? 0.08 : 0.12),
      borderColor: t.error,
      borderWidth: 1.5,
      stripeColor: t.error,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PRE-EXPORT VALIDATION FAILED',
            style: t.mono(
              size: 11,
              weight: FontWeight.w800,
              color: t.error,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 6),
          ...validation.errors
              .take(20)
              .map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    '• ${e.field}: ${e.message}',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w500,
                      color: t.text,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
          if (validation.warnings.isNotEmpty) ...[
            const SizedBox(height: 6),
            ...validation.warnings
                .take(5)
                .map(
                  (w) => Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '▲ ${w.message}',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w600,
                        color: t.orange,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
          ],
        ],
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
      _showSnack('There is no CSV content to save.', isError: true);
      return;
    }
    try {
      final path = await FilePicker.saveFile(
        dialogTitle: 'Save claim batch CSV',
        fileName: 'claim_batch_${DateTime.now().millisecondsSinceEpoch}.csv',
        type: FileType.custom,
        allowedExtensions: const ['csv'],
        bytes: Uint8List.fromList(utf8.encode(csv)),
      );
      if (!mounted) return;
      _showSnack(path == null ? 'Save cancelled' : 'Claim batch CSV saved');
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        _isPickerCancel(e) ? 'Save cancelled' : 'Could not save CSV: $e',
        isError: !_isPickerCancel(e),
      );
    }
  }

  Future<void> _sendCsv(String csv) async {
    final state = ref.read(claimViewModelProvider);
    final batch = state.activeBatch;
    if (batch == null) {
      _showSnack(
        'Generate a claim batch before sending the CSV.',
        isError: true,
      );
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
      onSent: () => _showSnack('Claim CSV sent'),
    );
  }

  Widget _buildCsvActions(
    BuildContext context,
    TerminalThemeContext t,
    String csv,
  ) {
    final rowCount = (csv.split('\n').length - 1).clamp(0, 999999);
    return TerminalPanel(
      color: t.primaryContainer.withValues(alpha: t.isLight ? 0.25 : 0.45),
      borderColor: t.lime,
      borderWidth: 1,
      stripeColor: t.lime,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(Icons.table_view_outlined, size: 20, color: t.lime),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context)!.generatedCsvReady.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                Text(
                  '$rowCount ROWS',
                  style: t
                      .mono(size: 10, weight: FontWeight.w700, color: t.muted)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy CSV',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.copy, size: 18, color: t.text),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csv));
              if (context.mounted) {
                _showSnack(AppLocalizations.of(context)!.csvCopiedToClipboard);
              }
            },
          ),
          IconButton(
            tooltip: 'Save CSV',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.download_rounded, size: 18, color: t.text),
            onPressed: () => _saveCsv(csv),
          ),
          IconButton(
            tooltip: 'Send CSV',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.send_rounded, size: 18, color: t.text),
            onPressed: () => _sendCsv(csv),
          ),
          IconButton(
            tooltip: 'View CSV',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.visibility_outlined, size: 18, color: t.text),
            onPressed: () => _showCsv(csv),
          ),
        ],
      ),
    );
  }

  Widget _buildBatchCard(TerminalThemeContext t, ClaimBatch batch) {
    final accent = _statusAccent(t, batch.status);
    final shortId = batch.id.substring(0, batch.id.length.clamp(0, 8));
    final periodText = _formatPeriod(batch.period);
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    final hasPaid = batch.remittance != null && batch.remittance!.paidAmount > 0;
    final outstanding = (batch.totals.amount - (batch.remittance?.paidAmount ?? 0))
        .clamp(0.0, double.infinity);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showBatchDetail(batch.id),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1,
          stripeColor: accent,
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'CLM-${shortId.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t
                          .mono(
                            size: 13.5,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.4,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TerminalStatusChip(
                    label: _statusLabel(batch.status),
                    color: accent,
                    showLed: true,
                    fontSize: 9.5,
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Claim actions',
                    color: t.panel,
                    icon: Icon(Icons.more_vert, size: 18, color: t.muted),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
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
                      if ([
                        'generated',
                        'partial',
                        'failed',
                      ].contains(batch.status))
                        PopupMenuItem(
                          value: 'submit',
                          child: Text(
                            AppLocalizations.of(context)!.markSubmitted,
                          ),
                        ),
                      if (batch.status != 'paid')
                        PopupMenuItem(
                          value: 'results',
                          child: Text(
                            AppLocalizations.of(context)!.importResultsFile,
                          ),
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
                          child: Text(
                            AppLocalizations.of(context)!.recordPayment,
                          ),
                        ),
                      if (['partial', 'failed'].contains(batch.status) &&
                          batch.resubmittedBatchId == null)
                        PopupMenuItem(
                          value: 'resubmit',
                          child: Text(
                            AppLocalizations.of(context)!.resubmitRejected,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              if (periodText.isNotEmpty) ...[
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    periodText,
                    style: t
                        .mono(
                          size: 11,
                          weight: FontWeight.w500,
                          color: t.muted,
                          letterSpacing: 0.4,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Divider(color: t.line, height: 1, thickness: 1),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${batch.totals.lines} CLAIM ${batch.totals.lines == 1 ? 'LINE' : 'LINES'}',
                            style: t
                                .mono(
                                  size: 11,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                  letterSpacing: 0.4,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                          if (hasPaid) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Paid ${currency.format(batch.remittance!.paidAmount)} · Due ${currency.format(outstanding)}',
                              style: t
                                  .mono(
                                    size: 10,
                                    weight: FontWeight.w500,
                                    color: t.muted,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ] else if (batch.portalReference.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              'REF ${batch.portalReference}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w500,
                                color: t.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      currency.format(batch.totals.amount),
                      style: t
                          .mono(
                            size: 18,
                            weight: FontWeight.w800,
                            color: t.text,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitBatch(String batchId) async {
    final controller = TextEditingController();
    final t = TerminalTheme.forContext(context);
    final portalReference = await showDialog<String>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.info,
        icon: Icons.outbox_outlined,
        title: Text(
          AppLocalizations.of(context)!.markClaimBatchSubmitted.toUpperCase(),
        ),
        content: Theme(
          data: _fieldTheme(context, t),
          child: BauhausTextField(
            controller: controller,
            label: 'PORTAL REFERENCE (OPTIONAL)',
            hintText: 'PACE / myplace receipt reference',
          ),
        ),
        actions: [
          BauhausActionButton(
            text: AppLocalizations.of(context)!.cancel.toUpperCase(),
            variant: BauhausActionVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          BauhausActionButton(
            text: AppLocalizations.of(context)!.markSubmitted.toUpperCase(),
            variant: BauhausActionVariant.primary,
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
          ),
        ],
      ),
    );
    controller.dispose();
    if (portalReference == null || !mounted) return;

    final ok = await ref
        .read(claimViewModelProvider.notifier)
        .submitBatch(batchId, portalReference: portalReference);
    if (!mounted) return;
    _showSnack(
      ok
          ? 'Batch marked submitted.'
          : ref.read(claimViewModelProvider).error ?? 'Submit failed.',
      isError: !ok,
    );
  }

  Future<void> _recordRemittance(ClaimBatch batch) async {
    final amountController = TextEditingController(
      text: batch.totals.amount.toStringAsFixed(2),
    );
    final referenceController = TextEditingController();
    final t = TerminalTheme.forContext(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.payments_outlined,
        title: Text(
          AppLocalizations.of(context)!.recordNdiaPayment.toUpperCase(),
        ),
        content: Theme(
          data: _fieldTheme(context, t),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BauhausTextField(
                controller: amountController,
                label: 'PAID AMOUNT (\$)',
                hintText: '0.00',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              const SizedBox(height: 12),
              BauhausTextField(
                controller: referenceController,
                label: 'REMITTANCE REFERENCE (OPTIONAL)',
                hintText: 'Bank / NDIA payment ref',
              ),
            ],
          ),
        ),
        actions: [
          BauhausActionButton(
            text: AppLocalizations.of(context)!.cancel.toUpperCase(),
            variant: BauhausActionVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          BauhausActionButton(
            text: AppLocalizations.of(context)!.savePayment.toUpperCase(),
            variant: BauhausActionVariant.primary,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    final paidAmount = double.tryParse(amountController.text.trim());
    final reference = referenceController.text.trim();
    amountController.dispose();
    referenceController.dispose();
    if (result != true || !mounted || paidAmount == null || paidAmount < 0) {
      return;
    }

    final ok = await ref
        .read(claimViewModelProvider.notifier)
        .recordRemittance(
          batch.id,
          paidAmount: paidAmount,
          reference: reference,
        );
    if (!mounted) return;
    _showSnack(
      ok
          ? 'Payment recorded.'
          : ref.read(claimViewModelProvider).error ??
                'Payment recording failed.',
      isError: !ok,
    );
  }

  Future<void> _resubmitRejected(String batchId) async {
    final ok = await ref
        .read(claimViewModelProvider.notifier)
        .resubmitRejected(batchId);
    if (!mounted) return;
    _showSnack(
      ok
          ? 'Rejected lines resubmitted in a new batch.'
          : ref.read(claimViewModelProvider).error ?? 'Resubmission failed.',
      isError: !ok,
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
      _showSnack(AppLocalizations.of(context)!.claimBatchGenerated);
    }
  }

  Future<void> _importResults(String batchId) async {
    final controller = TextEditingController();
    final t = TerminalTheme.forContext(context);
    final content = await showDialog<String>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.info,
        icon: Icons.upload_file_outlined,
        title: Text(
          AppLocalizations.of(context)!.importResultsFile.toUpperCase(),
        ),
        content: Theme(
          data: _fieldTheme(context, t),
          child: BauhausTextField(
            controller: controller,
            maxLines: 8,
            label: 'RESULTS CSV CONTENTS',
            hintText: 'Paste the Bulk Payment Results File (CSV) contents',
          ),
        ),
        actions: [
          BauhausActionButton(
            text: AppLocalizations.of(context)!.cancel.toUpperCase(),
            variant: BauhausActionVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          BauhausActionButton(
            text: AppLocalizations.of(context)!.importAction.toUpperCase(),
            variant: BauhausActionVariant.primary,
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
          ),
        ],
      ),
    );
    controller.dispose();

    if (content == null || content.isEmpty || !mounted) return;
    final result = await ref
        .read(claimViewModelProvider.notifier)
        .importResults(batchId, content);
    if (result != null && mounted) {
      _showSnack(
        result.isClean
            ? 'Results imported. ${result.summaryLine}'
            : 'Results imported with issues — ${result.summaryLine}',
        isError: !result.isClean,
      );
    }
  }

  Future<void> _showBatchDetail(String batchId) async {
    await ref.read(claimViewModelProvider.notifier).openBatch(batchId);
    if (!mounted) return;
    final state = ref.read(claimViewModelProvider);
    final t = TerminalTheme.forContext(context);
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: t.panel,
          border: Border(top: BorderSide(color: t.lime, width: 2)),
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          builder: (context, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(14),
            children: [
              Row(
                children: [
                  Container(width: 4, height: 18, color: t.lime),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'CLAIM LINES (${state.activeLines.length})',
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close, size: 18, color: t.muted),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
              if (state.activeBatch?.remittance != null) ...[
                const SizedBox(height: 8),
                TerminalPanel(
                  color: t.card,
                  borderColor: t.line,
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    '${state.activeBatch!.remittance!.status.replaceAll('_', ' ').toUpperCase()} · '
                    'Paid ${currency.format(state.activeBatch!.remittance!.paidAmount)} '
                    'of ${currency.format(state.activeBatch!.totals.amount)}'
                    '${state.activeBatch!.remittance!.reference.isNotEmpty ? ' · ${state.activeBatch!.remittance!.reference}' : ''}',
                    style: t
                        .mono(size: 11, weight: FontWeight.w600, color: t.text)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              for (final line in state.activeLines) ...[
                TerminalPanel(
                  color: t.bg,
                  borderColor: t.line,
                  stripeColor: line.status == 'rejected'
                      ? t.error
                      : (line.paidAmount > 0 ? t.lime : t.cobalt),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              line.supportNumber,
                              style: t
                                  .mono(
                                    size: 12,
                                    weight: FontWeight.w800,
                                    color: t.text,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                          Text(
                            currency.format(line.requestedAmount),
                            style: t
                                .mono(
                                  size: 12.5,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${line.claimReference} · ${line.quantity} × ${currency.format(line.unitPrice)}',
                        style: t
                            .mono(
                              size: 10.5,
                              weight: FontWeight.w500,
                              color: t.muted,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                      if (line.paidAmount > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Paid ${currency.format(line.paidAmount)}'
                          '${line.remittanceReference.isNotEmpty ? ' · ${line.remittanceReference}' : ''}',
                          style: t.mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: t.lime,
                          ),
                        ),
                      ],
                      if (line.rejectionReason.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Rejected: ${line.rejectionReason}',
                          style: t.mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: t.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCsv(String csv) async {
    final t = TerminalTheme.forContext(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.neutral,
        icon: Icons.table_view_outlined,
        maxWidth: 680,
        title: Text(
          AppLocalizations.of(context)!.bulkPaymentRequestCsv.toUpperCase(),
        ),
        content: Container(
          width: double.maxFinite,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: t.bg,
            border: Border.all(color: t.line, width: 1),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText(
              csv,
              style: t.mono(size: 10.5, weight: FontWeight.w500, color: t.text),
            ),
          ),
        ),
        actions: [
          BauhausActionButton(
            text: AppLocalizations.of(context)!.close.toUpperCase(),
            variant: BauhausActionVariant.primary,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }
}
