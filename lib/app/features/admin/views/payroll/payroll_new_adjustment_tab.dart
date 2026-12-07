import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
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

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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
        title: Text(l10n.payrollConfirmApplyTitle),
        content: Text(
          count > 0
              ? '${l10n.payrollConfirmApplyBody}\n\n'
                    '$count ${l10n.payrollAffectedEmployees}'
              : l10n.payrollConfirmApplyBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          BauhausActionButton(
            text: l10n.payrollApplyButton,
            variant: BauhausActionVariant.primary,
            isSmall: true,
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
    final cs = Theme.of(context).colorScheme;
    final state = ref.watch(payrollAdjustmentViewModelProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.payrollNewIntro,
            style: BauhausDesign.getTextTheme(
              context,
            ).bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          BauhausTextField(
            controller: _nameController,
            label: l10n.payrollAdjustmentName,
            hintText: l10n.payrollAdjustmentNameHint,
          ),
          const SizedBox(height: 16),
          BauhausTextField(
            controller: _percentController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            label: l10n.payrollPercentRaise,
            hintText: l10n.payrollPercentHint,
          ),
          const SizedBox(height: 16),
          _label(l10n.payrollScope),
          Wrap(
            spacing: 8,
            children: [
              BauhausChip(
                label: l10n.payrollScopeAll,
                isSelected: _scopeMode == 'all',
                onTap: () => setState(() => _scopeMode = 'all'),
              ),
              BauhausChip(
                label: l10n.payrollScopeLevels,
                isSelected: _scopeMode == 'levels',
                onTap: () => setState(() => _scopeMode = 'levels'),
              ),
            ],
          ),
          if (_scopeMode == 'levels') ...[
            const SizedBox(height: 10),
            BauhausTextField(
              controller: _levelsController,
              hintText: l10n.payrollLevelsHint,
            ),
          ],
          const SizedBox(height: 16),
          _label(l10n.payrollEffectiveDate),
          BauhausActionButton(
            text: _effectiveDate != null
                ? DateFormat.yMMMd().format(_effectiveDate!)
                : l10n.payrollPickDate,
            icon: Icons.event_rounded,
            isOutlined: true,
            isFullWidth: true,
            onPressed: _pickDate,
          ),
          const SizedBox(height: 16),
          BauhausTextField(
            controller: _reasonController,
            maxLines: 3,
            label: l10n.payrollReason,
            hintText: l10n.payrollReasonHint,
          ),
          const SizedBox(height: 20),
          BauhausActionButton(
            text: l10n.payrollPreviewButton,
            icon: Icons.visibility_rounded,
            isOutlined: true,
            isFullWidth: true,
            isLoading: state.previewLoading,
            onPressed: _preview,
          ),
          if (state.previewRows.isNotEmpty) ...[
            const SizedBox(height: 16),
            BauhausSectionHeader(
              title:
                  '${l10n.payrollAffectedPreview} (${state.previewRows.length})',
            ),
            const SizedBox(height: 8),
            BauhausCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: state.previewRows
                    .map(
                      (row) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                // Name (first + last) only — never id/email.
                                '${row.employeeName ?? l10n.payrollEmployeeFallback}'
                                '${row.payPoint != null ? '  •  ${row.payPoint}' : ''}',
                                style: BauhausDesign.getTextTheme(context)
                                    .bodySmall
                                    ?.copyWith(color: cs.onSurfaceVariant),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (row.currentBaseRate != null &&
                                row.projectedBaseRate != null)
                              Text(
                                '\$${row.currentBaseRate!.toStringAsFixed(2)} → '
                                '\$${row.projectedBaseRate!.toStringAsFixed(2)}',
                                style: BauhausDesign.neoMonoStyle(
                                  context,
                                  color: cs.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: BauhausActionButton(
                  text: l10n.payrollCreateDraft,
                  isOutlined: true,
                  onPressed: state.isMutating ? null : _createDraftOnly,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: BauhausActionButton(
                  text: l10n.payrollCreateAndApply,
                  variant: BauhausActionVariant.primary,
                  isLoading: state.isMutating,
                  onPressed: state.isMutating ? null : _createAndApply,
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
      style: BauhausDesign.neoMonoStyle(
        context,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.9,
      ),
    ),
  );
}
