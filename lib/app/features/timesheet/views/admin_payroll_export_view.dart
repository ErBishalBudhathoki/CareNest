import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../utils/payroll_export_period.dart';
import '../viewmodels/payroll_export_viewmodel.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';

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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(payrollExportViewModelProvider);
    final colorScheme = Theme.of(context).colorScheme;

    ref.listen<AsyncValue<PayrollExportResult?>>(
      payrollExportViewModelProvider,
      (previous, next) {
        if (next.hasError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(next.error.toString()),
              backgroundColor: BauhausDesign.error,
            ),
          );
        }
        final prevLoading = previous?.isLoading ?? false;
        if (!next.isLoading && !next.hasError && prevLoading) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.exportGeneratedSuccessfully,
              ),
              backgroundColor: BauhausDesign.success,
            ),
          );
        }
      },
    );

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'PAYROLL EXPORT',
          style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        centerTitle: true,
        backgroundColor: BauhausDesign.primary,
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
            Text(
              'Select Pay Period',
              style: BauhausDesign.getTextTheme(context).headlineMedium,
            ),
            const SizedBox(height: BauhausDesign.space2),
            Text(
              'Choose the pay period, frequency and pay date. The export '
              'includes SCHADS hours and penalties, allowances, gross, PAYG '
              'tax, super, leave, YTD and anomalies.',
              style: BauhausDesign.getTextTheme(context).bodyMedium,
            ),
            const SizedBox(height: BauhausDesign.space5),

            // Period presets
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

            // Date range card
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

            // Pay frequency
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

            // Export button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: BauhausDesign.primary,
                  foregroundColor: colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                    side: BorderSide(color: colorScheme.outline, width: 2),
                  ),
                  elevation: 0,
                ),
                onPressed: state.isLoading
                    ? null
                    : () {
                        ref
                            .read(payrollExportViewModelProvider.notifier)
                            .exportPayroll(
                              startDate: _startDate,
                              endDate: _endDate,
                              organizationId: widget.organizationId,
                              payFrequency: _frequency,
                              payDate: _payDate,
                            );
                      },
                child: state.isLoading
                    ? CircularProgressIndicator(color: colorScheme.onSurface)
                    : Text(
                        'EXPORT CSV',
                        style: GoogleFonts.oswald(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: BauhausDesign.space5),

            if (state.value != null) _buildSummaryCard(context, state.value!),
          ],
        ),
      ),
    );
  }

  Widget _presetChip(String label, PayrollExportPreset preset) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _preset == preset;
    return Container(
      decoration: BoxDecoration(
        color: selected ? BauhausDesign.primary : colorScheme.surface,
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
                color: selected
                    ? BauhausDesign.textDark
                    : colorScheme.onSurface,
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
    return Container(
      decoration: BoxDecoration(
        color: selected ? BauhausDesign.primary : colorScheme.surface,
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
                  color: selected
                      ? BauhausDesign.textDark
                      : colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, PayrollExportResult result) {
    final colorScheme = Theme.of(context).colorScheme;
    final summary = result.summary;
    final currency = NumberFormat.currency(locale: 'en_AU', symbol: '\$');

    Widget stat(String label, String value) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(BauhausDesign.space3),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border.all(color: colorScheme.outline, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: GoogleFonts.oswald(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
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
            decoration: const BoxDecoration(
              color: BauhausDesign.primary,
              border: Border(
                bottom: BorderSide(color: BauhausDesign.textDark, width: 2),
              ),
            ),
            child: Text(
              'EXPORT READY — ${summary.employees} EMPLOYEE(S)',
              style: GoogleFonts.oswald(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: BauhausDesign.textDark,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    stat('HOURS', summary.totalHours.toStringAsFixed(2)),
                    const SizedBox(width: BauhausDesign.space2),
                    stat('GROSS', currency.format(summary.totalGrossPay)),
                    const SizedBox(width: BauhausDesign.space2),
                    stat('PAYG TAX', currency.format(summary.totalTax)),
                  ],
                ),
                const SizedBox(height: BauhausDesign.space2),
                Row(
                  children: [
                    stat('SUPER', currency.format(summary.totalSuper)),
                    const SizedBox(width: BauhausDesign.space2),
                    stat('NET PAY', currency.format(summary.totalNetPay)),
                    const SizedBox(width: BauhausDesign.space2),
                    stat('ANOMALIES', '${summary.anomalies}'),
                  ],
                ),
                const SizedBox(height: BauhausDesign.space3),
                Text(
                  '${summary.periodStart} → ${summary.periodEnd} · '
                  '${summary.payFrequency} · pay date ${summary.payDate}\n'
                  '${result.filename}',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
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
                  style: BauhausDesign.getTextTheme(context).labelSmall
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
          // Keep the pay date on or after the period end.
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
