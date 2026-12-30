import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/documents/services/document_send_service.dart';
import 'package:carenest/app/features/documents/widgets/send_document_sheet.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/timesheet/utils/payroll_export_period.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/payslip_models.dart';
import '../services/payslip_pdf_service.dart';
import '../viewmodels/payslips_viewmodel.dart';

/// Admin payslip generation + list, or the employee's own payslips list
/// (`isAdmin: false`). Payslips are persisted records rendered as PDF.
class _PayslipsViewBody extends ConsumerStatefulWidget {
  final String organizationId;
  final bool isAdmin;
  final String? employeeEmail;
  final String? adminEmail;

  const _PayslipsViewBody({
    required this.organizationId,
    this.isAdmin = true,
    this.employeeEmail,
    this.adminEmail,
  });

  @override
  ConsumerState<_PayslipsViewBody> createState() => _PayslipsViewState();
}

class _PayslipsViewState extends ConsumerState<_PayslipsViewBody> {
  static const List<String> _frequencies = ['weekly', 'fortnightly', 'monthly'];
  static const List<String> _frequencyLabels = [
    'WEEKLY',
    'FORTNIGHTLY',
    'MONTHLY',
  ];

  PayrollExportPreset _preset = PayrollExportPreset.thisFortnight;
  late DateTime _startDate;
  late DateTime _endDate;
  late DateTime _payDate;
  String _frequency = 'fortnightly';
  String? _busyPayslipId;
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
      setState(() => _preset = preset);
      return;
    }
    final period = resolvePayrollPreset(preset, DateTime.now());
    setState(() {
      _preset = preset;
      _startDate = period.start;
      _endDate = period.end;
      _payDate = period.end;
      _frequency = defaultFrequencyForPreset(_preset);
    });
  }

  void _showSnack(
    String message, {
    bool isError = false,
    bool neutral = false,
  }) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final bg = isError
        ? t.error
        : neutral
        ? t.panel
        : t.lime;
    final fg = neutral ? t.text : terminalInkOn(bg);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(size: 12, weight: FontWeight.w700, color: fg),
        ),
        backgroundColor: bg,
      ),
    );
  }

  String _employeeDisplayName(Payslip payslip) {
    final name = payslip.employeeName.trim();
    if (name.isEmpty || name.contains('@')) return 'Employee';
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final asyncState = ref.watch(payslipsViewModelProvider);
    final state = asyncState.value ?? const PayslipsState();
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');

    final double grossYtd = state.payslips.isEmpty
        ? 0
        : state.payslips
              .map((p) => p.ytdGross > 0 ? p.ytdGross : p.grossPay)
              .reduce((a, b) => a > b ? a : b);
    final double taxAndSuperYtd = state.payslips.isEmpty
        ? 0
        : state.payslips
              .map(
                (p) => (p.ytdTax > 0 || p.ytdSuper > 0)
                    ? (p.ytdTax + p.ytdSuper)
                    : (p.paygTax + p.superannuation),
              )
              .reduce((a, b) => a > b ? a : b);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: widget.isAdmin ? 'PAYSLIPS' : 'MY PAYSLIPS',
        subtitle: widget.isAdmin ? 'SCHADS PAYROLL ENGINE' : 'EMPLOYEE PORTAL',
      ),
      body: RefreshIndicator(
        color: t.lime,
        backgroundColor: t.panel,
        onRefresh: () => ref.read(payslipsViewModelProvider.notifier).reload(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'Gross YTD',
                      value: currency.format(grossYtd),
                      accent: t.text,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'Tax / Super',
                      value: currency.format(taxAndSuperYtd),
                      accent: t.lime,
                      valueColor: t.lime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (widget.isAdmin) ..._buildGenerateSection(context, state),
              Row(
                children: [
                  Expanded(
                    child: TerminalSectionBar(
                      title: widget.isAdmin
                          ? 'GENERATED PAYSLIPS'
                          : 'PAYSLIP HISTORY',
                      trailing: '${state.payslips.length} RECORDS',
                      accent: t.lime,
                    ),
                  ),
                  if (asyncState.isLoading && state.payslips.isEmpty) ...[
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
              if (state.payslips.isEmpty && !asyncState.isLoading)
                TerminalPanel(
                  borderColor: t.line,
                  stripeColor: t.cobalt,
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    widget.isAdmin
                        ? 'No payslips yet. Generate payslips for a pay period '
                              'above and they will be listed here.'
                        : 'No payslips have been issued to you yet.',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w500,
                      color: t.muted,
                      height: 1.4,
                    ),
                  ),
                )
              else
                for (final payslip in state.payslips) ...[
                  _buildPayslipCard(context, payslip),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildGenerateSection(
    BuildContext context,
    PayslipsState state,
  ) {
    final t = TerminalTheme.forContext(context);
    final freqIdx = _frequencies
        .indexOf(_frequency)
        .clamp(0, _frequencies.length - 1);

    return [
      TerminalSectionBar(
        title: 'Select Pay Period',
        subtitle:
            'Payslips use the SCHADS engine: ordinary and penalty hours, allowances, PAYG withholding, superannuation, leave and YTD.',
        accent: t.cobalt,
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _presetChip('THIS WEEK', PayrollExportPreset.thisWeek),
          _presetChip('LAST WEEK', PayrollExportPreset.lastWeek),
          _presetChip('THIS FORTNIGHT', PayrollExportPreset.thisFortnight),
          _presetChip('LAST FORTNIGHT', PayrollExportPreset.lastFortnight),
          _presetChip('THIS MONTH', PayrollExportPreset.thisMonth),
          _presetChip('LAST MONTH', PayrollExportPreset.lastMonth),
          _presetChip('CUSTOM', PayrollExportPreset.custom),
        ],
      ),
      const SizedBox(height: 12),
      TerminalPanel(
        borderColor: t.line,
        stripeColor: t.lime,
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _dateSelector(
              context,
              'START DATE',
              _startDate,
              () => _pickDate(true),
            ),
            const SizedBox(height: 8),
            _dateSelector(
              context,
              'END DATE',
              _endDate,
              () => _pickDate(false),
            ),
            const SizedBox(height: 10),
            Divider(color: t.line, height: 1),
            const SizedBox(height: 10),
            _dateSelector(context, 'PAY DATE', _payDate, _pickPayDate),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Text(
        'PAY FREQUENCY',
        style: t.mono(
          size: 10,
          weight: FontWeight.w800,
          color: t.muted,
          letterSpacing: 0.7,
        ),
      ),
      const SizedBox(height: 8),
      TerminalFilterBar(
        labels: _frequencyLabels,
        selectedIndex: freqIdx,
        onSelected: (i) => setState(() => _frequency = _frequencies[i]),
      ),
      const SizedBox(height: 14),
      TerminalActionButton(
        label: 'GENERATE PAYSLIPS',
        icon: Icons.receipt_long_rounded,
        background: t.cobalt,
        foreground: terminalInkOn(t.cobalt),
        height: 48,
        isLoading: state.isGenerating,
        onPressed: state.isGenerating ? null : _generate,
      ),
      const SizedBox(height: 22),
    ];
  }

  Future<void> _generate() async {
    final ok = await ref
        .read(payslipsViewModelProvider.notifier)
        .generate(
          organizationId: widget.organizationId,
          startDate: _startDate,
          endDate: _endDate,
          payFrequency: _frequency,
          payDate: _payDate,
        );
    final error = ref.read(payslipsViewModelProvider).value?.error;
    if (ok) {
      _showSnack('Payslips generated');
    } else if (error != null) {
      _showSnack(error, isError: true);
    }
  }

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final picked = await showBauhausDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      _preset = PayrollExportPreset.custom;
      if (isStart) {
        _startDate = dateOnly(picked);
        if (_endDate.isBefore(_startDate)) _endDate = _startDate;
      } else {
        _endDate = dateOnly(picked);
        if (_endDate.isBefore(_startDate)) _startDate = _endDate;
      }
      if (_payDate.isBefore(_endDate)) _payDate = _endDate;
    });
  }

  Future<void> _pickPayDate() async {
    final now = DateTime.now();
    final picked = await showBauhausDatePicker(
      context: context,
      initialDate: _payDate,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked == null) return;
    setState(() => _payDate = dateOnly(picked));
  }

  Widget _dateSelector(
    BuildContext context,
    String label,
    DateTime date,
    VoidCallback onTap,
  ) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: t.bg,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today_rounded, size: 16, color: t.lime),
              const SizedBox(width: 10),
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
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('EEE, dd MMM yyyy').format(date).toUpperCase(),
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.edit_calendar_rounded, size: 16, color: t.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _presetChip(String label, PayrollExportPreset preset) {
    final t = TerminalTheme.forContext(context);
    final selected = _preset == preset;
    final bg = selected ? t.lime : t.card;
    final fg = selected ? terminalInkOn(bg) : t.muted;
    return Material(
      color: bg,
      child: InkWell(
        onTap: () => _applyPreset(preset),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? t.lime : t.line, width: 1.5),
          ),
          child: Text(
            label,
            style: t.mono(
              size: 10,
              weight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPayslipCard(BuildContext context, Payslip payslip) {
    final t = TerminalTheme.forContext(context);
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    final isIssued = payslip.status == 'issued';
    final badgeColor = isIssued ? t.lime : t.orange;
    final displayName = _employeeDisplayName(payslip);
    final isBusy = _busyPayslipId == payslip.id;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openDetail(payslip),
        child: TerminalPanel(
          borderColor: t.line,
          stripeColor: badgeColor,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TerminalStatusChip(
                    label: payslip.status,
                    color: badgeColor,
                    filled: isIssued,
                    showLed: true,
                    fontSize: 9,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${payslip.periodLabel.toUpperCase()} · ${payslip.payFrequency.toUpperCase()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w600,
                        color: t.muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'PAID ${payslip.payDate}',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Divider(color: t.line, height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'NET PAY',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    currency.format(payslip.netPay),
                    style: t
                        .mono(size: 20, weight: FontWeight.w800, color: t.lime)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Gross ${currency.format(payslip.grossPay)} · '
                'PAYG ${currency.format(payslip.paygTax)} · '
                'Super ${currency.format(payslip.superannuation)} · '
                'Net ${currency.format(payslip.netPay)}',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.35,
                ),
              ),
              if (payslip.anomalies.isNotEmpty) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TerminalStatusChip(
                    label:
                        '${payslip.anomalies.length} shift note${payslip.anomalies.length == 1 ? '' : 's'}',
                    color: t.orange,
                    showLed: true,
                    fontSize: 9,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: 'VIEW PDF',
                      icon: Icons.description_outlined,
                      outlined: true,
                      borderColor: t.line,
                      foreground: t.text,
                      height: 38,
                      onPressed: () => _openDetail(payslip),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalActionButton(
                      label: 'DOWNLOAD',
                      icon: Icons.download_rounded,
                      background: t.lime,
                      foreground: terminalInkOn(t.lime),
                      height: 38,
                      isLoading: isBusy,
                      onPressed: isBusy ? null : () => _downloadPdf(payslip),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDetail(Payslip payslip) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TerminalTheme.forContext(context).panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) => _PayslipDetailSheet(
        payslip: payslip,
        onDownload: () => _downloadPdf(payslip),
        onShare: () => _sharePdf(payslip),
        onSend: widget.isAdmin ? () => _sendPayslip(payslip) : null,
      ),
    );
  }

  Future<void> _downloadPdf(Payslip payslip) async {
    if (_busyPayslipId != null) return;
    setState(() => _busyPayslipId = payslip.id);
    try {
      final path = await ref
          .read(payslipsViewModelProvider.notifier)
          .downloadPdf(payslip);
      if (path == null) {
        _showSnack('Download cancelled', neutral: true);
      } else {
        _showSnack('Payslip PDF saved');
      }
    } catch (e) {
      if (PayslipsViewModel.isPickerCancel(e)) {
        _showSnack('Download cancelled', neutral: true);
      } else {
        _showSnack('Download failed: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busyPayslipId = null);
    }
  }

  Future<void> _sendPayslip(Payslip payslip) async {
    if (payslip.id.isEmpty) {
      _showSnack('This payslip has not been saved yet.', isError: true);
      return;
    }
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    final PayslipPdf pdf;
    try {
      pdf = await ref
          .read(payslipsViewModelProvider.notifier)
          .renderPdf(payslip);
    } catch (e) {
      _showSnack('Could not prepare the payslip PDF: $e', isError: true);
      return;
    }
    if (!mounted) return;
    final adminEmail = (widget.adminEmail ?? '').trim().isNotEmpty
        ? widget.adminEmail!.trim()
        : (ref.read(app_providers.userEmailProvider) ?? '');
    final api = ref.read(app_providers.apiMethodProvider);
    final employeeLabel = _employeeDisplayName(payslip);
    await showSendDocumentSheet(
      context,
      documentTitle: 'Payslip ${payslip.periodLabel}',
      contextSummary:
          '$employeeLabel · Net ${currency.format(payslip.netPay)} · pay date ${payslip.payDate}',
      attachmentName: pdf.filename,
      attachmentSizeBytes: pdf.bytes.length,
      defaultRecipient: payslip.employeeEmail,
      adminEmail: adminEmail,
      sendLabel: 'SEND TO EMPLOYEE',
      onSend: (recipient, note) => DocumentSendService(api).send(
        type: 'payslip',
        documentId: payslip.id,
        recipientEmail: recipient,
        message: note,
        bytes: pdf.bytes,
        fileName: pdf.filename,
      ),
      onSent: () => _showSnack('Payslip sent'),
    );
  }

  Future<void> _sharePdf(Payslip payslip) async {
    if (_actionBusy) return;
    setState(() => _actionBusy = true);
    try {
      await ref.read(payslipsViewModelProvider.notifier).sharePdf(payslip);
    } catch (e) {
      _showSnack('Share failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }
}

class _PayslipDetailSheet extends StatelessWidget {
  final Payslip payslip;
  final VoidCallback onDownload;
  final VoidCallback onShare;
  final VoidCallback? onSend;

  const _PayslipDetailSheet({
    required this.payslip,
    required this.onDownload,
    required this.onShare,
    this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    final rawName = payslip.employeeName.trim();
    final displayName = (rawName.isEmpty || rawName.contains('@'))
        ? 'Employee'
        : rawName;

    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          color: t.panel,
          border: Border(top: BorderSide(color: t.line, width: 2)),
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.all(16),
            children: [
              TerminalContextBanner(
                label: 'PAYSLIP RECORD',
                title: displayName,
                subtitle:
                    '${payslip.periodLabel} · pay date ${payslip.payDate}',
                accent: t.lime,
                trailing: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: t.text, size: 22),
                ),
              ),
              const SizedBox(height: 14),
              TerminalPanel(
                borderColor: t.line,
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _summaryRow(
                      context,
                      'Gross pay',
                      currency.format(payslip.grossPay),
                    ),
                    _summaryRow(
                      context,
                      'PAYG tax',
                      currency.format(payslip.paygTax),
                    ),
                    _summaryRow(
                      context,
                      'Superannuation${payslip.superFund.isNotEmpty || payslip.superMemberNumber.isNotEmpty ? ' (${[payslip.superFund, if (payslip.superMemberNumber.isNotEmpty) 'Member ${payslip.superMemberNumber}'].where((p) => p.isNotEmpty).join(' · ')})' : ''}',
                      currency.format(payslip.superannuation),
                    ),
                    _summaryRow(
                      context,
                      'Net pay',
                      currency.format(payslip.netPay),
                      emphasize: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TerminalSectionBar(title: 'EARNINGS', accent: t.lime),
              const SizedBox(height: 8),
              TerminalPanel(
                borderColor: t.line,
                padding: const EdgeInsets.all(12),
                child: payslip.earningLines.isEmpty
                    ? _emptyLine(context, 'No hours recorded in this period.')
                    : Column(
                        children: [
                          for (final line in payslip.earningLines)
                            _detailRow(
                              context,
                              line.label,
                              '${line.hours.toStringAsFixed(2)} hrs',
                              currency.format(line.amount),
                            ),
                        ],
                      ),
              ),
              if (payslip.allowanceLines.isNotEmpty) ...[
                const SizedBox(height: 16),
                TerminalSectionBar(title: 'ALLOWANCES', accent: t.cobalt),
                const SizedBox(height: 8),
                TerminalPanel(
                  borderColor: t.line,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      for (final line in payslip.allowanceLines)
                        _detailRow(
                          context,
                          line.label,
                          '',
                          currency.format(line.amount),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TerminalSectionBar(title: 'YEAR TO DATE', accent: t.cobalt),
              const SizedBox(height: 8),
              TerminalPanel(
                borderColor: t.line,
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _detailRow(
                      context,
                      'Gross',
                      '',
                      currency.format(payslip.ytdGross),
                    ),
                    _detailRow(
                      context,
                      'PAYG tax',
                      '',
                      currency.format(payslip.ytdTax),
                    ),
                    _detailRow(
                      context,
                      'Superannuation',
                      '',
                      currency.format(payslip.ytdSuper),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TerminalSectionBar(title: 'LEAVE (HOURS)', accent: t.orange),
              const SizedBox(height: 8),
              TerminalPanel(
                borderColor: t.line,
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _detailRow(
                      context,
                      'Annual leave',
                      'taken ${payslip.annualLeaveTaken.toStringAsFixed(2)} · accrued ${payslip.annualLeaveAccrued.toStringAsFixed(2)}',
                      'balance ${payslip.annualLeaveBalance.toStringAsFixed(2)} h',
                    ),
                    _detailRow(
                      context,
                      'Personal leave',
                      'taken ${payslip.personalLeaveTaken.toStringAsFixed(2)} · accrued ${payslip.personalLeaveAccrued.toStringAsFixed(2)}',
                      'balance ${payslip.personalLeaveBalance.toStringAsFixed(2)} h',
                    ),
                  ],
                ),
              ),
              if (payslip.anomalies.isNotEmpty) ...[
                const SizedBox(height: 16),
                TerminalSectionBar(title: 'SHIFT NOTES', accent: t.orange),
                const SizedBox(height: 8),
                TerminalPanel(
                  borderColor: t.orange,
                  stripeColor: t.orange,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final note in payslip.anomalies)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '- $note',
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w500,
                              color: t.text,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (onSend != null) ...[
                TerminalActionButton(
                  icon: Icons.send_rounded,
                  label: 'SEND TO EMPLOYEE',
                  background: t.lime,
                  foreground: terminalInkOn(t.lime),
                  height: 46,
                  onPressed: onSend,
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      icon: Icons.download_rounded,
                      label: 'DOWNLOAD PDF',
                      background: t.cobalt,
                      foreground: terminalInkOn(t.cobalt),
                      height: 46,
                      onPressed: onDownload,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalActionButton(
                      icon: Icons.share_rounded,
                      label: 'SHARE PDF',
                      outlined: true,
                      borderColor: t.line,
                      foreground: t.text,
                      height: 46,
                      onPressed: onShare,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyLine(BuildContext context, String text) {
    final t = TerminalTheme.forContext(context);
    return Text(
      text,
      style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
    );
  }

  Widget _summaryRow(
    BuildContext context,
    String label,
    String value, {
    bool emphasize = false,
  }) {
    final t = TerminalTheme.forContext(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: emphasize ? Colors.transparent : t.line,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: emphasize
                  ? t.display(size: 14, weight: FontWeight.w800, color: t.text)
                  : t.mono(size: 11, weight: FontWeight.w600, color: t.muted),
            ),
          ),
          Text(
            value,
            style: t
                .mono(
                  size: emphasize ? 16 : 12,
                  weight: FontWeight.w800,
                  color: emphasize ? t.lime : t.text,
                )
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    String label,
    String detail,
    String value,
  ) {
    final t = TerminalTheme.forContext(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: t.mono(size: 11, weight: FontWeight.w600, color: t.text),
            ),
          ),
          if (detail.isNotEmpty)
            Expanded(
              flex: 3,
              child: Text(
                detail,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
            ),
          Text(
            value,
            style: t
                .mono(size: 11, weight: FontWeight.w700, color: t.text)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [PayslipsView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class PayslipsView extends StatelessWidget {
  final String organizationId;
  final bool isAdmin;
  final String? employeeEmail;
  final String? adminEmail;

  const PayslipsView({
    super.key,
    required this.organizationId,
    this.isAdmin = true,
    this.employeeEmail,
    this.adminEmail,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _PayslipsViewBody(
        organizationId: organizationId,
        isAdmin: isAdmin,
        employeeEmail: employeeEmail,
        adminEmail: adminEmail,
      ),
    );
  }
}
