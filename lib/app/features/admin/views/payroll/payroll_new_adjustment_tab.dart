import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../viewmodels/payroll_adjustment_view_model.dart';

/// Tab 2 — the bulk-raise wizard: scope + percentage + effective date +
/// documented reason -> no-write preview -> create draft -> apply.
///
/// Form input lives here as ephemeral UI state; all business state and calls
/// go through the Riverpod viewmodel (MVVM).
class PayrollNewAdjustmentTab extends ConsumerStatefulWidget {
  const PayrollNewAdjustmentTab({super.key});

  @override
  ConsumerState<PayrollNewAdjustmentTab> createState() =>
      _PayrollNewAdjustmentTabState();
}

class _PayrollNewAdjustmentTabState
    extends ConsumerState<PayrollNewAdjustmentTab> {
  final _nameController = TextEditingController();
  final _percentController = TextEditingController();
  final _levelsController = TextEditingController();
  final _reasonController = TextEditingController();
  DateTime? _effectiveDate;
  String _scopeMode = 'all';

  @override
  void dispose() {
    _nameController.dispose();
    _percentController.dispose();
    _levelsController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _notify(String message, {bool error = false}) {
    if (!mounted) return;
    if (error) {
      showErrorSnack(context, message);
    } else {
      showSuccessSnack(context, message);
    }
  }

  String? _validate(AppLocalizations l10n) {
    if (_nameController.text.trim().length < 3) {
      return l10n.payrollValidationName;
    }
    final pct = double.tryParse(_percentController.text.trim());
    if (pct == null || pct <= 0 || pct > 100) {
      return l10n.payrollValidationPercent;
    }
    if (_effectiveDate == null) return l10n.payrollValidationDate;
    if (_scopeMode == 'levels' && _levelsController.text.trim().isEmpty) {
      return l10n.payrollValidationLevels;
    }
    if (_reasonController.text.trim().length < 10) {
      return l10n.payrollValidationReason;
    }
    return null;
  }

  Map<String, dynamic>? _scope() => _scopeMode == 'levels'
      ? {
          'mode': 'levels',
          'levels': _levelsController.text
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList(),
        }
      : {'mode': 'all'};

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showBauhausDatePicker(
      context: context,
      initialDate: _effectiveDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) setState(() => _effectiveDate = picked);
  }

  Future<void> _preview() async {
    final l10n = AppLocalizations.of(context)!;
    final problem = _validate(l10n);
    if (problem != null) {
      _notify(problem, error: true);
      return;
    }
    final pct = double.parse(_percentController.text.trim());
    await ref
        .read(payrollAdjustmentViewModelProvider.notifier)
        .previewAdjustment(
          percentRaise: pct,
          scopeMode: _scopeMode,
          levels: _scope()?['levels'] as List<String>? ?? const [],
        );
  }

  Future<void> _createDraftOnly() async {
    final l10n = AppLocalizations.of(context)!;
    final problem = _validate(l10n);
    if (problem != null) {
      _notify(problem, error: true);
      return;
    }
    final id = await ref
        .read(payrollAdjustmentViewModelProvider.notifier)
        .createDraft(
          name: _nameController.text.trim(),
          percentRaise: double.parse(_percentController.text.trim()),
          effectiveDate: _effectiveDate!,
          reason: _reasonController.text.trim(),
          scopeMode: _scopeMode,
          levels: _scope()?['levels'] as List<String>? ?? const [],
        );
    if (!mounted) return;
    if (id == null) {
      final error = ref.read(payrollAdjustmentViewModelProvider).error;
      _notify(error ?? l10n.payrollCreateFailed, error: true);
    } else {
      _notify(l10n.payrollDraftCreated);
    }
  }

  Future<void> _createAndApply() async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final problem = _validate(l10n);
    if (problem != null) {
      _notify(problem, error: true);
      return;
    }
    final count = ref
        .read(payrollAdjustmentViewModelProvider)
        .previewRows
        .length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.check_circle_outline_sharp,
        title: Text(l10n.payrollConfirmApplyTitle.toUpperCase()),
        content: Text(
          count > 0
              ? '${l10n.payrollConfirmApplyBody}\n\n'
                    '$count ${l10n.payrollAffectedEmployees}'
              : l10n.payrollConfirmApplyBody,
          style: t.mono(
            size: 11.5,
            weight: FontWeight.w500,
            color: t.text,
            height: 1.4,
          ),
        ),
        actions: [
          TerminalActionButton(
            label: l10n.cancel,
            outlined: true,
            expand: false,
            height: 40,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          TerminalActionButton(
            label: l10n.payrollApplyButton,
            expand: false,
            height: 40,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final id = await ref
        .read(payrollAdjustmentViewModelProvider.notifier)
        .createDraft(
          name: _nameController.text.trim(),
          percentRaise: double.parse(_percentController.text.trim()),
          effectiveDate: _effectiveDate!,
          reason: _reasonController.text.trim(),
          scopeMode: _scopeMode,
          levels: _scope()?['levels'] as List<String>? ?? const [],
        );
    if (!mounted) return;
    if (id == null) {
      final error = ref.read(payrollAdjustmentViewModelProvider).error;
      _notify(error ?? l10n.payrollCreateFailed, error: true);
      return;
    }
    final applyError = await ref
        .read(payrollAdjustmentViewModelProvider.notifier)
        .applyAdjustment(id);
    if (!mounted) return;
    _notify(applyError ?? l10n.payrollApplied, error: applyError != null);
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(payrollAdjustmentViewModelProvider);
    final isReady =
        _effectiveDate != null &&
        _nameController.text.trim().length >= 3 &&
        (double.tryParse(_percentController.text.trim()) ?? 0) > 0;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: t.card,
            border: Border(bottom: BorderSide(color: t.line, width: 1)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'PAYROLL CYCLE // ${_effectiveDate != null ? DateFormat('dd MMM yyyy').format(_effectiveDate!).toUpperCase() : 'SELECT DATE'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.lime,
                        letterSpacing: 0.7,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    color: isReady ? t.lime : t.orange,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isReady ? 'READY' : 'DRAFT',
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w800,
                      color: isReady ? t.lime : t.orange,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.payrollNewIntro,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                _formPanel(
                  t: t,
                  header: '01 // Adjustment & Scope',
                  tag: _scopeMode == 'all' ? 'ALL STAFF' : 'BY LEVELS',
                  tagColor: t.secondary,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BauhausTextField(
                        controller: _nameController,
                        label: l10n.payrollAdjustmentName.toUpperCase(),
                        hintText: l10n.payrollAdjustmentNameHint,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.payrollScope.toUpperCase(),
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TerminalFilterBar(
                        labels: [l10n.payrollScopeAll, l10n.payrollScopeLevels],
                        selectedIndex: _scopeMode == 'all' ? 0 : 1,
                        onSelected: (index) => setState(
                          () => _scopeMode = index == 0 ? 'all' : 'levels',
                        ),
                      ),
                      if (_scopeMode == 'levels') ...[
                        const SizedBox(height: 10),
                        BauhausTextField(
                          controller: _levelsController,
                          hintText: l10n.payrollLevelsHint,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _formPanel(
                  t: t,
                  header: '02 // Rate Delta & Effective Date',
                  tag: 'AUD %',
                  tagColor: t.muted,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: BauhausTextField(
                            controller: _percentController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            label: l10n.payrollPercentRaise.toUpperCase(),
                            hintText: l10n.payrollPercentHint,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.payrollEffectiveDate.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: t.text,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Expanded(
                                child: InkWell(
                                  onTap: _pickDate,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 48,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: t.panel,
                                      border: Border.all(
                                        color: _effectiveDate != null
                                            ? t.lime
                                            : t.line,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _effectiveDate != null
                                                ? DateFormat('dd MMM yyyy')
                                                      .format(_effectiveDate!)
                                                      .toUpperCase()
                                                : l10n.payrollPickDate
                                                      .toUpperCase(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: t
                                                .mono(
                                                  size: 11,
                                                  weight: FontWeight.w700,
                                                  color: _effectiveDate != null
                                                      ? t.text
                                                      : t.muted,
                                                )
                                                .copyWith(
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Icon(
                                          Icons.calendar_today_sharp,
                                          size: 16,
                                          color: _effectiveDate != null
                                              ? t.lime
                                              : t.muted,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _formPanel(
                  t: t,
                  header: '03 // ${l10n.payrollReason}',
                  tag: 'REQUIRED',
                  tagColor: t.orange,
                  child: BauhausTextField(
                    controller: _reasonController,
                    hintText: l10n.payrollReasonHint,
                    maxLines: 3,
                  ),
                ),
                const SizedBox(height: 12),
                _formPanel(
                  t: t,
                  header: '04 // ${l10n.payrollAffectedPreview}',
                  tag: '${state.previewRows.length} STAFF',
                  tagColor: state.previewRows.isNotEmpty ? t.lime : t.muted,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TerminalActionButton(
                        label: l10n.payrollPreviewButton,
                        icon: Icons.visibility_outlined,
                        outlined: true,
                        borderColor: t.lime,
                        foreground: t.lime,
                        isLoading: state.previewLoading,
                        onPressed: state.previewLoading ? null : _preview,
                      ),
                      if (state.previewRows.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: t.card,
                            border: Border.all(color: t.line, width: 1),
                          ),
                          child: Column(
                            children: [
                              for (
                                var i = 0;
                                i < state.previewRows.length;
                                i++
                              ) ...[
                                if (i > 0)
                                  Divider(
                                    color: t.line,
                                    height: 1,
                                    thickness: 1,
                                  ),
                                _previewRow(
                                  t,
                                  l10n,
                                  state.previewRows[i].employeeName,
                                  state.previewRows[i].payPoint,
                                  state.previewRows[i].currentBaseRate,
                                  state.previewRows[i].projectedBaseRate,
                                ),
                              ],
                            ],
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
        TerminalBottomActionBar(
          child: Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: l10n.payrollCreateDraft,
                  outlined: true,
                  height: 46,
                  onPressed: state.isMutating ? null : _createDraftOnly,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TerminalActionButton(
                  label: '${l10n.payrollCreateAndApply} →',
                  height: 46,
                  isLoading: state.isMutating,
                  onPressed: state.isMutating ? null : _createAndApply,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _formPanel({
    required TerminalThemeContext t,
    required String header,
    required String tag,
    required Color tagColor,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: t.card,
              border: Border(bottom: BorderSide(color: t.line, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    header.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  tag.toUpperCase(),
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: tagColor,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(12), child: child),
        ],
      ),
    );
  }

  Widget _previewRow(
    TerminalThemeContext t,
    AppLocalizations l10n,
    String? employeeName,
    String? payPoint,
    double? currentBaseRate,
    double? projectedBaseRate,
  ) {
    final name = (employeeName?.trim().isNotEmpty ?? false)
        ? employeeName!.trim()
        : l10n.payrollEmployeeFallback;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
                if (payPoint != null && payPoint.trim().isNotEmpty)
                  Text(
                    payPoint.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9,
                      weight: FontWeight.w600,
                      color: t.muted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (currentBaseRate != null && projectedBaseRate != null)
            Text(
              '\$${currentBaseRate.toStringAsFixed(2)} → '
              '\$${projectedBaseRate.toStringAsFixed(2)}',
              style: t
                  .mono(size: 11, weight: FontWeight.w800, color: t.lime)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
        ],
      ),
    );
  }
}
