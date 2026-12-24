import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/documents/services/document_send_service.dart';
import 'package:carenest/app/features/documents/widgets/send_document_sheet.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../utils/payroll_export_period.dart';
import '../viewmodels/payroll_export_viewmodel.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class AdminPayrollExportView extends ConsumerStatefulWidget {
  final String organizationId;

  const AdminPayrollExportView({super.key, required this.organizationId});

  @override
  ConsumerState<AdminPayrollExportView> createState() =>
      _AdminPayrollExportViewState();
}

class _AdminPayrollExportViewState
    extends ConsumerState<AdminPayrollExportView> {
  PayrollExportPreset _preset = PayrollExportPreset.thisFortnight;
  late DateTime _startDate;
  late DateTime _endDate;
  late DateTime _payDate;
  String _frequency = 'fortnightly';
  String _format = 'standard';
  String? _downloadingId;
  String? _sendingId;
  bool _actionBusy = false;

  @override
  void initState() {
    super.initState();
    final period = resolvePayrollPreset(_preset, DateTime.now());
    _startDate = period.start;
    _endDate = period.end;
    _payDate = period.end;
    _frequency = defaultFrequencyForPreset(_preset);
  }

  void _applyPreset(PayrollExportPreset preset) {
    if (preset == PayrollExportPreset.custom) {
      setState(() => _preset = PayrollExportPreset.custom);
      return;
    }
    final period = resolvePayrollPreset(preset, DateTime.now());
    setState(() {
      _preset = preset;
      _startDate = period.start;
      _endDate = period.end;
      _payDate = period.end;
      _frequency = defaultFrequencyForPreset(preset);
    });
  }

  void _showSnack(
    String message, {
    bool isError = false,
    bool neutral = false,
  }) {
    if (!mounted) return;
    debugPrint('[PAYROLL] snack: $message');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? TerminalTheme.error
            : neutral
            ? Theme.of(context).colorScheme.inverseSurface
            : TerminalTheme.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(payrollExportViewModelProvider);
    final state = asyncState.value ?? const PayrollExportsState();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'PAYROLL EXPORT',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(color: colorScheme.onSurface, width: 2),
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(payrollExportViewModelProvider.notifier).reload(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(BauhausDesign.space6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Pay Period',
                style: TerminalTheme.textTheme(context).headlineMedium,
              ),
              const SizedBox(height: BauhausDesign.space2),
              Text(
                'Choose the pay period, frequency, pay date and file format. '
                'The export includes SCHADS hours and penalties, allowances, '
                'gross, PAYG tax, super, leave, YTD and shift anomalies.',
                style: TerminalTheme.textTheme(context).bodyMedium,
              ),
              const SizedBox(height: BauhausDesign.space5),

              Wrap(
                spacing: BauhausDesign.space2,
                runSpacing: BauhausDesign.space2,
                children: [
                  _presetChip('THIS WEEK', PayrollExportPreset.thisWeek),
                  _presetChip('LAST WEEK', PayrollExportPreset.lastWeek),
                  _presetChip(
                    'THIS FORTNIGHT',
                    PayrollExportPreset.thisFortnight,
                  ),
                  _presetChip(
                    'LAST FORTNIGHT',
                    PayrollExportPreset.lastFortnight,
                  ),
                  _presetChip('THIS MONTH', PayrollExportPreset.thisMonth),
                  _presetChip('LAST MONTH', PayrollExportPreset.lastMonth),
                  _presetChip('CUSTOM', PayrollExportPreset.custom),
                ],
              ),
              const SizedBox(height: BauhausDesign.space5),

              Container(
                padding: const EdgeInsets.all(BauhausDesign.space5),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border.all(color: colorScheme.outline, width: 2),
                  boxShadow: const [BauhausDesign.shadowHard],
                ),
                child: Column(
                  children: [
                    _buildDateSelector(
                      context,
                      label: 'START DATE',
                      date: _startDate,
                      onTap: () => _selectDate(context, true),
                    ),
                    const SizedBox(height: BauhausDesign.space4),
                    Icon(Icons.arrow_downward, color: colorScheme.onSurface),
                    const SizedBox(height: BauhausDesign.space4),
                    _buildDateSelector(
                      context,
                      label: 'END DATE',
                      date: _endDate,
                      onTap: () => _selectDate(context, false),
                    ),
                    const SizedBox(height: BauhausDesign.space4),
                    Divider(color: colorScheme.outline, thickness: 1.5),
                    const SizedBox(height: BauhausDesign.space4),
                    _buildDateSelector(
                      context,
                      label: 'PAY DATE',
                      date: _payDate,
                      onTap: () => _selectPayDate(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: BauhausDesign.space5),

              Text(
                'PAY FREQUENCY',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: BauhausDesign.space2),
              Row(
                children: [
                  Expanded(child: _frequencyChip('weekly', 'WEEKLY')),
                  const SizedBox(width: BauhausDesign.space2),
                  Expanded(child: _frequencyChip('fortnightly', 'FORTNIGHTLY')),
                  const SizedBox(width: BauhausDesign.space2),
                  Expanded(child: _frequencyChip('monthly', 'MONTHLY')),
                ],
              ),
              const SizedBox(height: BauhausDesign.space5),

              Text(
                'FILE FORMAT',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: BauhausDesign.space2),
              Row(
                children: [
                  Expanded(
                    child: _formatChip(
                      'standard',
                      'STANDARD CSV',
                      'Full payroll detail (47 columns)',
                    ),
                  ),
                  const SizedBox(width: BauhausDesign.space2),
                  Expanded(
                    child: _formatChip(
                      'quickbooks',
                      'QUICKBOOKS CSV',
                      'Employee · Pay Type · Hours · Rate · Amount',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space6),

              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TerminalTheme.info,
                    foregroundColor: BauhausDesign.readableOnColor(
                      TerminalTheme.info,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        BauhausDesign.radiusSm,
                      ),
                      side: BorderSide(color: colorScheme.outline, width: 2),
                    ),
                    elevation: 0,
                  ),
                  onPressed: state.isGenerating
                      ? null
                      : () => _generateExport(),
                  child: state.isGenerating
                      ? CircularProgressIndicator(
                          color: BauhausDesign.readableOnColor(
                            TerminalTheme.info,
                          ),
                        )
                      : Text(
                          'GENERATE PAYROLL CSV',
                          style: GoogleFonts.oswald(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: BauhausDesign.space6),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      'GENERATED PAYROLL',
                      style: GoogleFonts.oswald(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (asyncState.isLoading && state.exports.isEmpty)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space1),
              Text(
                'Anomalies flag shift issues (over 12h, missing break, short '
                'turnaround) for review before paying — they never change pay.',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: BauhausDesign.space3),
              if (state.exports.isEmpty && !asyncState.isLoading)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(BauhausDesign.space5),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    border: Border.all(color: colorScheme.outline, width: 2),
                  ),
                  child: Text(
                    'No payroll exports yet. Generate one above and it will '
                    'be listed here to download or share.',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                for (final record in state.exports) ...[
                  _buildExportCard(context, record),
                  const SizedBox(height: BauhausDesign.space3),
                ],
              const SizedBox(height: BauhausDesign.space6),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _generateExport() async {
    final ok = await ref
        .read(payrollExportViewModelProvider.notifier)
        .generateExport(
          startDate: _startDate,
          endDate: _endDate,
          organizationId: widget.organizationId,
          payFrequency: _frequency,
          payDate: _payDate,
          format: _format,
        );
    final error = ref.read(payrollExportViewModelProvider).value?.error;
    if (ok) {
      _showSnack('Payroll export generated');
    } else if (error != null) {
      _showSnack(error, isError: true);
    }
  }

  Future<void> _downloadExport(PayrollExportRecord record) async {
    if (_downloadingId != null) return;
    setState(() => _downloadingId = record.id);
    try {
      final path = await ref
          .read(payrollExportViewModelProvider.notifier)
          .downloadExport(record);
      if (path == null) {
        _showSnack('Download cancelled', neutral: true);
      } else {
        _showSnack('Saved ${record.filename}');
      }
    } catch (e) {
      if (PayrollExportViewModel.isPickerCancel(e)) {
        _showSnack('Download cancelled', neutral: true);
      } else {
        _showSnack('Download failed: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _downloadingId = null);
    }
  }

  Future<void> _shareExport(PayrollExportRecord record) async {
    if (_actionBusy) return;
    setState(() => _actionBusy = true);
    try {
      await ref
          .read(payrollExportViewModelProvider.notifier)
          .shareExport(record);
    } catch (e) {
      _showSnack('Share failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _sendExport(PayrollExportRecord record) async {
    if (_sendingId != null) return;
    setState(() => _sendingId = record.id);
    try {
      final content = await ref
          .read(payrollExportViewModelProvider.notifier)
          .fetchExportContent(record);
      if (!mounted) return;
      final bytes = utf8.encode(content.csv);
      final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
      final adminEmail = ref.read(app_providers.userEmailProvider) ?? '';
      final api = ref.read(app_providers.apiMethodProvider);
      await showSendDocumentSheet(
        context,
        documentTitle:
            'Payroll export ${record.periodStart} to ${record.periodEnd}',
        contextSummary:
            '${record.summary.employees} employees · '
            'Gross ${currency.format(record.summary.totalGrossPay)} · '
            '${record.format.toUpperCase()}',
        attachmentName: content.filename,
        attachmentSizeBytes: bytes.length,
        defaultRecipient: adminEmail,
        adminEmail: adminEmail,
        sendLabel: 'SEND PAYROLL CSV',
        onSend: (recipient, note) => DocumentSendService(api).send(
          type: 'payroll_export',
          documentId: record.id,
          recipientEmail: recipient,
          message: note,
          csvContent: content.csv,
          fileName: content.filename,
        ),
        onSent: () => _showSnack('Payroll export sent'),
      );
    } catch (e) {
      if (mounted) {
        _showSnack('Could not prepare the payroll export: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _sendingId = null);
    }
  }

  Future<void> _deleteExport(PayrollExportRecord record) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colorScheme.surface,
        title: Text(
          'Delete payroll export?',
          style: TerminalTheme.textTheme(context).titleLarge,
        ),
        content: Text(
          '${record.filename} will be removed from Generated Payroll.',
          style: TerminalTheme.textTheme(context).bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              AppLocalizations.of(context)!.cancelButton,
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              AppLocalizations.of(context)!.deleteButton,
              style: const TextStyle(color: TerminalTheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || _actionBusy) return;
    setState(() => _actionBusy = true);
    try {
      final ok = await ref
          .read(payrollExportViewModelProvider.notifier)
          .deleteExport(record);
      if (ok) {
        _showSnack('Payroll export deleted');
      } else {
        _showSnack('Delete failed', isError: true);
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Widget _buildExportCard(BuildContext context, PayrollExportRecord record) {
    final colorScheme = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: '\$');
    final summary = record.summary;
    final isQuickBooks = record.format == 'quickbooks';
    final headerColor = isQuickBooks
        ? TerminalTheme.info
        : TerminalTheme.secondary;
    final headerInk = BauhausDesign.readableOnColor(headerColor);
    final created = record.createdAt == null
        ? ''
        : DateFormat('dd MMM yyyy, HH:mm').format(record.createdAt!.toLocal());

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space3),
            decoration: BoxDecoration(
              color: headerColor,
              border: Border(
                bottom: BorderSide(
                  color: BauhausDesign.readableOnColor(headerColor),
                  width: 2,
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    record.filename,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: headerInk,
                    ),
                  ),
                ),
                const SizedBox(width: BauhausDesign.space2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: headerInk,
                    border: Border.all(color: headerInk, width: 1.5),
                  ),
                  child: Text(
                    isQuickBooks ? 'QUICKBOOKS' : 'STANDARD',
                    style: GoogleFonts.inter(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: headerColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${record.periodStart} → ${record.periodEnd} · '
                  '${record.payFrequency} · pay ${record.payDate}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${summary.employees} employee(s) · '
                  'Gross ${currency.format(summary.totalGrossPay)} · '
                  'PAYG ${currency.format(summary.totalTax)} · '
                  'Super ${currency.format(summary.totalSuper)} · '
                  'Net ${currency.format(summary.totalNetPay)}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
                if (summary.anomalies > 0) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: TerminalTheme.warning,
                      border: Border.all(
                        color: TerminalTheme.textDark,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '${summary.anomalies} shift anomal'
                      '${summary.anomalies == 1 ? 'y' : 'ies'} — review '
                      'before paying',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: TerminalTheme.textDark,
                      ),
                    ),
                  ),
                ],
                if (created.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Generated $created',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: BauhausDesign.space3),
                Row(
                  children: [
                    Expanded(
                      child: _actionButton(
                        context,
                        icon: Icons.download_rounded,
                        label: 'DOWNLOAD',
                        onTap: _downloadingId == null
                            ? () => _downloadExport(record)
                            : null,
                        loading: _downloadingId == record.id,
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                    Expanded(
                      child: _actionButton(
                        context,
                        icon: Icons.share_rounded,
                        label: 'SHARE',
                        onTap: () => _shareExport(record),
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                    Expanded(
                      child: _actionButton(
                        context,
                        icon: Icons.send_rounded,
                        label: 'SEND',
                        onTap: _sendingId == null
                            ? () => _sendExport(record)
                            : null,
                        loading: _sendingId == record.id,
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                    _actionButton(
                      context,
                      icon: Icons.delete_outline_rounded,
                      label: '',
                      onTap: () => _deleteExport(record),
                      color: TerminalTheme.error,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    Color? color,
    bool loading = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final fg = color ?? colorScheme.onSurface;
    final enabled = onTap != null;
    return Material(
      color: colorScheme.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: EdgeInsets.symmetric(horizontal: label.isEmpty ? 10 : 8),
          decoration: BoxDecoration(
            border: Border.all(color: colorScheme.outline, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: label.isEmpty ? MainAxisSize.min : MainAxisSize.max,
            children: [
              if (loading)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                )
              else
                Icon(
                  icon,
                  size: 16,
                  color: enabled ? fg : fg.withValues(alpha: 0.4),
                ),
              if (label.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: enabled ? fg : fg.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _presetChip(String label, PayrollExportPreset preset) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _preset == preset;
    final foreground = selected
        ? BauhausDesign.readableOnColor(TerminalTheme.info)
        : colorScheme.onSurface;
    return Container(
      decoration: BoxDecoration(
        color: selected ? TerminalTheme.info : colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
        boxShadow: selected ? const [BauhausDesign.shadowHardSm] : const [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _applyPreset(preset),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _frequencyChip(String value, String label) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _frequency == value;
    final foreground = selected
        ? BauhausDesign.readableOnColor(TerminalTheme.secondary)
        : colorScheme.onSurface;
    return Container(
      decoration: BoxDecoration(
        color: selected ? TerminalTheme.secondary : colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
        boxShadow: selected ? const [BauhausDesign.shadowHardSm] : const [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _frequency = value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formatChip(String value, String label, String hint) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _format == value;
    final foreground = selected
        ? BauhausDesign.readableOnColor(TerminalTheme.neutral)
        : colorScheme.onSurface;
    // Fixed height so both format cards stay identical regardless of how
    // many lines the hint wraps to; width is shared equally via Expanded.
    return SizedBox(
      height: 84,
      child: Container(
        decoration: BoxDecoration(
          color: selected ? TerminalTheme.neutral : colorScheme.surface,
          border: Border.all(color: colorScheme.outline, width: 2),
          boxShadow: selected ? const [BauhausDesign.shadowHardSm] : const [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => setState(() => _format = value),
            child: Padding(
              padding: const EdgeInsets.all(BauhausDesign.space3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: foreground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: selected
                          ? foreground.withValues(alpha: 0.78)
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateSelector(
    BuildContext context, {
    required String label,
    required DateTime date,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TerminalTheme.textTheme(context).labelSmall
                      ?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat(
                    'MMM dd, yyyy',
                    AppLocalizations.of(context)!.localeName,
                  ).format(date),
                  style: GoogleFonts.oswald(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            Icon(
              Icons.calendar_today,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final picked = await showBauhausDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        _preset = PayrollExportPreset.custom;
        if (isStart) {
          _startDate = dateOnly(picked);
          if (_endDate.isBefore(_startDate)) {
            _endDate = _startDate;
          }
        } else {
          _endDate = dateOnly(picked);
          if (_startDate.isAfter(_endDate)) {
            _startDate = _endDate;
          }
          if (_payDate.isBefore(_endDate) || _payDate == _startDate) {
            _payDate = _endDate;
          }
        }
      });
    }
  }

  Future<void> _selectPayDate(BuildContext context) async {
    final picked = await showBauhausDatePicker(
      context: context,
      initialDate: _payDate,
      firstDate: _startDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _payDate = dateOnly(picked));
    }
  }
}
