import 'dart:io';
import 'dart:math' as math;

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/timesheet/models/timesheet_model.dart';
import 'package:carenest/app/features/timesheet/viewmodels/timesheet_viewmodel.dart';
import 'package:carenest/app/features/timesheet/views/timesheet_history_view.dart';
import 'package:carenest/app/shared/widgets/offline_banner.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [TimesheetView] so the screen and anything it opens render in the terminal
/// palette.
class TimesheetView extends StatelessWidget {
  final String email;

  const TimesheetView({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _TimesheetViewBody(email: email),
    );
  }
}

class _TimesheetViewBody extends ConsumerStatefulWidget {
  final String email;

  const _TimesheetViewBody({required this.email});

  @override
  ConsumerState<_TimesheetViewBody> createState() => _TimesheetViewState();
}

class _TimesheetViewState extends ConsumerState<_TimesheetViewBody> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final email = widget.email;
    final weekStart = ref.watch(timesheetDateProvider);
    final weekEnd = weekStart.add(const Duration(days: 6));
    final entriesAsync = ref.watch(timesheetViewModelProvider(email));

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.timesheetTitle,
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => TimesheetHistoryView(email: email),
              ),
            ),
            icon: Icon(Icons.history_rounded, color: t.onPrimary),
            tooltip: l10n.historyTitle,
          ),
          IconButton(
            onPressed: () => _exportTimesheet(context, email),
            icon: Icon(Icons.file_download_outlined, color: t.onPrimary),
            tooltip: l10n.exportAction,
          ),
        ],
      ),
      body: Column(
        children: [
          const BauhausOfflineBanner(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _WeekRangeHeader(
              weekStart: weekStart,
              weekEnd: weekEnd,
              onPreviousWeek: () {
                ref
                    .read(timesheetDateProvider.notifier)
                    .setDate(weekStart.subtract(const Duration(days: 7)));
              },
              onNextWeek: () {
                ref
                    .read(timesheetDateProvider.notifier)
                    .setDate(weekStart.add(const Duration(days: 7)));
              },
              onThisWeek: () {
                final now = DateTime.now();
                final monday = now.subtract(Duration(days: now.weekday - 1));
                ref
                    .read(timesheetDateProvider.notifier)
                    .setDate(DateTime(monday.year, monday.month, monday.day));
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: TextField(
              controller: _searchController,
              style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
              onChanged: (value) => setState(() => _searchQuery = value.trim()),
              decoration: InputDecoration(
                hintText: l10n.searchTimesheetsHint,
                hintStyle: t.mono(
                  size: 11.5,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
                prefixIcon: Icon(Icons.search, size: 18, color: t.muted),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close, size: 16, color: t.muted),
                        onPressed: () => setState(() {
                          _searchQuery = '';
                          _searchController.clear();
                        }),
                      )
                    : null,
                filled: true,
                fillColor: t.card,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: t.line, width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: t.line, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.zero,
                  borderSide: BorderSide(color: t.lime, width: 1.5),
                ),
              ),
            ),
          ),
          Expanded(
            child: entriesAsync.when(
              loading: () =>
                  Center(child: CircularProgressIndicator(color: t.lime)),
              error: (error, _) => Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TerminalNoticeBanner(
                      message: l10n.errorFetchingWorkedTime(error.toString()),
                      isError: true,
                    ),
                    const SizedBox(height: 12),
                    TerminalActionButton(
                      label: 'Retry',
                      icon: Icons.refresh,
                      outlined: true,
                      onPressed: () =>
                          ref.invalidate(timesheetViewModelProvider(email)),
                    ),
                  ],
                ),
              ),
              data: (allEntries) {
                final entries = _searchQuery.isEmpty
                    ? allEntries
                    : allEntries
                          .where(
                            (e) => (e.clientEmail ?? '').toLowerCase().contains(
                              _searchQuery.toLowerCase(),
                            ),
                          )
                          .toList();
                return _TimesheetDataBody(
                  entries: entries,
                  weekStart: weekStart,
                  weekEnd: weekEnd,
                  email: email,
                  onRefresh: () async {
                    try {
                      ref.invalidate(timesheetViewModelProvider(email));
                      await ref.read(timesheetViewModelProvider(email).future);
                    } catch (_) {}
                  },
                  onOpenHistory: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => TimesheetHistoryView(email: email),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportTimesheet(BuildContext context, String email) async {
    final viewModel = ref.read(timesheetViewModelProvider(email).notifier);
    final path = await viewModel.exportTimesheet();
    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context)!;
    if (path == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.timesheetExportFailed)));
      return;
    }
    final t = TerminalTheme.forContext(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: t.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) {
        final st = TerminalTheme.forContext(sheetContext);
        return SafeArea(
          child: Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: st.line, width: 2)),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const TerminalSectionBar(title: 'Export timesheet'),
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: 'Save PDF',
                  icon: Icons.download_rounded,
                  uppercase: false,
                  onPressed: () => Navigator.of(sheetContext).pop('save'),
                ),
                const SizedBox(height: 10),
                TerminalActionButton(
                  label: 'Share PDF',
                  icon: Icons.share_rounded,
                  outlined: true,
                  uppercase: false,
                  onPressed: () => Navigator.of(sheetContext).pop('share'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!context.mounted || action == null) return;
    try {
      if (action == 'share') {
        await SharePlus.instance.share(
          ShareParams(files: [XFile(path)], subject: 'Timesheet'),
        );
        return;
      }
      final file = File(path);
      if (!file.existsSync()) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.timesheetExportFailed)));
        return;
      }
      final bytes = await file.readAsBytes();
      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Save timesheet PDF',
        fileName: path.split('/').last,
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        bytes: bytes,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath == null ? 'Save cancelled' : 'Timesheet PDF saved',
          ),
        ),
      );
    } on PlatformException catch (e) {
      if (!context.mounted) return;
      final cancelled =
          e.code.toLowerCase().contains('cancel') ||
          (e.message ?? '').toLowerCase().contains('cancel');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cancelled ? 'Save cancelled' : l10n.timesheetExportFailed,
          ),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.timesheetExportFailed)));
    }
  }
}

// ─── WEEK NAVIGATION ──────────────────────────────────────────────

class _WeekRangeHeader extends StatelessWidget {
  final DateTime weekStart;
  final DateTime weekEnd;
  final VoidCallback onPreviousWeek;
  final VoidCallback onNextWeek;
  final VoidCallback onThisWeek;

  const _WeekRangeHeader({
    required this.weekStart,
    required this.weekEnd,
    required this.onPreviousWeek,
    required this.onNextWeek,
    required this.onThisWeek,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final now = DateTime.now();
    final thisMonday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final isCurrentWeek =
        weekStart.year == thisMonday.year &&
        weekStart.month == thisMonday.month &&
        weekStart.day == thisMonday.day;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          _navSquareButton(
            t,
            icon: Icons.chevron_left,
            tooltip: l10n.previousWeek,
            onTap: onPreviousWeek,
          ),
          Expanded(
            child: InkWell(
              onTap: onThisWeek,
              child: Column(
                children: [
                  Text(
                    '${DateFormat('dd MMM', l10n.localeName).format(weekStart)} – ${DateFormat('dd MMM yyyy', l10n.localeName).format(weekEnd)}'
                        .toUpperCase(),
                    textAlign: TextAlign.center,
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isCurrentWeek ? 'CURRENT WEEK' : 'TAP FOR THIS WEEK',
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w800,
                      color: isCurrentWeek ? t.lime : t.muted,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _navSquareButton(
            t,
            icon: Icons.chevron_right,
            tooltip: l10n.nextWeek,
            onTap: onNextWeek,
          ),
        ],
      ),
    );
  }

  Widget _navSquareButton(
    TerminalThemeContext t, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: t.bg,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: t.line, width: 1),
            ),
            child: Icon(icon, size: 20, color: t.text),
          ),
        ),
      ),
    );
  }
}

// ─── BODY ─────────────────────────────────────────────────────────

class _TimesheetDataBody extends StatelessWidget {
  final List<TimesheetEntry> entries;
  final DateTime weekStart;
  final DateTime weekEnd;
  final String email;
  final VoidCallback onOpenHistory;
  final Future<void> Function() onRefresh;

  const _TimesheetDataBody({
    required this.entries,
    required this.weekStart,
    required this.weekEnd,
    required this.email,
    required this.onOpenHistory,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final days = _buildWeekSummaries(entries, weekStart, l10n.localeName);
    final weekTotals = _calculateWeekTotals(days);
    final hasAnyWork = days.any((d) => d.totalSeconds > 0);
    final activeDays = days.where((d) => d.totalSeconds > 0).length;
    final totalHours = weekTotals.totalSeconds / 3600;
    final targetFraction = (weekTotals.totalSeconds / (40 * 3600)).clamp(
      0.0,
      1.0,
    );

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: t.lime,
      backgroundColor: t.panel,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TerminalKpiTile(
                    label: l10n.regularLabel,
                    value: _formatHoursMinutes(weekTotals.regularSeconds),
                    accent: t.lime,
                    valueColor: t.lime,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: l10n.otLabel,
                    value: _formatHoursMinutes(weekTotals.overtimeSeconds),
                    accent: t.cobalt,
                    valueColor: t.cobalt,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: l10n.totalLabel,
                    value: _formatHoursMinutes(weekTotals.totalSeconds),
                    accent: weekTotals.absenceDays > 0 ? t.orange : t.line,
                    detail: weekTotals.absenceDays > 0
                        ? '${weekTotals.absenceDays} ABSENT'
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'WEEKLY TARGET',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.7,
                        ),
                      ),
                      Text(
                        '${totalHours.toStringAsFixed(1)}h / 40h',
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TerminalProgressBar(
                    value: targetFraction,
                    color: targetFraction >= 1.0 ? t.lime : t.cobalt,
                    height: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            TerminalSectionBar(
              title:
                  'Daily shift logs (${activeDays.toString().padLeft(2, '0')})',
              trailing: 'TOTAL: ${totalHours.toStringAsFixed(1)} HRS',
            ),
            const SizedBox(height: 12),
            if (!hasAnyWork) ...[
              _EmptyWeekState(weekStart: weekStart, weekEnd: weekEnd),
              const SizedBox(height: 12),
            ],
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: days.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _DayCard(summary: days[index]),
            ),
            const SizedBox(height: 18),
            _HistoryBanner(entryCount: entries.length, onTap: onOpenHistory),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ─── DAY CARD ─────────────────────────────────────────────────────

class _DayCard extends StatelessWidget {
  final _DayTimesheetSummary summary;

  const _DayCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final today = DateTime.now();
    final isToday =
        summary.date.year == today.year &&
        summary.date.month == today.month &&
        summary.date.day == today.day;
    final hasWork = summary.totalSeconds > 0;
    final hasOt = summary.overtimeSeconds > 0;
    final stripeColor = hasOt
        ? t.orange
        : (hasWork ? t.lime : (isToday ? t.cobalt : t.line));
    final regularFraction = (summary.regularSeconds / (8 * 3600)).clamp(
      0.0,
      1.0,
    );
    final overtimeFraction = (summary.overtimeSeconds / (8 * 3600)).clamp(
      0.0,
      1.0,
    );

    final dayLabel = DateFormat(
      'EEE dd MMM',
      l10n.localeName,
    ).format(summary.date).toUpperCase();

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: stripeColor,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dayLabel,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: isToday ? t.lime : t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              if (hasOt)
                TerminalStatusChip(label: 'OVERTIME', color: t.orange)
              else if (hasWork)
                TerminalStatusChip(label: 'LOGGED', color: t.lime)
              else if (isToday)
                TerminalStatusChip(label: 'TODAY', color: t.cobalt)
              else
                TerminalStatusChip(label: 'NO HOURS', color: t.muted),
            ],
          ),
          const SizedBox(height: 8),
          if (!hasWork)
            Text(
              isToday ? 'TODAY — NO HOURS YET' : 'No shifts logged',
              style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
            )
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  summary.primaryShiftLabel ??
                      '${summary.shiftCount} shift${summary.shiftCount == 1 ? '' : 's'}',
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                Text(
                  '${(summary.totalSeconds / 3600).toStringAsFixed(1)} HRS',
                  style: t
                      .mono(
                        size: 12,
                        weight: FontWeight.w800,
                        color: hasOt ? t.orange : t.lime,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              height: 6,
              color: t.line,
              child: Row(
                children: [
                  Flexible(
                    flex: (regularFraction * 100).round().clamp(0, 100),
                    child: Container(color: t.lime),
                  ),
                  if (overtimeFraction > 0)
                    Flexible(
                      flex: (overtimeFraction * 100).round().clamp(0, 100),
                      child: Container(color: t.cobalt),
                    ),
                  Flexible(
                    flex: math.max(
                      0,
                      100 -
                          (regularFraction * 100).round() -
                          (overtimeFraction * 100).round(),
                    ),
                    child: const SizedBox(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _TimeChip(
                  label: 'REG',
                  value: _formatHoursMinutes(summary.regularSeconds),
                  color: t.lime,
                ),
                const SizedBox(width: 12),
                _TimeChip(
                  label: 'OT',
                  value: _formatHoursMinutes(summary.overtimeSeconds),
                  color: t.cobalt,
                ),
                const Spacer(),
                Text(
                  _formatHoursMinutes(summary.totalSeconds),
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _TimeChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 6, height: 6, color: color),
        const SizedBox(width: 5),
        Text(
          '$label ',
          style: t.mono(size: 9.5, weight: FontWeight.w700, color: t.muted),
        ),
        Text(
          value,
          style: t.mono(size: 10.5, weight: FontWeight.w800, color: t.text),
        ),
      ],
    );
  }
}

// ─── EMPTY WEEK STATE ─────────────────────────────────────────────

class _EmptyWeekState extends StatelessWidget {
  final DateTime weekStart;
  final DateTime weekEnd;

  const _EmptyWeekState({required this.weekStart, required this.weekEnd});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final locale = AppLocalizations.of(context)!.localeName;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(Icons.event_busy, size: 28, color: t.muted),
          const SizedBox(height: 8),
          Text(
            'NO WORKED TIME',
            style: t.display(size: 14, weight: FontWeight.w800, color: t.text),
          ),
          const SizedBox(height: 4),
          Text(
            '${DateFormat('dd/MM', locale).format(weekStart)} – ${DateFormat('dd/MM', locale).format(weekEnd)}',
            style: t.mono(size: 11, weight: FontWeight.w600, color: t.muted),
          ),
        ],
      ),
    );
  }
}

// ─── HISTORY BANNER ───────────────────────────────────────────────

class _HistoryBanner extends StatelessWidget {
  final int entryCount;
  final VoidCallback onTap;

  const _HistoryBanner({required this.entryCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: t.lime,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(Icons.history_rounded, color: t.onPrimary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'VIEW ALL HISTORY',
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w800,
                    color: t.onPrimary,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              if (entryCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: t.bg,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Text(
                    '$entryCount',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: t.lime,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Icon(Icons.arrow_forward, color: t.onPrimary, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── DATA MODELS & HELPERS ────────────────────────────────────────

class _DayTimesheetSummary {
  final DateTime date;
  int totalSeconds;
  int regularSeconds;
  int overtimeSeconds;
  int shiftCount;
  String? primaryShiftLabel;

  _DayTimesheetSummary({required this.date})
    : totalSeconds = 0,
      regularSeconds = 0,
      overtimeSeconds = 0,
      shiftCount = 0;
}

class _WeekTotals {
  final int totalSeconds;
  final int regularSeconds;
  final int overtimeSeconds;
  final int absenceDays;

  const _WeekTotals({
    required this.totalSeconds,
    required this.regularSeconds,
    required this.overtimeSeconds,
    required this.absenceDays,
  });
}

List<_DayTimesheetSummary> _buildWeekSummaries(
  List<TimesheetEntry> entries,
  DateTime weekStart,
  String? locale,
) {
  final baseStart = DateTime(weekStart.year, weekStart.month, weekStart.day);
  final summaries = List.generate(
    7,
    (index) => _DayTimesheetSummary(date: baseStart.add(Duration(days: index))),
  );

  for (final entry in entries) {
    final entryDate = _entryDate(entry);
    if (entryDate == null) continue;

    final normalized = DateTime(entryDate.year, entryDate.month, entryDate.day);
    final dayDiff = normalized.difference(baseStart).inDays;
    if (dayDiff < 0 || dayDiff > 6) continue;

    final day = summaries[dayDiff];
    final seconds = _entryDurationSeconds(entry);
    day.totalSeconds += seconds;
    day.shiftCount += 1;

    if (day.primaryShiftLabel == null) {
      final start = _formatTimeStr(entry.shiftStartTime, locale);
      final end = _formatTimeStr(entry.shiftEndTime, locale);
      if (start.isNotEmpty && end.isNotEmpty) {
        day.primaryShiftLabel = '$start – $end';
      }
    }
  }

  for (final day in summaries) {
    day.regularSeconds = math.min(day.totalSeconds, 8 * 3600);
    day.overtimeSeconds = math.max(0, day.totalSeconds - (8 * 3600));
  }

  return summaries;
}

_WeekTotals _calculateWeekTotals(List<_DayTimesheetSummary> days) {
  int total = 0;
  int regular = 0;
  int overtime = 0;
  int absences = 0;

  for (final day in days) {
    total += day.totalSeconds;
    regular += day.regularSeconds;
    overtime += day.overtimeSeconds;
    if (day.date.weekday <= 5 && day.totalSeconds == 0) {
      absences += 1;
    }
  }

  return _WeekTotals(
    totalSeconds: total,
    regularSeconds: regular,
    overtimeSeconds: overtime,
    absenceDays: absences,
  );
}

DateTime? _entryDate(TimesheetEntry entry) {
  if (entry.workDate != null) {
    return entry.workDate!.toLocal();
  }
  if (entry.shiftDate != null && entry.shiftDate!.trim().isNotEmpty) {
    return DateTime.tryParse(entry.shiftDate!.trim());
  }
  return null;
}

int _entryDurationSeconds(TimesheetEntry entry) {
  if (entry.timeWorked != null && entry.timeWorked!.trim().isNotEmpty) {
    final parts = entry.timeWorked!.trim().split(':');
    if (parts.length == 3) {
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      final s = int.tryParse(parts[2]) ?? 0;
      return (h * 3600) + (m * 60) + s;
    }
  }

  final totalHours = double.tryParse(entry.totalHours ?? '');
  if (totalHours != null && totalHours >= 0) {
    return (totalHours * 3600).round();
  }

  return 0;
}

String _formatHoursMinutes(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
}

String _formatTimeStr(String? rawTime, [String? locale]) {
  if (rawTime == null || rawTime.trim().isEmpty) return '';
  final trimmed = rawTime.trim();

  final parsed = DateTime.tryParse(trimmed);
  if (parsed != null) {
    return DateFormat('hh:mm a', locale).format(parsed.toLocal());
  }

  return trimmed;
}
