import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/core/providers/app_providers.dart' as app_providers;
import 'package:carenest/app/features/documents/services/document_send_service.dart';
import 'package:carenest/app/features/documents/widgets/send_document_sheet.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/timesheet/utils/payroll_export_period.dart';
import '../models/payslip_models.dart';
import '../services/payslip_pdf_service.dart';
import '../viewmodels/payslips_viewmodel.dart';

/// Admin payslip generation + list, or the employee's own payslips list
/// (`isAdmin: false`). Payslips are persisted records rendered as PDF.
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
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

  void _showSnack(String message, {bool isError = false, bool neutral = false}) {
    if (!mounted) return;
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
    final asyncState = ref.watch(payslipsViewModelProvider);
    final state = asyncState.value ?? const PayslipsState();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          widget.isAdmin ? 'PAYSLIPS' : 'MY PAYSLIPS',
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
        shape: Border(bottom: BorderSide(color: colorScheme.onSurface, width: 2)),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(payslipsViewModelProvider.notifier).reload(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(BauhausDesign.space6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.isAdmin) ..._buildGenerateSection(context, state),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.isAdmin ? 'GENERATED PAYSLIPS' : 'PAYSLIPS',
                      style: GoogleFonts.oswald(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  if (asyncState.isLoading && state.payslips.isEmpty)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space3),
              if (state.payslips.isEmpty && !asyncState.isLoading)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(BauhausDesign.space5),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    border: Border.all(color: colorScheme.outline, width: 2),
                  ),
                  child: Text(
                    widget.isAdmin
                        ? 'No payslips yet. Generate payslips for a pay period '
                              'above and they will be listed here.'
                        : 'No payslips have been issued to you yet.',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                for (final payslip in state.payslips) ...[
                  _buildPayslipCard(context, payslip),
                  const SizedBox(height: BauhausDesign.space3),
                ],
              const SizedBox(height: BauhausDesign.space6),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildGenerateSection(BuildContext context, PayslipsState state) {
    final colorScheme = Theme.of(context).colorScheme;
    return [
      Text(
        'Select Pay Period',
        style: TerminalTheme.textTheme(context).headlineMedium,
      ),
      const SizedBox(height: BauhausDesign.space2),
      Text(
        'Payslips use the SCHADS engine: ordinary and penalty hours, '
        'allowances, PAYG withholding, superannuation, leave and YTD.',
        style: TerminalTheme.textTheme(context).bodyMedium,
      ),
      const SizedBox(height: BauhausDesign.space5),
      Wrap(
        spacing: BauhausDesign.space2,
        runSpacing: BauhausDesign.space2,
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
            _dateSelector(context, 'START DATE', _startDate, () => _pickDate(true)),
            const SizedBox(height: BauhausDesign.space4),
            Icon(Icons.arrow_downward, color: colorScheme.onSurface),
            const SizedBox(height: BauhausDesign.space4),
            _dateSelector(context, 'END DATE', _endDate, () => _pickDate(false)),
            const SizedBox(height: BauhausDesign.space4),
            Divider(color: colorScheme.outline, thickness: 1.5),
            const SizedBox(height: BauhausDesign.space4),
            _dateSelector(context, 'PAY DATE', _payDate, _pickPayDate),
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
      const SizedBox(height: BauhausDesign.space6),
      SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: TerminalTheme.info,
            foregroundColor: BauhausDesign.readableOnColor(TerminalTheme.info),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
              side: BorderSide(color: colorScheme.outline, width: 2),
            ),
            elevation: 0,
          ),
          onPressed: state.isGenerating ? null : _generate,
          child: state.isGenerating
              ? CircularProgressIndicator(
                  color: BauhausDesign.readableOnColor(TerminalTheme.info),
                )
              : Text(
                  'GENERATE PAYSLIPS',
                  style: GoogleFonts.oswald(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
        ),
      ),
      const SizedBox(height: BauhausDesign.space6),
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
    final picked = await showDatePicker(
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
    final picked = await showDatePicker(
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
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(BauhausDesign.space4),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          border: Border.all(color: colorScheme.outline, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 18, color: colorScheme.onSurface),
            const SizedBox(width: BauhausDesign.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('EEE, dd MMM yyyy').format(date),
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.edit_calendar_rounded, size: 18, color: colorScheme.onSurfaceVariant),
          ],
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
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _frequency = value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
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

  Widget _buildPayslipCard(BuildContext context, Payslip payslip) {
    final colorScheme = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    final isIssued = payslip.status == 'issued';
    final badgeColor = isIssued ? TerminalTheme.success : TerminalTheme.warning;
    final badgeInk = BauhausDesign.readableOnColor(badgeColor);
    final name = payslip.employeeName;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openDetail(payslip),
        child: Container(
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
                  color: TerminalTheme.secondary,
                  border: Border(
                    bottom: BorderSide(
                      color: BauhausDesign.readableOnColor(TerminalTheme.secondary),
                      width: 2,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        name.isNotEmpty ? name : payslip.employeeEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: BauhausDesign.readableOnColor(TerminalTheme.secondary),
                        ),
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: badgeInk,
                        border: Border.all(color: badgeInk, width: 1.5),
                      ),
                      child: Text(
                        payslip.status.toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: badgeColor,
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
                      '${payslip.periodLabel} · ${payslip.payFrequency} · pay ${payslip.payDate}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Gross ${currency.format(payslip.grossPay)} · '
                      'PAYG ${currency.format(payslip.paygTax)} · '
                      'Super ${currency.format(payslip.superannuation)} · '
                      'Net ${currency.format(payslip.netPay)}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                    if (payslip.anomalies.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: TerminalTheme.warning,
                          border: Border.all(color: TerminalTheme.textDark, width: 1),
                        ),
                        child: Text(
                          '${payslip.anomalies.length} shift note'
                          '${payslip.anomalies.length == 1 ? '' : 's'}',
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: TerminalTheme.textDark,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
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
      backgroundColor: Theme.of(context).colorScheme.surface,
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
    final employeeLabel = payslip.employeeName.isNotEmpty
        ? payslip.employeeName
        : payslip.employeeEmail;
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
    final colorScheme = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    final name = payslip.employeeName;

    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.all(BauhausDesign.space5),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name.isNotEmpty ? name : payslip.employeeEmail,
                    style: GoogleFonts.oswald(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: colorScheme.onSurface),
                ),
              ],
            ),
            Text(
              '${payslip.periodLabel} · pay date ${payslip.payDate}',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: BauhausDesign.space4),
            _summaryRow(context, 'Gross pay', currency.format(payslip.grossPay)),
            _summaryRow(context, 'PAYG tax', currency.format(payslip.paygTax)),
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
            const SizedBox(height: BauhausDesign.space4),
            _sectionLabel(context, 'EARNINGS'),
            if (payslip.earningLines.isEmpty)
              _emptyLine(context, 'No hours recorded in this period.')
            else
              for (final line in payslip.earningLines)
                _detailRow(
                  context,
                  line.label,
                  '${line.hours.toStringAsFixed(2)} hrs',
                  currency.format(line.amount),
                ),
            if (payslip.allowanceLines.isNotEmpty) ...[
              const SizedBox(height: BauhausDesign.space4),
              _sectionLabel(context, 'ALLOWANCES'),
              for (final line in payslip.allowanceLines)
                _detailRow(context, line.label, '', currency.format(line.amount)),
            ],
            const SizedBox(height: BauhausDesign.space4),
            _sectionLabel(context, 'YEAR TO DATE'),
            _detailRow(context, 'Gross', '', currency.format(payslip.ytdGross)),
            _detailRow(context, 'PAYG tax', '', currency.format(payslip.ytdTax)),
            _detailRow(context, 'Superannuation', '', currency.format(payslip.ytdSuper)),
            const SizedBox(height: BauhausDesign.space4),
            _sectionLabel(context, 'LEAVE (HOURS)'),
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
            if (payslip.anomalies.isNotEmpty) ...[
              const SizedBox(height: BauhausDesign.space4),
              _sectionLabel(context, 'SHIFT NOTES'),
              for (final note in payslip.anomalies)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '- $note',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: BauhausDesign.space5),
            if (onSend != null) ...[
              _sheetButton(
                context,
                icon: Icons.send_rounded,
                label: 'SEND TO EMPLOYEE',
                onTap: onSend!,
                color: TerminalTheme.primary,
              ),
              const SizedBox(height: BauhausDesign.space3),
            ],
            Row(
              children: [
                Expanded(
                  child: _sheetButton(
                    context,
                    icon: Icons.download_rounded,
                    label: 'DOWNLOAD PDF',
                    onTap: onDownload,
                    color: TerminalTheme.info,
                  ),
                ),
                const SizedBox(width: BauhausDesign.space3),
                Expanded(
                  child: _sheetButton(
                    context,
                    icon: Icons.share_rounded,
                    label: 'SHARE PDF',
                    onTap: onShare,
                    color: TerminalTheme.secondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _emptyLine(BuildContext context, String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }

  Widget _summaryRow(
    BuildContext context,
    String label,
    String value, {
    bool emphasize = false,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant, width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: emphasize ? 14 : 12,
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: emphasize ? 15 : 12,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w700,
              color: colorScheme.onSurface,
            ),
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
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              detail,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheetButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color color,
  }) {
    final ink = BauhausDesign.readableOnColor(color);
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: ink,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
          side: BorderSide(color: Theme.of(context).colorScheme.outline, width: 2),
        ),
        elevation: 0,
      ),
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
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

  const PayslipsView({super.key, required this.organizationId, this.isAdmin = true, this.employeeEmail, this.adminEmail});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _PayslipsViewBody(organizationId: organizationId, isAdmin: isAdmin, employeeEmail: employeeEmail, adminEmail: adminEmail),
    );
  }
}
