import 'dart:convert';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/documents/services/document_send_service.dart';
import 'package:carenest/app/features/documents/widgets/send_document_sheet.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../utils/payroll_export_period.dart';
import '../viewmodels/payroll_export_viewmodel.dart';

class AdminPayrollExportView extends StatelessWidget {
  final String organizationId;

  const AdminPayrollExportView({super.key, required this.organizationId});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _AdminPayrollExportViewBody(organizationId: organizationId),
    );
  }
}

class _AdminPayrollExportViewBody extends ConsumerStatefulWidget {
  final String organizationId;

  const _AdminPayrollExportViewBody({required this.organizationId});

  @override
  ConsumerState<_AdminPayrollExportViewBody> createState() =>
      _AdminPayrollExportViewBodyState();
}

class _AdminPayrollExportViewBodyState
    extends ConsumerState<_AdminPayrollExportViewBody> {
  static const _frequencies = ['weekly', 'fortnightly', 'monthly'];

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
    final t = TerminalTheme.forContext(context);
    debugPrint('[PAYROLL] snack: $message');
    final bg = isError ? t.error : (neutral ? t.card : t.lime);
    final fg = terminalInkOn(bg);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: bg,
        content: Text(
          message,
          style: t.mono(size: 12, weight: FontWeight.w700, color: fg),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final asyncState = ref.watch(payrollExportViewModelProvider);
    final state = asyncState.value ?? const PayrollExportsState();
    final locale = AppLocalizations.of(context)!.localeName;
    final currency = NumberFormat.currency(
      locale: 'en_AU',
      symbol: r'$',
      decimalDigits: 0,
    );
    final latest = state.exports.isNotEmpty ? state.exports.first : null;
    final totalWorkers = latest?.summary.employees ?? 0;
    final totalHours = latest?.summary.totalHours ?? 0;
    final totalGross = latest?.summary.totalGrossPay ?? 0;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Payroll export',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.isLight ? t.panel : Colors.transparent,
                  border: Border.all(color: t.onPrimary, width: 1),
                ),
                child: Text(
                  'NDIS // SCHADS',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.isLight ? t.text : t.onPrimary,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: () =>
                  ref.read(payrollExportViewModelProvider.notifier).reload(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TerminalContextBanner(
                      label:
                          'PAY PERIOD // ${DateFormat('dd MMM', locale).format(_startDate)} – ${DateFormat('dd MMM yyyy', locale).format(_endDate)}',
                      title: '${_frequency.toUpperCase()} · SCHADS AWARD',
                      subtitle:
                          'Pay date ${DateFormat('dd MMM yyyy', locale).format(_payDate)} · Includes penalties, allowances, PAYG, super, leave, YTD and anomalies.',
                      accent: t.lime,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _presetChip(
                          t,
                          'THIS WEEK',
                          PayrollExportPreset.thisWeek,
                        ),
                        _presetChip(
                          t,
                          'LAST WEEK',
                          PayrollExportPreset.lastWeek,
                        ),
                        _presetChip(
                          t,
                          'THIS FORTNIGHT',
                          PayrollExportPreset.thisFortnight,
                        ),
                        _presetChip(
                          t,
                          'LAST FORTNIGHT',
                          PayrollExportPreset.lastFortnight,
                        ),
                        _presetChip(
                          t,
                          'THIS MONTH',
                          PayrollExportPreset.thisMonth,
                        ),
                        _presetChip(
                          t,
                          'LAST MONTH',
                          PayrollExportPreset.lastMonth,
                        ),
                        _presetChip(t, 'CUSTOM', PayrollExportPreset.custom),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TerminalPanel(
                      color: t.card,
                      borderColor: t.line,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _buildDateSelector(
                                  context,
                                  label: 'START DATE',
                                  date: _startDate,
                                  onTap: () => _selectDate(context, true),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildDateSelector(
                                  context,
                                  label: 'END DATE',
                                  date: _endDate,
                                  onTap: () => _selectDate(context, false),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _buildDateSelector(
                            context,
                            label: 'PAY DATE',
                            date: _payDate,
                            onTap: () => _selectPayDate(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const TerminalSectionBar(
                      title: '01 // Pay frequency',
                      trailing: 'SELECT 1',
                    ),
                    const SizedBox(height: 10),
                    TerminalFilterBar(
                      labels: const ['WEEKLY', 'FORTNIGHTLY', 'MONTHLY'],
                      selectedIndex: _frequencies
                          .indexOf(_frequency)
                          .clamp(0, 2),
                      onSelected: (index) =>
                          setState(() => _frequency = _frequencies[index]),
                    ),
                    const SizedBox(height: 18),
                    const TerminalSectionBar(
                      title: '02 // Export format',
                      trailing: 'SELECT 1',
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _formatChip(
                            t,
                            'standard',
                            'STANDARD CSV',
                            'Full payroll detail (47 cols)',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _formatChip(
                            t,
                            'quickbooks',
                            'QUICKBOOKS CSV',
                            'Employee · Pay · Hours · Rate',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (latest != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'Workers',
                              value: '$totalWorkers',
                              accent: t.line,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'Hours',
                              value: '${totalHours.toStringAsFixed(1)}h',
                              accent: t.line,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'Gross',
                              value: currency.format(totalGross),
                              accent: t.lime,
                              valueColor: t.lime,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    const TerminalNoticeBanner(
                      label: 'INFO',
                      isError: false,
                      message:
                          'Anomalies flag shift issues (over 12h, missing break, short turnaround) for review before paying — they never change pay.',
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: TerminalSectionBar(
                            title: '03 // Generated payroll',
                            trailing: '${state.exports.length} FILES',
                          ),
                        ),
                        if (asyncState.isLoading && state.exports.isEmpty) ...[
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: t.lime,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (state.exports.isEmpty && !asyncState.isLoading)
                      TerminalPanel(
                        color: t.card,
                        borderColor: t.line,
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No payroll exports yet. Generate one below and it will be listed here to download or share.',
                          style: t.mono(
                            size: 11.5,
                            weight: FontWeight.w500,
                            color: t.muted,
                            height: 1.4,
                          ),
                        ),
                      )
                    else
                      for (final record in state.exports) ...[
                        _buildExportCard(context, record),
                        const SizedBox(height: 12),
                      ],
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
          TerminalBottomActionBar(
            child: TerminalActionButton(
              label: 'GENERATE PAYROLL CSV',
              icon: Icons.arrow_forward,
              isLoading: state.isGenerating,
              height: 50,
              onPressed: state.isGenerating ? null : _generateExport,
            ),
          ),
        ],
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
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dt = TerminalTheme.forContext(dialogContext);
        return Dialog(
          backgroundColor: dt.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: dt.error, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TerminalSectionBar(
                  title: 'Delete payroll export?',
                  accent: dt.error,
                ),
                const SizedBox(height: 12),
                Text(
                  '${record.filename} will be removed from Generated Payroll.',
                  style: dt.mono(
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: dt.text,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.cancelButton,
                        outlined: true,
                        uppercase: false,
                        height: 42,
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.deleteButton,
                        background: dt.error,
                        uppercase: false,
                        height: 42,
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
    final t = TerminalTheme.forContext(context);
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    final summary = record.summary;
    final isQuickBooks = record.format == 'quickbooks';
    final accent = isQuickBooks ? t.lime : t.cobalt;
    final created = record.createdAt == null
        ? ''
        : DateFormat('dd MMM yyyy, HH:mm').format(record.createdAt!.toLocal());

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: accent,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  record.filename,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: isQuickBooks ? 'QUICKBOOKS' : 'STANDARD',
                color: accent,
                filled: true,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${record.periodStart} → ${record.periodEnd} · ${record.payFrequency.toUpperCase()} · PAY ${record.payDate}',
            style: t.mono(size: 10, weight: FontWeight.w600, color: t.muted),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: t.bg,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Column(
              children: [
                _telemetryRow(t, 'EMPLOYEES', '${summary.employees}', t.text),
                Divider(color: t.line, height: 1, thickness: 1),
                _telemetryRow(
                  t,
                  'GROSS PAY',
                  currency.format(summary.totalGrossPay),
                  t.text,
                ),
                Divider(color: t.line, height: 1, thickness: 1),
                _telemetryRow(
                  t,
                  'PAYG TAX',
                  currency.format(summary.totalTax),
                  t.muted,
                ),
                Divider(color: t.line, height: 1, thickness: 1),
                _telemetryRow(
                  t,
                  'SUPERANNUATION',
                  currency.format(summary.totalSuper),
                  t.lime,
                ),
                Divider(color: t.line, height: 1, thickness: 1),
                _telemetryRow(
                  t,
                  'NET PAY',
                  currency.format(summary.totalNetPay),
                  t.lime,
                ),
              ],
            ),
          ),
          if (summary.anomalies > 0) ...[
            const SizedBox(height: 10),
            TerminalStatusChip(
              label:
                  '${summary.anomalies} shift anomal${summary.anomalies == 1 ? 'y' : 'ies'} — review before paying',
              color: t.orange,
              filled: true,
              fontSize: 9.5,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            ),
          ],
          if (created.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'GENERATED $created',
              style: t.mono(size: 9.5, weight: FontWeight.w600, color: t.muted),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _cardActionButton(
                  t,
                  icon: Icons.download_rounded,
                  label: 'DOWNLOAD',
                  isLoading: _downloadingId == record.id,
                  onPressed: _downloadingId == null
                      ? () => _downloadExport(record)
                      : null,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _cardActionButton(
                  t,
                  icon: Icons.share_rounded,
                  label: 'SHARE',
                  onPressed: () => _shareExport(record),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _cardActionButton(
                  t,
                  icon: Icons.send_rounded,
                  label: 'SEND',
                  isLoading: _sendingId == record.id,
                  onPressed: _sendingId == null
                      ? () => _sendExport(record)
                      : null,
                ),
              ),
              const SizedBox(width: 6),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _deleteExport(record),
                  child: Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: t.error, width: 1.5),
                    ),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 17,
                      color: t.error,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cardActionButton(
    TerminalThemeContext t, {
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    final enabled = onPressed != null && !isLoading;
    final fg = enabled ? t.text : t.muted;
    return Material(
      color: t.bg,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                )
              else
                Icon(icon, size: 14, color: fg),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: fg,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _telemetryRow(
    TerminalThemeContext t,
    String label,
    String value,
    Color valueColor,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
          Text(
            value,
            style: t
                .mono(size: 11, weight: FontWeight.w800, color: valueColor)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _presetChip(
    TerminalThemeContext t,
    String label,
    PayrollExportPreset preset,
  ) {
    final selected = _preset == preset;
    return Material(
      color: selected ? t.lime : t.card,
      child: InkWell(
        onTap: () => _applyPreset(preset),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? t.lime : t.line, width: 1.5),
          ),
          child: Text(
            label,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w800,
              color: selected ? t.onPrimary : t.muted,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ),
    );
  }

  Widget _formatChip(
    TerminalThemeContext t,
    String value,
    String label,
    String hint,
  ) {
    final selected = _format == value;
    final bg = selected ? t.lime : t.card;
    final fg = selected ? t.onPrimary : t.text;
    final sub = selected ? t.onPrimary.withValues(alpha: 0.82) : t.muted;

    return Material(
      color: bg,
      child: InkWell(
        onTap: () => setState(() => _format = value),
        child: Container(
          height: 76,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? t.lime : t.line, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: fg,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  if (selected) Icon(Icons.check, size: 15, color: fg),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                hint,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.mono(size: 9.5, weight: FontWeight.w500, color: sub),
              ),
            ],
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
    final t = TerminalTheme.forContext(context);
    return Material(
      color: t.bg,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      DateFormat(
                        'dd MMM yyyy',
                        AppLocalizations.of(context)!.localeName,
                      ).format(date),
                      style: t.mono(
                        size: 13,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.calendar_today, size: 15, color: t.muted),
            ],
          ),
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
