import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/schedule/views/schedule_dashboard_screen.dart';
import 'package:carenest/app/features/scheduling/models/auto_schedule_models.dart';
import 'package:carenest/app/features/scheduling/viewmodels/auto_schedule_viewmodel.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Smart Scheduling: generates a draft schedule from clients' service
/// expectations (normal + SIL) and employee availability, for admin review
/// and approval.
class AutoScheduleDashboard extends ConsumerStatefulWidget {
  final String? organizationId;

  const AutoScheduleDashboard({super.key, this.organizationId});

  @override
  ConsumerState<AutoScheduleDashboard> createState() =>
      _AutoScheduleDashboardState();
}

class _AutoScheduleDashboardState extends ConsumerState<AutoScheduleDashboard> {
  late DateTime _startDate;
  int _weeks = 2;
  bool _includeSil = true;
  bool _includeNonSil = true;
  final Set<String> _selectedSlotIds = <String>{};

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _startDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(autoScheduleViewModelProvider.notifier).loadRecentDrafts();
    });
  }

  DateTime get _endDate => _startDate.add(Duration(days: _weeks * 7 - 1));

  String _periodDisplay() {
    final s = DateFormat('dd MMM').format(_startDate).toUpperCase();
    final e = DateFormat('dd MMM yyyy').format(_endDate).toUpperCase();
    return '$s – $e';
  }

  String _safePersonName(String? raw, String fallback) {
    final clean = raw?.trim() ?? '';
    if (clean.isNotEmpty && !clean.contains('@')) return clean;
    return fallback;
  }

  Future<void> _pickStartDate() async {
    final picked = await showBauhausDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _startDate = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  void _shiftStartDays(int delta) {
    final candidate = _startDate.add(Duration(days: delta));
    final earliest = DateTime.now().subtract(const Duration(days: 1));
    if (candidate.isBefore(
      DateTime(earliest.year, earliest.month, earliest.day),
    )) {
      return;
    }
    setState(() => _startDate = candidate);
  }

  Future<void> _previewDemand() async {
    await ref
        .read(autoScheduleViewModelProvider.notifier)
        .previewDemand(
          from: _startDate,
          to: _endDate,
          includeSil: _includeSil,
          includeNonSil: _includeNonSil,
        );
  }

  Future<void> _generateDraft() async {
    final draft = await ref
        .read(autoScheduleViewModelProvider.notifier)
        .generateDraft(
          from: _startDate,
          to: _endDate,
          includeSil: _includeSil,
          includeNonSil: _includeNonSil,
        );
    if (!mounted) return;
    if (draft != null) {
      setState(() => _selectedSlotIds.clear());
    } else {
      final error = ref.read(autoScheduleViewModelProvider).error;
      _snack(error ?? 'Could not generate draft', isError: true);
    }
  }

  void _snack(String message, {bool isError = false}) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final bg = isError ? t.error : t.lime;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(
            size: 12,
            weight: FontWeight.w700,
            color: terminalInkOn(bg),
          ),
        ),
        backgroundColor: bg,
      ),
    );
  }

  Future<void> _approve({List<String>? slotIds}) async {
    final result = await ref
        .read(autoScheduleViewModelProvider.notifier)
        .approve(slotIds: slotIds);
    if (!mounted) return;
    if (result == null) {
      final error = ref.read(autoScheduleViewModelProvider).error;
      _snack(error ?? 'Could not approve draft', isError: true);
      return;
    }
    setState(() => _selectedSlotIds.clear());
    if (result.failures.isEmpty) {
      _snack('Approved ${result.approvedCount} shift(s) — they are now live');
    } else {
      _snack(
        'Approved ${result.approvedCount}, ${result.failures.length} could not be approved',
        isError: true,
      );
    }
  }

  Future<void> _discard() async {
    final t = TerminalTheme.forContext(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: t.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: t.error, width: 1.5),
        ),
        title: Text(
          'DISCARD DRAFT?',
          style: t.display(size: 17, weight: FontWeight.w800),
        ),
        content: Text(
          'The draft schedule will be discarded. Nothing is written to the live schedule.',
          style: t.mono(size: 11.5, weight: FontWeight.w500, color: t.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('DISCARD'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final error = await ref
        .read(autoScheduleViewModelProvider.notifier)
        .discard();
    if (!mounted) return;
    if (error != null) {
      _snack(error, isError: true);
    } else {
      setState(() => _selectedSlotIds.clear());
      _snack('Draft discarded');
    }
  }

  Future<void> _openSlotSheet(AutoScheduleSlot slot) async {
    final state = ref.read(autoScheduleViewModelProvider);
    final draft = state.draft;
    if (draft == null) return;
    final t = TerminalTheme.forContext(context);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) => _SlotSheet(
        slot: slot,
        canEdit: draft.isEditable && !slot.isApproved,
        loadCandidates: () => ref
            .read(autoScheduleViewModelProvider.notifier)
            .loadCandidates(slot.slotId),
        onAssign: (email, employeeName) async {
          final error = await ref
              .read(autoScheduleViewModelProvider.notifier)
              .updateSlot(slot.slotId, email);
          if (sheetContext.mounted) Navigator.pop(sheetContext);
          if (error != null) {
            _snack(error, isError: true);
          } else {
            _snack(
              email == null
                  ? 'Slot skipped'
                  : 'Assigned ${_safePersonName(employeeName, 'Employee')}',
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(autoScheduleViewModelProvider);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'SMART SCHEDULING',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 7, height: 7, color: t.onPrimary),
                  const SizedBox(width: 5),
                  Text(
                    'SYS:ON',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: t.onPrimary,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: state.draft != null
          ? _buildDraftView(context, state)
          : _buildGeneratorView(context, state),
    );
  }

  Widget _buildGeneratorView(BuildContext context, AutoScheduleState state) {
    final t = TerminalTheme.forContext(context);
    final activeRules = (_includeSil ? 1 : 0) + (_includeNonSil ? 1 : 0);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            children: [
              // DRAFT PERIOD panel
              TerminalPanel(
                color: t.card,
                borderColor: t.line,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: _pickStartDate,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'DRAFT PERIOD',
                                  style: t.mono(
                                    size: 10,
                                    weight: FontWeight.w700,
                                    color: t.muted,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _periodDisplay(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t
                                      .display(
                                        size: 16,
                                        weight: FontWeight.w800,
                                        color: t.text,
                                      )
                                      .copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _shiftStartDays(-7),
                          child: Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: t.bg,
                              border: Border.all(color: t.line, width: 1.5),
                            ),
                            child: Icon(
                              Icons.chevron_left,
                              color: t.text,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: () => _shiftStartDays(7),
                          child: Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: t.bg,
                              border: Border.all(color: t.line, width: 1.5),
                            ),
                            child: Icon(
                              Icons.chevron_right,
                              color: t.text,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final w in [1, 2, 3, 4]) ...[
                          if (w > 1) const SizedBox(width: 6),
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(() => _weeks = w),
                              child: Container(
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _weeks == w ? t.lime : t.bg,
                                  border: Border.all(
                                    color: _weeks == w ? t.lime : t.line,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  '${w}W',
                                  style: t.mono(
                                    size: 10.5,
                                    weight: FontWeight.w800,
                                    color: _weeks == w ? t.onPrimary : t.muted,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // KPI telemetry strip
              Row(
                children: [
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'DEMAND',
                      value: state.demand != null
                          ? '${state.demand!.total}'
                          : '--',
                      accent: t.line,
                      valueColor: t.text,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'COVERED',
                      value: state.demand != null
                          ? '${state.demand!.covered}'
                          : '--',
                      accent: t.lime,
                      valueColor: t.lime,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'GAPS',
                      value: state.demand != null
                          ? '${state.demand!.gaps}'
                          : '--',
                      accent: t.orange,
                      valueColor: t.orange,
                    ),
                  ),
                ],
              ),
              if (state.demand != null) ...[
                const SizedBox(height: 8),
                TerminalNoticeBanner(
                  isError: false,
                  label: state.demand!.gaps == 0 ? 'READY' : 'GAPS',
                  message: state.demand!.gaps == 0
                      ? 'Nothing to schedule in this window — all expected services are already covered.'
                      : '${state.demand!.gaps} slot(s) need an employee. Generate a draft to auto-assign them.',
                ),
              ],
              const SizedBox(height: 16),
              // SCHEDULING RULES
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'SCHEDULING RULES',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: t.muted,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                  Text(
                    '$activeRules/2 ACTIVE',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Column(
                  children: [
                    _buildRuleRow(
                      t,
                      label: 'INCLUDE SIL ROSTERS',
                      subtitle: 'Active Rosters of Care shifts',
                      value: _includeSil,
                      onChanged: (v) => setState(() => _includeSil = v),
                    ),
                    Divider(color: t.line, height: 1, thickness: 1),
                    _buildRuleRow(
                      t,
                      label: 'INCLUDE CORE SUPPORTS',
                      subtitle: 'Standard participant service expectations',
                      value: _includeNonSil,
                      onChanged: (v) => setState(() => _includeNonSil = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TerminalActionButton(
                label: 'CHECK DEMAND',
                icon: Icons.fact_check_outlined,
                outlined: true,
                borderColor: t.line,
                foreground: t.text,
                isLoading: state.isLoading,
                onPressed: state.isLoading ? null : _previewDemand,
              ),
              if (state.error != null) ...[
                const SizedBox(height: 12),
                TerminalNoticeBanner(isError: true, message: state.error!),
              ],
              if (state.recentDrafts.isNotEmpty) ...[
                const SizedBox(height: 18),
                TerminalSectionBar(
                  title: 'RECENT DRAFTS',
                  trailing: '${state.recentDrafts.length} SAVED',
                  accent: t.cobalt,
                ),
                const SizedBox(height: 10),
                for (final draft in state.recentDrafts) ...[
                  _recentDraftCard(context, draft),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          ),
        ),
        TerminalBottomActionBar(
          child: TerminalActionButton(
            label: 'GENERATE DRAFT →',
            isLoading: state.isGenerating,
            background: t.lime,
            foreground: t.onPrimary,
            height: 50,
            onPressed: state.isGenerating ? null : _generateDraft,
          ),
        ),
      ],
    );
  }

  Widget _buildRuleRow(
    TerminalThemeContext t, {
    required String label,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w500,
                      color: t.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IgnorePointer(
              child: BauhausSwitch(
                value: value,
                onChanged: onChanged,
                variant: BauhausSwitchVariant.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentDraftCard(BuildContext context, AutoScheduleDraftModel draft) {
    final t = TerminalTheme.forContext(context);
    final statusColor = switch (draft.status) {
      'approved' => t.lime,
      'partially_approved' => t.orange,
      'discarded' => t.error,
      _ => t.cobalt,
    };
    return InkWell(
      onTap: () =>
          ref.read(autoScheduleViewModelProvider.notifier).openDraft(draft.id),
      child: TerminalPanel(
        color: t.card,
        borderColor: t.line,
        stripeColor: statusColor,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draft.periodLabel,
                    style: t
                        .mono(
                          size: 12.5,
                          weight: FontWeight.w800,
                          color: t.text,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${draft.filledSlots} ASSIGNED · ${draft.unfilledSlots} UNFILLED · ${draft.approvedSlots} APPROVED',
                    style: t
                        .mono(
                          size: 9.5,
                          weight: FontWeight.w600,
                          color: t.muted,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TerminalStatusChip(
              label: draft.status.replaceAll('_', ' '),
              color: statusColor,
              filled: true,
              fontSize: 9,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDraftView(BuildContext context, AutoScheduleState state) {
    final t = TerminalTheme.forContext(context);
    final draft = state.draft!;

    final proposedSlots = draft.slots.where((s) => s.isProposed).toList();
    final selectedProposed = proposedSlots
        .where((s) => _selectedSlotIds.contains(s.slotId))
        .toList();

    final byDate = <String, List<AutoScheduleSlot>>{};
    for (final slot in draft.slots) {
      byDate.putIfAbsent(slot.date, () => []).add(slot);
    }
    final dates = byDate.keys.toList()..sort();

    final statusColor = draft.status == 'approved'
        ? t.lime
        : draft.status == 'discarded'
        ? t.error
        : t.cobalt;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            children: [
              TerminalPanel(
                color: t.card,
                borderColor: t.line,
                stripeColor: statusColor,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ACTIVE DRAFT PERIOD',
                            style: t.mono(
                              size: 9.5,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            draft.periodLabel,
                            style: t
                                .display(size: 16, weight: FontWeight.w800)
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                    ),
                    TerminalStatusChip(
                      label: draft.status.replaceAll('_', ' '),
                      color: statusColor,
                      filled: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'TOTAL',
                      value: '${draft.totalSlots}',
                      accent: t.line,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'ASSIGNED',
                      value: '${draft.filledSlots}',
                      accent: t.lime,
                      valueColor: t.lime,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'UNFILLED',
                      value: '${draft.unfilledSlots}',
                      accent: t.orange,
                      valueColor: t.orange,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'APPROVED',
                      value: '${draft.approvedSlots}',
                      accent: t.cobalt,
                      valueColor: t.cobalt,
                    ),
                  ),
                ],
              ),
              if (state.approvalResult != null) ...[
                const SizedBox(height: 10),
                _approvalResultBanner(context, state.approvalResult!),
              ],
              if (state.error != null) ...[
                const SizedBox(height: 10),
                TerminalNoticeBanner(isError: true, message: state.error!),
              ],
              if (draft.slots.isEmpty) ...[
                const SizedBox(height: 18),
                TerminalPanel(
                  borderColor: t.line,
                  stripeColor: t.lime,
                  child: Column(
                    children: [
                      Icon(Icons.event_available_rounded, color: t.lime),
                      const SizedBox(height: 8),
                      Text(
                        'NO SLOTS IN THIS WINDOW',
                        style: t.display(size: 14, weight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'No active service expectations produced a gap for this period.',
                        textAlign: TextAlign.center,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              for (final date in dates) ...[
                const SizedBox(height: 16),
                TerminalSectionBar(
                  title: date,
                  trailing:
                      '${byDate[date]!.length} MATCH${byDate[date]!.length == 1 ? '' : 'ES'}',
                  accent: t.lime,
                ),
                const SizedBox(height: 8),
                for (final slot in byDate[date]!) ...[
                  _slotCard(context, slot, draft.isEditable),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          ),
        ),
        if (draft.isEditable)
          TerminalBottomActionBar(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selectedProposed.isNotEmpty) ...[
                  TerminalActionButton(
                    label: 'APPROVE SELECTED (${selectedProposed.length})',
                    icon: Icons.check_circle_outline,
                    isLoading: state.isApproving,
                    onPressed: state.isApproving
                        ? null
                        : () => _approve(
                            slotIds: selectedProposed
                                .map((s) => s.slotId)
                                .toList(),
                          ),
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TerminalActionButton(
                        label: 'APPROVE ALL (${proposedSlots.length})',
                        icon: Icons.done_all,
                        isLoading: state.isApproving,
                        onPressed: state.isApproving || proposedSlots.isEmpty
                            ? null
                            : () => _approve(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalActionButton(
                        label: 'DISCARD',
                        outlined: true,
                        borderColor: t.error,
                        foreground: t.error,
                        onPressed: state.isApproving ? null : _discard,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: state.isApproving
                      ? null
                      : () => ref
                            .read(autoScheduleViewModelProvider.notifier)
                            .closeDraft(),
                  child: Text(
                    'BACK TO GENERATOR',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.muted,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          TerminalBottomActionBar(
            child: Row(
              children: [
                Expanded(
                  child: TerminalActionButton(
                    label: 'OPEN SCHEDULE',
                    icon: Icons.calendar_month_rounded,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ScheduleDashboardScreen(
                            organizationId: widget.organizationId ?? '',
                            userEmail: '',
                            isAdmin: true,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalActionButton(
                    label: 'NEW DRAFT',
                    outlined: true,
                    onPressed: () => ref
                        .read(autoScheduleViewModelProvider.notifier)
                        .closeDraft(),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _slotCard(BuildContext context, AutoScheduleSlot slot, bool editable) {
    final t = TerminalTheme.forContext(context);
    final selected = _selectedSlotIds.contains(slot.slotId);
    final score = slot.score ?? 0;
    final matchColor = score >= 90 ? t.lime : t.cobalt;
    final clientLabel = _safePersonName(slot.clientName, 'Participant');
    final workerLabel = _safePersonName(slot.employeeName, 'Employee');
    final statusColor = slot.isApproved
        ? t.lime
        : slot.isProposed
        ? matchColor
        : slot.isSkipped
        ? t.muted
        : t.orange;

    return InkWell(
      onTap: () => _openSlotSheet(slot),
      child: TerminalPanel(
        color: t.card,
        borderColor: selected ? t.lime : t.line,
        borderWidth: selected ? 1.5 : 1,
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (editable && slot.isProposed) ...[
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: selected,
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _selectedSlotIds.add(slot.slotId);
                      } else {
                        _selectedSlotIds.remove(slot.slotId);
                      }
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: RichText(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            text: clientLabel,
                            style: t.display(
                              size: 14.5,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                            children: [
                              TextSpan(
                                text: ' (Client)',
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w500,
                                  color: t.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TerminalStatusChip(
                        label: slot.isProposed && slot.score != null
                            ? '${slot.score!.toStringAsFixed(0)}% MATCH'
                            : slot.status.toUpperCase(),
                        color: statusColor,
                        filled: slot.isApproved,
                        fontSize: 9.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  if (slot.isProposed || slot.isApproved)
                    Row(
                      children: [
                        Text(
                          '→ ',
                          style: t.mono(
                            size: 11.5,
                            weight: FontWeight.w800,
                            color: matchColor,
                          ),
                        ),
                        Expanded(
                          child: RichText(
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            text: TextSpan(
                              text: workerLabel,
                              style: t.mono(
                                size: 11.5,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                              children: [
                                TextSpan(
                                  text: ' (Support Worker)',
                                  style: t.mono(
                                    size: 10,
                                    weight: FontWeight.w500,
                                    color: t.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      slot.isSkipped
                          ? 'SKIPPED${slot.skipReason.isNotEmpty ? ' — ${slot.skipReason}' : ''}'
                          : 'UNFILLED${slot.skipReason.isNotEmpty ? ' — ${slot.skipReason}' : ''}',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.error,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${slot.date} • ${slot.startTime}–${slot.endTime}',
                        style: t
                            .mono(
                              size: 10.5,
                              weight: FontWeight.w600,
                              color: t.muted,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                      TerminalStatusChip(
                        label: slot.isSil ? 'SIL' : 'CORE',
                        color: slot.isSil ? t.cobalt : t.lime,
                        fontSize: 8.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                      ),
                      if (slot.highIntensity)
                        TerminalStatusChip(
                          label: 'HI',
                          color: t.error,
                          filled: true,
                          fontSize: 8.5,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                        ),
                    ],
                  ),
                  if (slot.isProposed && slot.score != null) ...[
                    const SizedBox(height: 8),
                    TerminalProgressBar(
                      value: (score / 100.0).clamp(0.0, 1.0),
                      color: matchColor,
                      height: 4,
                    ),
                  ],
                  if (slot.warnings.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      slot.warnings.join(' · '),
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, color: t.muted, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _approvalResultBanner(BuildContext context, ApprovalResult result) {
    final t = TerminalTheme.forContext(context);
    final hasFailures = result.failures.isNotEmpty;
    final accent = hasFailures ? t.orange : t.lime;
    return TerminalPanel(
      color: accent.withValues(alpha: t.isLight ? 0.1 : 0.12),
      borderColor: accent,
      stripeColor: accent,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'APPROVED ${result.approvedCount} SHIFT(S)',
            style: t.mono(size: 11.5, weight: FontWeight.w800, color: t.text),
          ),
          for (final failure in result.failures)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Slot issue: ${failure.reasons.join(', ')}',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w600,
                  color: t.text,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SlotSheet extends StatefulWidget {
  final AutoScheduleSlot slot;
  final bool canEdit;
  final Future<SlotCandidatesResult> Function() loadCandidates;
  final Future<void> Function(String? employeeEmail, String? employeeName)
  onAssign;

  const _SlotSheet({
    required this.slot,
    required this.canEdit,
    required this.loadCandidates,
    required this.onAssign,
  });

  @override
  State<_SlotSheet> createState() => _SlotSheetState();
}

class _SlotSheetState extends State<_SlotSheet> {
  bool _loading = true;
  String? _error;
  SlotCandidatesResult? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.loadCandidates();
      if (!mounted) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  String _safeName(String? name, String fallback) {
    final clean = name?.trim() ?? '';
    if (clean.isNotEmpty && !clean.contains('@')) return clean;
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final slot = widget.slot;
    final clientLabel = _safeName(slot.clientName, 'Participant');

    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          color: t.panel,
          border: Border(top: BorderSide(color: t.lime, width: 2)),
        ),
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${slot.date} • ${slot.startTime} – ${slot.endTime}',
                style: t
                    .display(size: 16, weight: FontWeight.w800)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                '$clientLabel · ${slot.supportLabel}',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w600,
                  color: t.muted,
                ),
              ),
              const SizedBox(height: 12),
              if (widget.canEdit) ...[
                TerminalActionButton(
                  label: 'SKIP SLOT',
                  icon: Icons.block,
                  outlined: true,
                  borderColor: t.error,
                  foreground: t.error,
                  onPressed: () => widget.onAssign(null, null),
                ),
                const SizedBox(height: 12),
              ],
              TerminalSectionBar(title: 'CANDIDATES', accent: t.lime),
              const SizedBox(height: 8),
              if (_loading)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: CircularProgressIndicator(color: t.lime),
                  ),
                )
              else if (_error != null)
                TerminalNoticeBanner(
                  isError: true,
                  message: 'Could not load candidates: $_error',
                )
              else ...[
                if ((_result?.candidates ?? []).isEmpty)
                  TerminalNoticeBanner(
                    isError: true,
                    message: _result?.rejectionSummary.isNotEmpty == true
                        ? 'No eligible employee: ${_result!.rejectionSummary}'
                        : 'No eligible employee available for this slot.',
                  ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final c in _result?.candidates ?? [])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            onTap: widget.canEdit
                                ? () => widget.onAssign(
                                    c.employeeEmail,
                                    c.employeeName,
                                  )
                                : null,
                            child: TerminalPanel(
                              color: t.card,
                              borderColor: t.line,
                              stripeColor: c.score >= 90 ? t.lime : t.cobalt,
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _safeName(c.employeeName, 'Employee'),
                                          style: t.display(
                                            size: 14,
                                            weight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          c.factors
                                              .map(
                                                (f) => '${f.name}: ${f.detail}',
                                              )
                                              .join(' · '),
                                          style: t.mono(
                                            size: 10,
                                            weight: FontWeight.w600,
                                            color: t.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${c.score.toStringAsFixed(0)}%',
                                    style: t
                                        .mono(
                                          size: 16,
                                          weight: FontWeight.w800,
                                          color: c.score >= 90
                                              ? t.lime
                                              : t.cobalt,
                                        )
                                        .copyWith(
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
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
            ],
          ),
        ),
      ),
    );
  }
}
