import 'package:flutter/material.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
  final TextEditingController _overrideReasonController =
      TextEditingController();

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

  void _showSnack(
    String message, {
    bool isError = false,
    bool neutral = false,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? TerminalTheme.errorFor(context)
            : neutral
            ? Theme.of(context).colorScheme.inverseSurface
            : TerminalTheme.successFor(context),
      ),
    );
  }

  Future<void> _pickDate(bool isFrom) async {
    final now = DateTime.now();
    final picked = await showBauhausDatePicker(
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
    if (_allowBlockedItems &&
        _overrideReasonController.text.trim().length < 10) {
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
        backgroundColor: TerminalTheme.primaryFor(context),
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(BauhausDesign.space6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPeriodStrip(context, colorScheme),
            const SizedBox(height: BauhausDesign.space3),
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
            _buildTelemetry(context, colorScheme, result),
            const SizedBox(height: BauhausDesign.space4),
            _buildClientRows(context, colorScheme, result),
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
                          style: TerminalTheme.display(
                            size: 11,
                            weight: FontWeight.w800,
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
                    style: TerminalTheme.display(
                      size: 10,
                      weight: FontWeight.w600,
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
                        style: TerminalTheme.display(
                          size: 16,
                          weight: FontWeight.bold,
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
                        backgroundColor: TerminalTheme.primaryFor(context),
                        foregroundColor: TerminalTheme.bg,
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
                                TerminalTheme.infoFor(context),
                              ),
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.receipt_long, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  'GENERATE INVOICES',
                                  style: TerminalTheme.display(
                                    size: 14,
                                    weight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
            if (result != null && result.warnings.isNotEmpty) ...[
              const SizedBox(height: BauhausDesign.space5),
              for (final warning in result.warnings)
                Padding(
                  padding: const EdgeInsets.only(bottom: BauhausDesign.space2),
                  child: _buildWarningCard(context, warning),
                ),
            ],
            const SizedBox(height: BauhausDesign.space6),
          ],
        ),
      ),
    );
  }

  // ── Terminal redesign (Stitch: CLIENT INVOICE RUN) ───────────────────────

  void _shiftPeriod(int direction) {
    setState(() {
      final span = _toDate.difference(_fromDate).inDays + 1;
      final shift = Duration(days: direction * span);
      _fromDate = _fromDate.add(shift);
      _toDate = _toDate.add(shift);
    });
  }

  Widget _buildPeriodStrip(BuildContext context, ColorScheme scheme) {
    final fmt = DateFormat('dd MMM yyyy').format;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _shiftPeriod(-1),
            icon: Icon(Icons.chevron_left, color: scheme.primary),
          ),
          Expanded(
            child: InkWell(
              onTap: () => _pickDate(true),
              child: Column(
                children: [
                  Text(
                    '${fmt(_fromDate).toUpperCase()} - ${fmt(_toDate).toUpperCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TerminalTheme.mono(
                      size: 13,
                      weight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'BILLING PERIOD // TAP TO EDIT',
                    style: TerminalTheme.mono(
                      size: 9,
                      weight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _shiftPeriod(1),
            icon: Icon(Icons.chevron_right, color: scheme.primary),
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetry(
    BuildContext context,
    ColorScheme scheme,
    ClientInvoiceRunResult? result,
  ) {
    final summary = result?.summary;
    final registered = result?.isRegistered ?? false;
    final shifts = summary?.lineItems ?? 0;
    final clients = summary?.clientsWithInvoices ?? 0;
    final total = summary?.totalAmount ?? 0;
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              border: Border(bottom: BorderSide(color: scheme.outline)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'BATCH TELEMETRY SUMMARY',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TerminalTheme.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
                Container(
                  color: registered ? scheme.primary : scheme.tertiary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    registered ? 'NDIS_PROD_A' : 'UNREGISTERED',
                    style: TerminalTheme.mono(
                      size: 9,
                      weight: FontWeight.w700,
                      color: registered ? scheme.onPrimary : scheme.onTertiary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: _telemetryTile(context, 'CLIENTS', '$clients')),
                const SizedBox(width: 8),
                Expanded(child: _telemetryTile(context, 'SHIFTS', '$shifts')),
                const SizedBox(width: 8),
                Expanded(
                  child: _telemetryTile(
                    context,
                    'EST. TOTAL',
                    currency.format(total),
                    highlight: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _telemetryTile(
    BuildContext context,
    String label,
    String value, {
    bool highlight = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border.all(color: highlight ? scheme.primary : scheme.outline),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerminalTheme.mono(
              size: 10,
              weight: FontWeight.w700,
              color: highlight ? scheme.primary : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerminalTheme.mono(
              size: 18,
              weight: FontWeight.w700,
              color: highlight ? scheme.primary : scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClientRows(
    BuildContext context,
    ColorScheme scheme,
    ClientInvoiceRunResult? result,
  ) {
    final invoices = result?.invoices ?? const <ClientInvoiceRunInvoice>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'BILLABLE CLIENTS [${invoices.length.toString().padLeft(2, '0')}]',
                style: TerminalTheme.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (invoices.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border.all(color: scheme.outline),
            ),
            child: Text(
              'Run a preview to populate billable clients for the period.',
              style: TerminalTheme.display(
                size: 12,
                weight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          )
        else
          for (final invoice in invoices) ...[
            _clientRow(context, invoice),
            const SizedBox(height: 8),
          ],
      ],
    );
  }

  Widget _clientRow(BuildContext context, ClientInvoiceRunInvoice invoice) {
    final scheme = Theme.of(context).colorScheme;
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
    final hours = invoice.lineItems.fold<double>(
      0,
      (sum, line) => sum + line.quantity,
    );
    final stripe = switch (invoice.status) {
      'generated' => scheme.primary,
      'preview' => scheme.secondary,
      'failed' => scheme.error,
      _ => scheme.onSurfaceVariant,
    };
    final label = switch (invoice.status) {
      'generated' => 'GENERATED',
      'preview' => 'PREVIEW',
      'failed' => 'FAILED',
      _ => invoice.status.toUpperCase(),
    };
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 6, color: stripe),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            invoice.clientName.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TerminalTheme.display(
                              size: 14,
                              weight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${invoice.clientEmail} // ${invoice.kind == 'sil' ? 'SIL' : 'NDIS'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TerminalTheme.mono(
                              size: 10,
                              weight: FontWeight.w500,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${hours.toStringAsFixed(1)} SHIFTS',
                          style: TerminalTheme.mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          currency.format(invoice.totalAmount),
                          style: TerminalTheme.mono(
                            size: 14,
                            weight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWarningCard(
    BuildContext context,
    ClientInvoiceRunWarning warning,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = warning.isBlocking
        ? TerminalTheme.warningFor(context)
        : TerminalTheme.infoFor(context);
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
              style: TerminalTheme.display(
                size: 8,
                weight: FontWeight.w800,
                color: BauhausDesign.readableOnColor(color),
              ),
            ),
          ),
          const SizedBox(width: BauhausDesign.space2),
          Expanded(
            child: Text(
              warning.message,
              style: TerminalTheme.display(
                size: 10,
                weight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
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
                    style: TerminalTheme.display(
                      size: 10,
                      weight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('EEE, dd MMM yyyy').format(date),
                    style: TerminalTheme.display(
                      size: 14,
                      weight: FontWeight.w700,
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
        ? BauhausDesign.readableOnColor(TerminalTheme.infoFor(context))
        : colorScheme.onSurface;
    return Container(
      decoration: BoxDecoration(
        color: selected ? TerminalTheme.infoFor(context) : colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
        boxShadow: const [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _applyPreset(preset),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Text(
              label,
              style: TerminalTheme.display(
                size: 10,
                weight: FontWeight.w800,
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
