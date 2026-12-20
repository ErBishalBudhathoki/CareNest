import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/scheduling/models/auto_schedule_models.dart';
import 'package:carenest/app/features/scheduling/viewmodels/auto_schedule_viewmodel.dart';
import 'package:carenest/app/features/schedule/views/schedule_dashboard_screen.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:google_fonts/google_fonts.dart';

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

  DateTime get _endDate =>
      _startDate.add(Duration(days: _weeks * 7 - 1));

  String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? BauhausDesign.error : BauhausDesign.success,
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard draft?'),
        content: const Text(
          'The draft schedule will be discarded. Nothing is written to the live schedule.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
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

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => _SlotSheet(
        slot: slot,
        canEdit: draft.isEditable && !slot.isApproved,
        loadCandidates: () => ref
            .read(autoScheduleViewModelProvider.notifier)
            .loadCandidates(slot.slotId),
        onAssign: (email) async {
          final error = await ref
              .read(autoScheduleViewModelProvider.notifier)
              .updateSlot(slot.slotId, email);
          if (sheetContext.mounted) Navigator.pop(sheetContext);
          if (error != null) {
            _snack(error, isError: true);
          } else {
            _snack(email == null ? 'Slot skipped' : 'Assigned $email');
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(autoScheduleViewModelProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        foregroundColor: colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        backgroundColor: BauhausDesign.primary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: true,
        shape: Border(bottom: BorderSide(color: colorScheme.onSurface, width: 2)),
        title: Text(
          'SMART SCHEDULING',
          style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: state.draft != null
          ? _buildDraftView(context, state)
          : _buildGeneratorView(context, state),
    );
  }

  Widget _buildGeneratorView(BuildContext context, AutoScheduleState state) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.all(BauhausDesign.space5),
      children: [
        Text(
          'Auto-schedule clients expecting service',
          style: BauhausDesign.getTextTheme(context).headlineMedium,
        ),
        const SizedBox(height: BauhausDesign.space2),
        Text(
          'Reads active service expectations (normal and SIL), checks employee '
          'availability, leave, existing shifts and weekly hours, then proposes '
          'a draft schedule you can review and approve.',
          style: BauhausDesign.getTextTheme(context).bodyMedium,
        ),
        const SizedBox(height: BauhausDesign.space5),

        BauhausCard(
          padding: const EdgeInsets.all(BauhausDesign.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PLANNING WINDOW',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: BauhausDesign.space3),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickStartDate,
                      icon: const Icon(Icons.calendar_month_rounded, size: 18),
                      label: Text(
                        'Start: ${_iso(_startDate)}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: BauhausDesign.space2),
                  Text(
                    'to ${_iso(_endDate)}',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space3),
              Wrap(
                spacing: BauhausDesign.space2,
                children: [
                  for (final w in [1, 2, 3, 4])
                    BauhausChip(
                      label: '$w week${w == 1 ? '' : 's'}',
                      isSelected: _weeks == w,
                      onTap: () => setState(() => _weeks = w),
                    ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space3),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _includeNonSil,
                onChanged: (v) => setState(() => _includeNonSil = v ?? true),
                title: const Text('Core supports (normal clients)'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _includeSil,
                onChanged: (v) => setState(() => _includeSil = v ?? true),
                title: const Text('SIL shifts (active Rosters of Care)'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
        ),

        const SizedBox(height: BauhausDesign.space4),

        Row(
          children: [
            Expanded(
              child: BauhausActionButton(
                text: 'CHECK DEMAND',
                icon: Icons.fact_check_outlined,
                variant: BauhausActionVariant.ghost,
                isOutlined: true,
                isLoading: state.isLoading,
                onPressed: state.isLoading ? null : _previewDemand,
              ),
            ),
            const SizedBox(width: BauhausDesign.space3),
            Expanded(
              child: BauhausActionButton(
                text: 'GENERATE DRAFT',
                icon: Icons.auto_awesome,
                isLoading: state.isGenerating,
                onPressed: state.isGenerating ? null : _generateDraft,
              ),
            ),
          ],
        ),

        if (state.error != null) ...[
          const SizedBox(height: BauhausDesign.space4),
          _errorBanner(context, state.error!),
        ],

        if (state.demand != null) ...[
          const SizedBox(height: BauhausDesign.space5),
          BauhausSectionHeader(title: 'Demand preview'),
          const SizedBox(height: BauhausDesign.space3),
          BauhausCard(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: Row(
              children: [
                Expanded(
                  child: _stat(context, 'Required slots', '${state.demand!.total}'),
                ),
                Expanded(
                  child: _stat(context, 'Gaps', '${state.demand!.gaps}'),
                ),
                Expanded(
                  child: _stat(context, 'Already covered', '${state.demand!.covered}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            state.demand!.gaps == 0
                ? 'Nothing to schedule in this window — all expected services are already covered.'
                : '${state.demand!.gaps} slot(s) need an employee. Generate a draft to auto-assign them.',
            style: BauhausDesign.getTextTheme(context).bodyMedium,
          ),
        ],

        if (state.recentDrafts.isNotEmpty) ...[
          const SizedBox(height: BauhausDesign.space6),
          BauhausSectionHeader(title: 'Recent drafts'),
          const SizedBox(height: BauhausDesign.space3),
          for (final draft in state.recentDrafts) ...[
            _recentDraftCard(context, draft),
            const SizedBox(height: BauhausDesign.space3),
          ],
        ],
        const SizedBox(height: BauhausDesign.space8),
      ],
    );
  }

  Widget _recentDraftCard(BuildContext context, AutoScheduleDraftModel draft) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = switch (draft.status) {
      'approved' => BauhausDesign.success,
      'partially_approved' => BauhausDesign.warning,
      'discarded' => BauhausDesign.error,
      _ => BauhausDesign.info,
    };
    return InkWell(
      onTap: () => ref
          .read(autoScheduleViewModelProvider.notifier)
          .openDraft(draft.id),
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space3),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border.all(color: colorScheme.outline, width: 2),
          boxShadow: const [BauhausDesign.shadowHardSm],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draft.periodLabel,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${draft.filledSlots} assigned · ${draft.unfilledSlots} unfilled · ${draft.approvedSlots} approved',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: statusColor,
                border: Border.all(color: colorScheme.outline, width: 1),
              ),
              child: Text(
                draft.status.replaceAll('_', ' ').toUpperCase(),
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: BauhausDesign.readableOnColor(statusColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDraftView(BuildContext context, AutoScheduleState state) {
    final draft = state.draft!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final proposedSlots = draft.slots.where((s) => s.isProposed).toList();
    final selectedProposed = proposedSlots
        .where((s) => _selectedSlotIds.contains(s.slotId))
        .toList();

    // Group slots by date.
    final byDate = <String, List<AutoScheduleSlot>>{};
    for (final slot in draft.slots) {
      byDate.putIfAbsent(slot.date, () => []).add(slot);
    }
    final dates = byDate.keys.toList()..sort();

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(BauhausDesign.space5),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      draft.periodLabel,
                      style: BauhausDesign.getTextTheme(context).headlineMedium,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: draft.status == 'approved'
                          ? BauhausDesign.success
                          : draft.status == 'discarded'
                          ? BauhausDesign.error
                          : BauhausDesign.info,
                      border: Border.all(color: colorScheme.outline, width: 1),
                    ),
                    child: Text(
                      draft.status.replaceAll('_', ' ').toUpperCase(),
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: BauhausDesign.readableOnColor(
                          draft.status == 'approved'
                              ? BauhausDesign.success
                              : draft.status == 'discarded'
                              ? BauhausDesign.error
                              : BauhausDesign.info,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausCard(
                padding: const EdgeInsets.all(BauhausDesign.space4),
                child: Row(
                  children: [
                    Expanded(child: _stat(context, 'Total', '${draft.totalSlots}')),
                    Expanded(child: _stat(context, 'Assigned', '${draft.filledSlots}')),
                    Expanded(child: _stat(context, 'Unfilled', '${draft.unfilledSlots}')),
                    Expanded(child: _stat(context, 'Approved', '${draft.approvedSlots}')),
                  ],
                ),
              ),
              if (state.approvalResult != null) ...[
                const SizedBox(height: BauhausDesign.space3),
                _approvalResultBanner(context, state.approvalResult!),
              ],
              if (state.error != null) ...[
                const SizedBox(height: BauhausDesign.space3),
                _errorBanner(context, state.error!),
              ],
              if (draft.slots.isEmpty) ...[
                const SizedBox(height: BauhausDesign.space6),
                const BauhausEmptyState(
                  title: 'No slots in this window',
                  message:
                      'No active service expectations produced a gap for this period.',
                  icon: Icons.event_available_rounded,
                ),
              ],
              for (final date in dates) ...[
                const SizedBox(height: BauhausDesign.space5),
                BauhausSectionHeader(title: date),
                const SizedBox(height: BauhausDesign.space2),
                for (final slot in byDate[date]!) ...[
                  _slotCard(context, slot, draft.isEditable),
                  const SizedBox(height: BauhausDesign.space2),
                ],
              ],
              const SizedBox(height: BauhausDesign.space8),
            ],
          ),
        ),
        if (draft.isEditable)
          Container(
            padding: const EdgeInsets.fromLTRB(
              BauhausDesign.space4,
              BauhausDesign.space3,
              BauhausDesign.space4,
              BauhausDesign.space4,
            ),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(top: BorderSide(color: colorScheme.outline, width: 2)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selectedProposed.isNotEmpty) ...[
                  SizedBox(
                    width: double.infinity,
                    child: BauhausActionButton(
                      text: 'APPROVE SELECTED (${selectedProposed.length})',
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
                  ),
                  const SizedBox(height: BauhausDesign.space2),
                ],
                Row(
                  children: [
                    Expanded(
                      child: BauhausActionButton(
                        text: 'APPROVE ALL (${proposedSlots.length})',
                        icon: Icons.done_all,
                        isLoading: state.isApproving,
                        onPressed: state.isApproving || proposedSlots.isEmpty
                            ? null
                            : () => _approve(),
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space3),
                    Expanded(
                      child: BauhausActionButton(
                        text: 'DISCARD',
                        icon: Icons.close,
                        variant: BauhausActionVariant.ghost,
                        isOutlined: true,
                        onPressed: state.isApproving ? null : _discard,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BauhausDesign.space2),
                TextButton(
                  onPressed: state.isApproving
                      ? null
                      : () => ref
                            .read(autoScheduleViewModelProvider.notifier)
                            .closeDraft(),
                  child: const Text('BACK TO GENERATOR'),
                ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: Row(
              children: [
                Expanded(
                  child: BauhausActionButton(
                    text: 'OPEN SCHEDULE',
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
                const SizedBox(width: BauhausDesign.space3),
                Expanded(
                  child: BauhausActionButton(
                    text: 'NEW DRAFT',
                    icon: Icons.auto_awesome,
                    variant: BauhausActionVariant.ghost,
                    isOutlined: true,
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

  Widget _slotCard(
    BuildContext context,
    AutoScheduleSlot slot,
    bool editable,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = _selectedSlotIds.contains(slot.slotId);
    final statusColor = slot.isApproved
        ? BauhausDesign.success
        : slot.isProposed
        ? BauhausDesign.info
        : slot.isSkipped
        ? colorScheme.onSurfaceVariant
        : BauhausDesign.warning;

    return InkWell(
      onTap: () => _openSlotSheet(slot),
      child: Container(
        padding: const EdgeInsets.all(BauhausDesign.space3),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border.all(color: colorScheme.outline, width: 2),
          boxShadow: const [BauhausDesign.shadowHardSm],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (editable && slot.isProposed)
              BauhausCheckbox(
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${slot.startTime} – ${slot.endTime}',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: slot.isSil
                              ? BauhausDesign.secondary
                              : BauhausDesign.primary,
                          border: Border.all(color: colorScheme.outline, width: 1),
                        ),
                        child: Text(
                          slot.isSil ? 'SIL' : 'CORE',
                          style: GoogleFonts.inter(
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            color: BauhausDesign.readableOnColor(
                              slot.isSil
                                  ? BauhausDesign.secondary
                                  : BauhausDesign.primary,
                            ),
                          ),
                        ),
                      ),
                      if (slot.highIntensity) ...[
                        const SizedBox(width: 4),
                        Text(
                          'HIGH INTENSITY',
                          style: GoogleFonts.inter(
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            color: BauhausDesign.error,
                          ),
                        ),
                      ],
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: statusColor,
                          border: Border.all(color: colorScheme.outline, width: 1),
                        ),
                        child: Text(
                          slot.status.toUpperCase(),
                          style: GoogleFonts.inter(
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            color: BauhausDesign.readableOnColor(statusColor),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    slot.clientName.isNotEmpty ? slot.clientName : slot.clientEmail,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    slot.supportLabel,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (slot.isProposed && slot.employeeEmail != null) ...[
                    Row(
                      children: [
                        Icon(Icons.person_rounded, size: 14, color: colorScheme.onSurface),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            slot.employeeName ?? slot.employeeEmail!,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (slot.score != null)
                          Text(
                            '${slot.score!.toStringAsFixed(0)}% match',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: BauhausDesign.success,
                            ),
                          ),
                      ],
                    ),
                    if (slot.factors.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        slot.factors
                            .where((f) => f.score >= 60)
                            .map((f) => f.name)
                            .take(3)
                            .join(' · '),
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ] else if (slot.isApproved) ...[
                    Text(
                      'Assigned to ${slot.employeeName ?? slot.employeeEmail ?? 'employee'}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ] else ...[
                    Text(
                      slot.isSkipped
                          ? 'Skipped${slot.skipReason.isNotEmpty ? ' — ${slot.skipReason}' : ''}'
                          : 'Unfilled${slot.skipReason.isNotEmpty ? ' — ${slot.skipReason}' : ''}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: BauhausDesign.error,
                      ),
                    ),
                  ],
                  if (slot.warnings.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      slot.warnings.join(' · '),
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: BauhausDesign.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: colorScheme.onSurface),
          ],
        ),
      ),
    );
  }

  Widget _approvalResultBanner(BuildContext context, ApprovalResult result) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasFailures = result.failures.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: (hasFailures ? BauhausDesign.warning : BauhausDesign.success)
            .withValues(alpha: 0.18),
        border: Border.all(color: colorScheme.outline, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Approved ${result.approvedCount} shift(s)',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: colorScheme.onSurface,
            ),
          ),
          for (final failure in result.failures)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${failure.employeeEmail}: ${failure.reasons.join(', ')}',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _errorBanner(BuildContext context, String message) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: BauhausDesign.error.withValues(alpha: 0.15),
        border: Border.all(color: Theme.of(context).colorScheme.outline, width: 1.5),
      ),
      child: Text(
        message,
        style: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String value) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.inter(
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.oswald(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}

class _SlotSheet extends StatefulWidget {
  final AutoScheduleSlot slot;
  final bool canEdit;
  final Future<SlotCandidatesResult> Function() loadCandidates;
  final Future<void> Function(String? employeeEmail) onAssign;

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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final slot = widget.slot;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: BauhausDesign.space4,
          right: BauhausDesign.space4,
          top: BauhausDesign.space4,
          bottom: MediaQuery.of(context).viewInsets.bottom + BauhausDesign.space4,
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
                '${slot.date} · ${slot.startTime} – ${slot.endTime}',
                style: BauhausDesign.getTextTheme(context).headlineMedium,
              ),
              const SizedBox(height: 2),
              Text(
                '${slot.clientName} · ${slot.supportLabel}',
                style: BauhausDesign.getTextTheme(context).bodyMedium,
              ),
              const SizedBox(height: BauhausDesign.space3),
              if (widget.canEdit) ...[
                Row(
                  children: [
                    Expanded(
                      child: BauhausActionButton(
                        text: 'SKIP SLOT',
                        icon: Icons.block,
                        variant: BauhausActionVariant.ghost,
                        isOutlined: true,
                        onPressed: () => widget.onAssign(null),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BauhausDesign.space3),
              ],
              Text(
                'CANDIDATES',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: BauhausDesign.space2),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(BauhausDesign.space5),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: BauhausDesign.space3),
                  child: Text(
                    'Could not load candidates: $_error',
                    style: TextStyle(color: colorScheme.onSurface),
                  ),
                )
              else ...[
                if ((_result?.candidates ?? []).isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: BauhausDesign.space3),
                    child: Text(
                      _result?.rejectionSummary.isNotEmpty == true
                          ? 'No eligible employee: ${_result!.rejectionSummary}'
                          : 'No eligible employee available for this slot.',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: BauhausDesign.error,
                      ),
                    ),
                  ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final c in _result?.candidates ?? [])
                        Padding(
                          padding: const EdgeInsets.only(bottom: BauhausDesign.space2),
                          child: InkWell(
                            onTap: widget.canEdit
                                ? () => widget.onAssign(c.employeeEmail)
                                : null,
                            child: Container(
                              padding: const EdgeInsets.all(BauhausDesign.space3),
                              decoration: BoxDecoration(
                                color: colorScheme.surface,
                                border: Border.all(color: colorScheme.outline, width: 2),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c.employeeName,
                                          style: GoogleFonts.inter(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                        Text(
                                          c.employeeEmail,
                                          style: GoogleFonts.inter(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          c.factors
                                              .map((f) => '${f.name}: ${f.detail}')
                                              .join(' · '),
                                          style: GoogleFonts.inter(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${c.score.toStringAsFixed(0)}%',
                                    style: GoogleFonts.oswald(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: BauhausDesign.success,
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
