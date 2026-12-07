import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import '../../viewmodels/payroll_adjustment_view_model.dart';

/// Tab 2 — the bulk-raise wizard: scope + percentage + effective date +
/// documented reason -> no-write preview -> create draft -> apply.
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

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: error
              ? const TextStyle(color: Colors.white)
              : const TextStyle(color: Colors.black),
        ),
        backgroundColor: error ? BauhausDesign.error : null,
      ),
    );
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
      _snack(problem, error: true);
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
      _snack(problem, error: true);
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
      _snack(error ?? l10n.payrollCreateFailed, error: true);
    } else {
      _snack(l10n.payrollDraftCreated);
    }
  }

  Future<void> _createAndApply() async {
    final l10n = AppLocalizations.of(context)!;
    final problem = _validate(l10n);
    if (problem != null) {
      _snack(problem, error: true);
      return;
    }
    final count = ref
        .read(payrollAdjustmentViewModelProvider)
        .previewRows
        .length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: BauhausDesign.neutral,
        title: Text(l10n.payrollConfirmApplyTitle),
        content: Text(
          count > 0
              ? '${l10n.payrollConfirmApplyBody}\n\n$count ${l10n.payrollAffectedEmployees.toLowerCase()}'
              : l10n.payrollConfirmApplyBody,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: BauhausDesign.primary,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.payrollApplyButton,
              style: const TextStyle(color: Colors.black),
            ),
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
      _snack(error ?? l10n.payrollCreateFailed, error: true);
      return;
    }
    final applyError = await ref
        .read(payrollAdjustmentViewModelProvider.notifier)
        .applyAdjustment(id);
    if (!mounted) return;
    _snack(applyError ?? l10n.payrollApplied, error: applyError != null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(payrollAdjustmentViewModelProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.payrollNewIntro,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 20),
          _label(l10n.payrollAdjustmentName),
          TextField(
            controller: _nameController,
            decoration: _inputDecoration(l10n.payrollAdjustmentNameHint),
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 16),
          _label(l10n.payrollPercentRaise),
          TextField(
            controller: _percentController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _inputDecoration(l10n.payrollPercentHint),
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 16),
          _label(l10n.payrollScope),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.payrollScopeAll),
                selected: _scopeMode == 'all',
                onSelected: (_) => setState(() => _scopeMode = 'all'),
                selectedColor: BauhausDesign.primary.withOpacity(0.25),
                labelStyle: const TextStyle(color: Colors.white),
              ),
              ChoiceChip(
                label: Text(l10n.payrollScopeLevels),
                selected: _scopeMode == 'levels',
                onSelected: (_) => setState(() => _scopeMode = 'levels'),
                selectedColor: BauhausDesign.primary.withOpacity(0.25),
                labelStyle: const TextStyle(color: Colors.white),
              ),
            ],
          ),
          if (_scopeMode == 'levels') ...[
            const SizedBox(height: 10),
            TextField(
              controller: _levelsController,
              decoration: _inputDecoration(l10n.payrollLevelsHint),
              style: const TextStyle(color: Colors.white),
            ),
          ],
          const SizedBox(height: 16),
          _label(l10n.payrollEffectiveDate),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.event_rounded),
            label: Text(
              _effectiveDate != null
                  ? DateFormat.yMMMd().format(_effectiveDate!)
                  : l10n.payrollPickDate,
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white38),
            ),
          ),
          const SizedBox(height: 16),
          _label(l10n.payrollReason),
          TextField(
            controller: _reasonController,
            maxLines: 3,
            decoration: _inputDecoration(l10n.payrollReasonHint),
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: state.previewLoading ? null : _preview,
            icon: state.previewLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.visibility_rounded),
            label: Text(l10n.payrollPreviewButton),
            style: OutlinedButton.styleFrom(
              foregroundColor: BauhausDesign.primary,
              side: const BorderSide(color: BauhausDesign.primary),
            ),
          ),
          if (state.previewRows.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              '${l10n.payrollAffectedPreview} (${state.previewRows.length})',
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 11,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ...state.previewRows.map(
              (row) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${row.employeeName ?? row.employeeId}'
                        '${row.payPoint != null ? '  •  ${row.payPoint}' : ''}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (row.currentBaseRate != null &&
                        row.projectedBaseRate != null)
                      Text(
                        '\$${row.currentBaseRate!.toStringAsFixed(2)} → '
                        '\$${row.projectedBaseRate!.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: BauhausDesign.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: state.isMutating ? null : _createDraftOnly,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white38),
                  ),
                  child: Text(l10n.payrollCreateDraft),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: state.isMutating ? null : _createAndApply,
                  style: FilledButton.styleFrom(
                    backgroundColor: BauhausDesign.primary,
                  ),
                  child: state.isMutating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : Text(
                          l10n.payrollCreateAndApply,
                          style: const TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: Colors.white38,
        fontSize: 11,
        letterSpacing: 1.1,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Colors.white38),
    enabledBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Colors.white24),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: BauhausDesign.primary),
    ),
  );
}
