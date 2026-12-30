import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

import '../repositories/sil_repository.dart';

/// Bottom sheet for SIL resident absences (hospital, family leave, holidays,
/// transition). Styled in Dark Kinetic Terminal while preserving the strict
/// shape rules enforced by `design_shape_rules_test.dart`.
class SilAbsenceSheet extends ConsumerStatefulWidget {
  const SilAbsenceSheet({
    super.key,
    required this.occupancyId,
    required this.residentLabel,
  });

  final String occupancyId;
  final String residentLabel;

  @override
  ConsumerState<SilAbsenceSheet> createState() => _SilAbsenceSheetState();
}

class _AbsenceRow {
  const _AbsenceRow(this.raw);

  final Map<String, dynamic> raw;

  String get id => (raw['_id'] ?? raw['id'] ?? '').toString();
  DateTime? get startDate =>
      DateTime.tryParse(raw['startDate']?.toString() ?? '');
  DateTime? get endDate => DateTime.tryParse(raw['endDate']?.toString() ?? '');
  String get reason => (raw['reason'] ?? 'hospital').toString();
  String? get notes => raw['notes']?.toString();
  int get maxClaimableDays => (raw['maxClaimableDays'] as num?)?.toInt() ?? 28;
  int get claimedDays => (raw['claimedDays'] as num?)?.toInt() ?? 0;
  bool get isOngoing => endDate == null;
}

class _SilAbsenceSheetState extends ConsumerState<SilAbsenceSheet> {
  List<_AbsenceRow> _rows = const [];
  bool _loading = true;
  String? _error;

  SILRepository get _repo => ref.read(silRepositoryProvider);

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
      final rows = (await _repo.listSilAbsences(
        occupancyId: widget.occupancyId,
      )).map(_AbsenceRow.new).toList();
      if (!mounted) return;
      setState(() {
        _rows = rows;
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

  String _reasonLabel(AppLocalizations l10n, String reason) => switch (reason) {
    'hospital' => l10n.silAbsenceReasonHospital,
    'family_leave' => l10n.silAbsenceReasonFamilyLeave,
    'holiday' => l10n.silAbsenceReasonHoliday,
    'transition' => l10n.silAbsenceReasonTransition,
    _ => l10n.other,
  };

  IconData _reasonIcon(String reason) => switch (reason) {
    'hospital' => Icons.local_hospital_outlined,
    'family_leave' => Icons.family_restroom_outlined,
    'holiday' => Icons.beach_access_outlined,
    'transition' => Icons.home_work_outlined,
    _ => Icons.event_note_outlined,
  };

  Color _reasonAccent(TerminalThemeContext t, _AbsenceRow row) {
    if (row.isOngoing) return t.orange;
    return switch (row.reason) {
      'hospital' => t.orange,
      'family_leave' => t.cobalt,
      'holiday' => t.lime,
      'transition' => t.lime,
      _ => t.muted,
    };
  }

  String _fmtDate(DateTime? date) =>
      date == null ? '—' : DateFormat('d MMM yyyy').format(date.toLocal());

  Future<void> _recordAbsence() async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _RecordAbsenceDialog(),
    );
    if (result == null || !mounted) return;

    try {
      await _repo.recordSilAbsence(
        widget.occupancyId,
        startDate: result['startDate'] as DateTime,
        endDate: result['endDate'] as DateTime?,
        reason: result['reason'] as String?,
        notes: result['notes'] as String?,
        maxClaimableDays: result['maxClaimableDays'] as int?,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.silAbsenceRecorded)));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.silAbsenceSaveFailed(e.toString()))),
      );
    }
  }

  Future<void> _endAbsence(_AbsenceRow row) async {
    final l10n = AppLocalizations.of(context)!;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.event_busy_outlined,
        title: Text(l10n.silAbsenceEndConfirmTitle),
        content: Text(l10n.silAbsenceEndConfirmBody),
        actions: [
          BauhausActionButton(
            text: l10n.cancel,
            variant: BauhausActionVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          BauhausActionButton(
            text: l10n.silAbsenceEndAction,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      await _repo.endSilAbsence(
        widget.occupancyId,
        row.id,
        endDate: DateTime.now(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.silAbsenceEnded)));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.silAbsenceSaveFailed(e.toString()))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final ongoingCount = _rows.where((r) => r.isOngoing).length;
    final totalClaimed = _rows.fold<int>(0, (acc, r) => acc + r.claimedDays);

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: t.bg,
            borderRadius: BorderRadius.zero,
            border: Border(top: BorderSide(color: t.lime, width: 2)),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, t, l10n),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                    children: [
                      _buildResidentBanner(t, ongoingCount),
                      const SizedBox(height: 8),
                      _buildKpiStrip(t, ongoingCount, totalClaimed),
                      const SizedBox(height: 10),
                      TerminalSectionBar(
                        title: '01 // ABSENCE HISTORY',
                        trailing:
                            '${_rows.length.toString().padLeft(2, '0')} RECORDED',
                        accent: t.lime,
                      ),
                      const SizedBox(height: 8),
                      _buildBodyContent(context, t, l10n),
                    ],
                  ),
                ),
                TerminalBottomActionBar(
                  child: BauhausActionButton(
                    text: l10n.silAbsenceRecordAction,
                    icon: Icons.add,
                    isFullWidth: true,
                    onPressed: _recordAbsence,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 2)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.lime,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Icon(
              Icons.event_busy_outlined,
              size: 17,
              color: terminalInkOn(t.lime),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.silAbsencesTitle.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.display(
                size: 16,
                weight: FontWeight.w800,
                color: t.text,
                letterSpacing: 0.9,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Tooltip(
                message: l10n.close,
                child: Icon(Icons.close, size: 17, color: t.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResidentBanner(TerminalThemeContext t, int ongoingCount) {
    final hasOngoing = ongoingCount > 0;
    final statusColor = hasOngoing ? t.orange : t.lime;
    final safeLabel = widget.residentLabel.trim().isEmpty
        ? 'Participant'
        : widget.residentLabel.trim();

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1.5,
      stripeColor: statusColor,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalMonogramTile(
            name: safeLabel,
            accent: statusColor,
            filled: false,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        safeLabel.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 17,
                          weight: FontWeight.w800,
                          color: t.text,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TerminalStatusChip(
                      label: hasOngoing ? 'LEAVE ACTIVE' : 'ACTIVE RESIDENT',
                      color: statusColor,
                      filled: hasOngoing,
                      fontSize: 9,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  'NDIS CORE • SIL • ${ongoingCount > 0 ? '$ongoingCount ONGOING' : 'BILLING CLEAR'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w600,
                    color: t.muted,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiStrip(
    TerminalThemeContext t,
    int ongoingCount,
    int totalClaimed,
  ) {
    return Row(
      children: [
        Expanded(
          child: TerminalKpiTile(
            label: 'Records',
            value: _rows.length.toString().padLeft(2, '0'),
            accent: t.line,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Ongoing',
            value: ongoingCount.toString().padLeft(2, '0'),
            accent: ongoingCount > 0 ? t.orange : t.lime,
            valueColor: ongoingCount > 0 ? t.orange : t.lime,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TerminalKpiTile(
            label: 'Claimed d',
            value: totalClaimed.toString().padLeft(2, '0'),
            accent: t.lime,
            valueColor: t.text,
          ),
        ),
      ],
    );
  }

  Widget _buildBodyContent(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
  ) {
    if (_loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: t.lime, strokeWidth: 2),
            const SizedBox(height: 12),
            Text(
              'SYNCING ABSENCE LEDGER...',
              style: t.mono(size: 10, color: t.muted, letterSpacing: 0.8),
            ),
          ],
        ),
      );
    }
    if (_error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TerminalNoticeBanner(
            message: l10n.silAbsenceLoadFailed(_error!),
            isError: true,
          ),
          const SizedBox(height: 12),
          BauhausActionButton(
            text: l10n.retry,
            isOutlined: true,
            onPressed: _load,
          ),
        ],
      );
    }
    if (_rows.isEmpty) {
      return TerminalPanel(
        color: t.card,
        borderColor: t.line,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.panel,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Icon(
                Icons.local_hospital_outlined,
                size: 24,
                color: t.muted,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.silAbsenceEmpty,
              textAlign: TextAlign.center,
              style: t.mono(size: 12, weight: FontWeight.w600, color: t.muted),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        for (var i = 0; i < _rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildRow(context, t, l10n, _rows[i]),
        ],
      ],
    );
  }

  Widget _buildRow(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    _AbsenceRow row,
  ) {
    final accent = _reasonAccent(t, row);
    final range = row.isOngoing
        ? '${_fmtDate(row.startDate)} → ${l10n.silAbsenceOngoing}'
        : '${_fmtDate(row.startDate)} → ${_fmtDate(row.endDate)}';
    final ratio = row.maxClaimableDays > 0
        ? (row.claimedDays / row.maxClaimableDays).clamp(0.0, 1.0)
        : 0.0;
    final barColor = ratio >= 1.0
        ? t.error
        : ratio >= 0.75
        ? t.orange
        : t.lime;

    return TerminalPanel(
      color: t.card,
      borderColor: row.isOngoing ? t.orange : t.line,
      borderWidth: row.isOngoing ? 1.5 : 1,
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: t.isLight ? 0.14 : 0.16),
                  border: Border.all(color: accent, width: 1),
                ),
                child: Icon(_reasonIcon(row.reason), size: 18, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _reasonLabel(l10n, row.reason),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 14,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TerminalStatusChip(
                          label: row.isOngoing ? 'ONGOING' : 'CLOSED',
                          color: row.isOngoing ? t.orange : t.lime,
                          filled: row.isOngoing,
                          fontSize: 9,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      range,
                      style: t
                          .mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: t.text,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.silAbsenceClaimedDays(
                    row.claimedDays,
                    row.maxClaimableDays,
                  ),
                  style: t
                      .mono(size: 10.5, weight: FontWeight.w600, color: t.muted)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: t
                    .mono(size: 10.5, weight: FontWeight.w800, color: barColor)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          TerminalProgressBar(value: ratio, color: barColor, height: 6),
          if ((row.notes ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              row.notes!,
              style: t.mono(
                size: 11,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.35,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (row.isOngoing) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: BauhausActionButton(
                text: l10n.silAbsenceEndAction,
                isSmall: true,
                isOutlined: true,
                variant: BauhausActionVariant.warning,
                onPressed: () => _endAbsence(row),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecordAbsenceDialog extends StatefulWidget {
  const _RecordAbsenceDialog();

  @override
  State<_RecordAbsenceDialog> createState() => _RecordAbsenceDialogState();
}

class _RecordAbsenceDialogState extends State<_RecordAbsenceDialog> {
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  bool _stillAway = true;
  String _reason = 'hospital';
  final _notesController = TextEditingController();
  final _maxDaysController = TextEditingController(text: '28');
  String? _error;

  @override
  void dispose() {
    _notesController.dispose();
    _maxDaysController.dispose();
    super.dispose();
  }

  String _format(DateTime date) => DateFormat('EEE d MMM yyyy').format(date);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final maxDays = int.tryParse(_maxDaysController.text.trim()) ?? 28;
    final windowDays = (!_stillAway && _endDate != null)
        ? (_endDate!.difference(_startDate).inDays + 1).clamp(1, 3650)
        : null;

    final reasons = <(String, String)>[
      ('hospital', l10n.silAbsenceReasonHospital),
      ('family_leave', l10n.silAbsenceReasonFamilyLeave),
      ('holiday', l10n.silAbsenceReasonHoliday),
      ('transition', l10n.silAbsenceReasonTransition),
      ('other', l10n.other),
    ];

    Widget dateTile({
      required String label,
      required String value,
      required IconData icon,
      required VoidCallback onTap,
    }) {
      return InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: t.card,
            border: Border.all(color: t.line, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t
                          .mono(
                            size: 11,
                            weight: FontWeight.w800,
                            color: t.text,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(icon, size: 17, color: t.lime),
            ],
          ),
        ),
      );
    }

    return BauhausDialog(
      tone: BauhausDialogTone.primary,
      icon: Icons.event_busy_outlined,
      title: Text(l10n.silAbsenceRecordAction),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '01 // ${l10n.silAbsenceReason.toUpperCase()}',
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final entry in reasons)
                InkWell(
                  onTap: () => setState(() => _reason = entry.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _reason == entry.$1
                          ? t.orange.withValues(alpha: t.isLight ? 0.14 : 0.18)
                          : t.card,
                      border: Border.all(
                        color: _reason == entry.$1 ? t.orange : t.line,
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      entry.$2.toUpperCase(),
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: _reason == entry.$1
                            ? (t.isLight ? t.orange : t.text)
                            : t.muted,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  '02 // ABSENCE WINDOW',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: t.primaryContainer,
                  border: Border.all(color: t.lime, width: 1),
                ),
                child: Text(
                  windowDays != null
                      ? '$windowDays DAY${windowDays == 1 ? '' : 'S'}'
                      : 'ONGOING',
                  style: t
                      .mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.onPrimaryContainer,
                        letterSpacing: 0.6,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: dateTile(
                  label: l10n.silAbsenceStartDate,
                  value: _format(_startDate),
                  icon: Icons.date_range_outlined,
                  onTap: () async {
                    final picked = await showBauhausDatePicker(
                      context: context,
                      initialDate: _startDate,
                      firstDate: DateTime(DateTime.now().year - 3),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => _startDate = picked);
                  },
                ),
              ),
              if (!_stillAway) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: dateTile(
                    label: l10n.silAbsenceEndDate,
                    value: _endDate == null ? '—' : _format(_endDate!),
                    icon: Icons.event_outlined,
                    onTap: () async {
                      final picked = await showBauhausDatePicker(
                        context: context,
                        initialDate: _endDate ?? _startDate,
                        firstDate: _startDate,
                        lastDate: DateTime(DateTime.now().year + 3),
                      );
                      if (picked != null) setState(() => _endDate = picked);
                    },
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => setState(() {
              _stillAway = !_stillAway;
              if (_stillAway) _endDate = null;
            }),
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.silAbsenceStillAway,
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: BauhausDesign.space3),
                  // BauhausSwitch: strictly square track & thumb (DESIGN.md).
                  IgnorePointer(
                    child: BauhausSwitch(
                      value: _stillAway,
                      onChanged: (value) => setState(() {
                        _stillAway = value;
                        if (value) _endDate = null;
                      }),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TerminalPanel(
            color: t.orange.withValues(alpha: t.isLight ? 0.1 : 0.14),
            borderColor: t.orange,
            borderWidth: 1.5,
            stripeColor: t.orange,
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 18, color: t.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ROSTER IMPACT TELEMETRY',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: t.orange,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        windowDays != null
                            ? 'Window: $windowDays days • Claim cap: $maxDays days'
                            : 'Ongoing leave • Billing pauses after $maxDays claimable days',
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w600,
                          color: t.text,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          BauhausTextField(
            controller: _notesController,
            label: l10n.notes,
            hintText: l10n.silAbsenceNotesHint,
            maxLines: 2,
          ),
          const SizedBox(height: BauhausDesign.space3),
          BauhausTextField(
            controller: _maxDaysController,
            label: l10n.silAbsenceMaxClaimableDays,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            TerminalNoticeBanner(message: _error!, isError: true),
          ],
        ],
      ),
      actions: [
        BauhausActionButton(
          text: l10n.cancel,
          variant: BauhausActionVariant.ghost,
          onPressed: () => Navigator.of(context).pop(null),
        ),
        BauhausActionButton(text: l10n.save, onPressed: _submit),
      ],
    );
  }

  void _submit() {
    final l10n = AppLocalizations.of(context)!;
    final maxDays = int.tryParse(_maxDaysController.text.trim());
    if (maxDays == null || maxDays < 1 || maxDays > 365) {
      setState(() => _error = '${l10n.silAbsenceMaxClaimableDays}: 1–365');
      return;
    }
    final endDate = _stillAway ? null : _endDate;
    if (endDate != null && endDate.isBefore(_startDate)) {
      setState(() => _error = l10n.silAbsenceEndDate);
      return;
    }
    Navigator.of(context).pop({
      'startDate': _startDate,
      'endDate': endDate,
      'reason': _reason,
      'notes': _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
      'maxClaimableDays': maxDays,
    });
  }
}
