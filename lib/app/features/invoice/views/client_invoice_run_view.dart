import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/features/timesheet/utils/payroll_export_period.dart';
import '../models/client_invoice_run_models.dart';
import '../viewmodels/client_invoice_run_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Client invoice run: splits worked times into NDIS time bands, resolves the
/// band-specific support item and NDIS cap, applies registration pricing
/// rules, and generates client invoices (including SIL rosters of care).
class ClientInvoiceRunView extends ConsumerStatefulWidget {
  final String organizationId;

  const ClientInvoiceRunView({super.key, required this.organizationId});

  @override
  ConsumerState<ClientInvoiceRunView> createState() =>
      _ClientInvoiceRunViewState();
}

class _ClientInvoiceRunViewState extends ConsumerState<ClientInvoiceRunView> {
  PayrollExportPreset _preset = PayrollExportPreset.thisFortnight;
  late DateTime _fromDate;
  late DateTime _toDate;
  bool _allowBlockedItems = false;
  final TextEditingController _overrideReasonController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final period = resolvePayrollPreset(_preset, DateTime.now());
    _fromDate = period.start;
    _toDate = period.end;
  }

  @override
  void dispose() {
    _overrideReasonController.dispose();
    super.dispose();
  }

  void _applyPreset(PayrollExportPreset preset) {
    if (preset == PayrollExportPreset.custom) {
      setState(() => _preset = preset);
      return;
    }
    final period = resolvePayrollPreset(preset, DateTime.now());
    setState(() {
      _preset = preset;
      _fromDate = period.start;
      _toDate = period.end;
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

  Future<void> _pickDate(bool isFrom) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _fromDate : _toDate,
      firstDate: DateTime(now.year - 3),
      lastDate: DateTime(now.year + 2, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      _preset = PayrollExportPreset.custom;
      if (isFrom) {
        _fromDate = dateOnly(picked);
        if (_toDate.isBefore(_fromDate)) _toDate = _fromDate;
      } else {
        _toDate = dateOnly(picked);
        if (_toDate.isBefore(_fromDate)) _fromDate = _toDate;
      }
    });
  }

  Future<void> _run({required bool persist}) async {
    if (_allowBlockedItems && _overrideReasonController.text.trim().length < 10) {
      _showSnack(
        'Enter an override reason of at least 10 characters',
        isError: true,
      );
      return;
    }
    final notifier = ref.read(clientInvoiceRunViewModelProvider.notifier);
    final ok = await notifier.run(
      organizationId: widget.organizationId,
      from: _fromDate,
      to: _toDate,
      persist: persist,
      allowBlockedItems: _allowBlockedItems,
      overrideReason: _allowBlockedItems
          ? _overrideReasonController.text.trim()
          : null,
    );
    final error = ref.read(clientInvoiceRunViewModelProvider).value?.error;
    if (ok) {
      final result = ref.read(clientInvoiceRunViewModelProvider).value?.result;
      final count = result?.summary.invoicesGenerated ?? 0;
      _showSnack(
        persist
            ? 'Invoice run complete: $count invoice(s) generated'
            : 'Preview ready',
      );
    } else if (error != null) {
      _showSnack(error, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncState = ref.watch(clientInvoiceRunViewModelProvider);
    final state = asyncState.value ?? const ClientInvoiceRunState();
    final colorScheme = Theme.of(context).colorScheme;
    final result = state.result;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'CLIENT INVOICE RUN',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(BauhausDesign.space6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Billing Period',
              style: TerminalTheme.textTheme(context).headlineMedium,
            ),
            const SizedBox(height: BauhausDesign.space2),
            Text(
              'Worked shifts are split into NDIS time bands (weekday day, '
              'evening, night, Saturday, Sunday, public holiday) with breaks '
              'deducted, priced against band-specific support items and NDIS '
              'caps. SIL clients are billed from their roster of care.',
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
                  _dateSelector(
                    context,
                    'FROM',
                    _fromDate,
                    () => _pickDate(true),
                  ),
                  const SizedBox(height: BauhausDesign.space4),
                  Icon(Icons.arrow_downward, color: colorScheme.onSurface),
                  const SizedBox(height: BauhausDesign.space4),
                  _dateSelector(
                    context,
                    'TO',
                    _toDate,
                    () => _pickDate(false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: BauhausDesign.space5),
            Container(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border.all(color: colorScheme.outline, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'UNREGISTERED PROVIDER OVERRIDE',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      BauhausSwitch(
                        value: _allowBlockedItems,
                        onChanged: (value) =>
                            setState(() => _allowBlockedItems = value),
                        semanticLabel:
                            'Allow blocked items with unregistered provider override',
                      ),
                    ],
                  ),
                  Text(
                    'Include categories blocked for unregistered providers '
                    '(e.g. SIL) with a documented reason (min 10 characters).',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                  if (_allowBlockedItems) ...[
                    const SizedBox(height: BauhausDesign.space3),
                    TextField(
                      controller: _overrideReasonController,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Override reason',
                        hintText: 'Why these supports are being invoiced',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: BauhausDesign.space5),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.onSurface,
                        side: BorderSide(color: colorScheme.outline, width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusSm,
                          ),
                        ),
                      ),
                      onPressed: state.isLoading
                          ? null
                          : () => _run(persist: false),
                      child: Text(
                        'PREVIEW',
                        style: GoogleFonts.oswald(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: BauhausDesign.space3),
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 52,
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
                          side: BorderSide(
                            color: colorScheme.outline,
                            width: 2,
                          ),
                        ),
                        elevation: 0,
                      ),
                      onPressed: state.isLoading
                          ? null
                          : () => _run(persist: true),
                      child: state.isLoading
                          ? CircularProgressIndicator(
                              color: BauhausDesign.readableOnColor(
                                TerminalTheme.info,
                              ),
                            )
                          : Text(
                              'GENERATE INVOICES',
                              style: GoogleFonts.oswald(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
            if (result != null) ...[
              const SizedBox(height: BauhausDesign.space6),
              _buildResult(context, result),
            ],
            const SizedBox(height: BauhausDesign.space6),
          ],
        ),
      ),
    );
  }

  Widget _buildResult(BuildContext context, ClientInvoiceRunResult result) {
    final colorScheme = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    final summary = result.summary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (result.preview)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(BauhausDesign.space3),
            margin: const EdgeInsets.only(bottom: BauhausDesign.space3),
            decoration: BoxDecoration(
              color: TerminalTheme.warning,
              border: Border.all(color: TerminalTheme.textDark, width: 2),
            ),
            child: Text(
              'PREVIEW ONLY - nothing has been saved. Tap GENERATE INVOICES '
              'to create these invoices.',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: TerminalTheme.textDark,
              ),
            ),
          ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(BauhausDesign.space4),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border.all(color: colorScheme.outline, width: 2),
            boxShadow: const [BauhausDesign.shadowHardSm],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'SUMMARY ${result.from} to ${result.to}',
                      style: GoogleFonts.oswald(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: result.isRegistered
                          ? TerminalTheme.success
                          : TerminalTheme.warning,
                      border: Border.all(color: colorScheme.outline, width: 1),
                    ),
                    child: Text(
                      result.isRegistered
                          ? 'NDIS REGISTERED'
                          : 'UNREGISTERED (${result.registrationStatus})',
                      style: GoogleFonts.inter(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        color: BauhausDesign.readableOnColor(
                          result.isRegistered
                              ? TerminalTheme.success
                              : TerminalTheme.warning,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space2),
              Text(
                '${summary.clientsConsidered} client(s) considered · '
                '${summary.invoicesGenerated} generated · '
                '${summary.invoicesExisting} already billed · '
                '${summary.invoicesFailed} failed · '
                '${summary.invoicesPreview} previewed · '
                '${summary.silInvoices} SIL',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${summary.lineItems} line item(s) · total ${currency.format(summary.totalAmount)} · '
                '${summary.warnings} warning(s)',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        if (result.warnings.isNotEmpty) ...[
          const SizedBox(height: BauhausDesign.space4),
          Text(
            'WARNINGS',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          for (final warning in result.warnings) ...[
            _buildWarningCard(context, warning),
            const SizedBox(height: BauhausDesign.space2),
          ],
        ],
        if (result.invoices.isNotEmpty) ...[
          const SizedBox(height: BauhausDesign.space4),
          Text(
            'INVOICES',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          for (final invoice in result.invoices) ...[
            _buildInvoiceCard(context, invoice),
            const SizedBox(height: BauhausDesign.space3),
          ],
        ],
      ],
    );
  }

  Widget _buildWarningCard(
    BuildContext context,
    ClientInvoiceRunWarning warning,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = warning.isBlocking
        ? TerminalTheme.warning
        : TerminalTheme.info;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: color,
              border: Border.all(color: colorScheme.outline, width: 1),
            ),
            child: Text(
              warning.code.toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 8,
                fontWeight: FontWeight.w800,
                color: BauhausDesign.readableOnColor(color),
              ),
            ),
          ),
          const SizedBox(width: BauhausDesign.space2),
          Expanded(
            child: Text(
              warning.message,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceCard(
    BuildContext context,
    ClientInvoiceRunInvoice invoice,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    final statusColor = switch (invoice.status) {
      'generated' => TerminalTheme.success,
      'existing' => TerminalTheme.info,
      'failed' => TerminalTheme.error,
      _ => TerminalTheme.warning,
    };
    final statusInk = BauhausDesign.readableOnColor(statusColor);
    final kindLabel = invoice.kind == 'sil' ? 'SIL' : 'NDIS';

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
              color: statusColor,
              border: Border(
                bottom: BorderSide(color: statusInk, width: 2),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    invoice.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: statusInk,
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
                    color: statusInk,
                    border: Border.all(color: statusInk, width: 1.5),
                  ),
                  child: Text(
                    '$kindLabel · ${invoice.status.toUpperCase()}',
                    style: GoogleFonts.inter(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: statusColor,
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
                if (invoice.invoiceNumber != null ||
                    invoice.rosterOfCareId != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      invoice.invoiceNumber != null
                          ? 'Invoice ${invoice.invoiceNumber}'
                          : 'Roster of care ${invoice.rosterOfCareId}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                if (invoice.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      invoice.error!,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: TerminalTheme.error,
                      ),
                    ),
                  ),
                for (final line in invoice.lineItems)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            '${line.timeBand.isNotEmpty ? '${line.timeBand} · ' : ''}'
                            '${line.supportItemNumber} ${line.supportItemName}',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant,
                              height: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(width: BauhausDesign.space2),
                        Text(
                          '${line.quantity.toStringAsFixed(2)} h × '
                          '${currency.format(line.unitPrice)} = '
                          '${currency.format(line.totalPrice)}',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (invoice.kind == 'sil' && invoice.status == 'preview')
                  Text(
                    'SIL invoice will be generated from the roster of care.',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Total ${currency.format(invoice.totalAmount)}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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
            Icon(
              Icons.calendar_today_rounded,
              size: 18,
              color: colorScheme.onSurface,
            ),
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
            Icon(
              Icons.edit_calendar_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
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
}
