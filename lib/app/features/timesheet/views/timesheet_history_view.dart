import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/timesheet/models/timesheet_model.dart';
import 'package:carenest/app/features/timesheet/repositories/timesheet_repository.dart';
import 'package:carenest/app/features/timesheet/viewmodels/timesheet_viewmodel.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

// Simple provider for history, fetching last 365 days
final timesheetHistoryProvider = FutureProvider.autoDispose
    .family<List<TimesheetEntry>, String>((ref, email) async {
      final repository = ref.read(timesheetRepositoryProvider);
      final end = DateTime.now();
      final start = end.subtract(
        const Duration(days: 365),
      ); // Last year to catch older test data
      debugPrint(
        'TIMESHEET_HISTORY: Fetching from ${start.toIso8601String()} to ${end.toIso8601String()} for $email',
      );
      final result = await repository.fetchTimesheets(
        email: email,
        startDate: start,
        endDate: end,
      );
      debugPrint('TIMESHEET_HISTORY: Found ${result.length} entries');
      return result;
    });

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [TimesheetHistoryView] so the screen and anything it opens render in the
/// terminal palette.
class TimesheetHistoryView extends StatelessWidget {
  final String email;

  const TimesheetHistoryView({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _TimesheetHistoryViewBody(email: email),
    );
  }
}

class _TimesheetHistoryViewBody extends ConsumerStatefulWidget {
  final String email;

  const _TimesheetHistoryViewBody({required this.email});

  @override
  ConsumerState<_TimesheetHistoryViewBody> createState() =>
      _TimesheetHistoryViewBodyState();
}

class _TimesheetHistoryViewBodyState
    extends ConsumerState<_TimesheetHistoryViewBody> {
  String _selectedMonthKey = 'ALL';

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final historyAsync = ref.watch(timesheetHistoryProvider(widget.email));

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.historyTitle,
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: Icon(Icons.refresh, color: t.onPrimary, size: 22),
            onPressed: () =>
                ref.invalidate(timesheetHistoryProvider(widget.email)),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          debugPrint('TIMESHEET_HISTORY: Refreshing...');
          return ref.refresh(timesheetHistoryProvider(widget.email).future);
        },
        color: t.lime,
        backgroundColor: t.panel,
        child: historyAsync.when(
          data: (entries) {
            final allWeeks = _groupByWeek(entries);
            if (allWeeks.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  const SizedBox(height: 64),
                  TerminalPanel(
                    color: t.card,
                    borderColor: t.line,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 32,
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.history_outlined, size: 32, color: t.muted),
                        const SizedBox(height: 12),
                        Text(
                          l10n.noHistoryTitle.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: t.display(
                            size: 16,
                            weight: FontWeight.w800,
                            color: t.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.noHistorySubtitle,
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
              );
            }

            final monthKeys = <String>[];
            final monthLabels = <String, String>{};
            for (final weekStart in allWeeks.keys) {
              final key = DateFormat('yyyy-MM').format(weekStart);
              if (!monthKeys.contains(key)) {
                monthKeys.add(key);
                monthLabels[key] = DateFormat(
                  'MMM yyyy',
                  l10n.localeName,
                ).format(weekStart).toUpperCase();
              }
            }

            final activeFilter =
                (_selectedMonthKey == 'ALL' ||
                    monthKeys.contains(_selectedMonthKey))
                ? _selectedMonthKey
                : 'ALL';

            final filteredWeeks = Map.fromEntries(
              allWeeks.entries.where((e) {
                if (activeFilter == 'ALL') return true;
                return DateFormat('yyyy-MM').format(e.key) == activeFilter;
              }),
            );

            final totalSeconds = filteredWeeks.values
                .expand((list) => list)
                .fold<int>(0, (sum, e) => sum + _entrySeconds(e));
            final totalHours = totalSeconds / 3600;
            final totalShifts = filteredWeeks.values.fold<int>(
              0,
              (sum, list) => sum + list.length,
            );

            final items = <Widget>[];
            String? lastMonthYear;
            for (final mapEntry in filteredWeeks.entries) {
              final weekStart = mapEntry.key;
              final weekEntries = mapEntry.value;
              final weekEnd = weekStart.add(const Duration(days: 6));
              final monthYear = DateFormat(
                'MMMM yyyy',
                l10n.localeName,
              ).format(weekStart);
              if (monthYear != lastMonthYear) {
                lastMonthYear = monthYear;
                items.add(
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 8),
                    child: TerminalSectionBar(
                      title: monthYear,
                      accent: t.cobalt,
                    ),
                  ),
                );
              }
              items.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildWeekCard(
                    context,
                    weekStart,
                    weekEnd,
                    weekEntries,
                  ),
                ),
              );
            }

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildMonthChip(t, 'ALL', 'ALL'),
                      for (final key in monthKeys.take(6)) ...[
                        const SizedBox(width: 8),
                        _buildMonthChip(t, key, monthLabels[key] ?? key),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TerminalKpiTile(
                        label: 'Hours',
                        value: '${totalHours.toStringAsFixed(1)} HRS',
                        accent: t.line,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TerminalKpiTile(
                        label: 'Logged shifts',
                        value: '$totalShifts',
                        accent: t.lime,
                        valueColor: t.lime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                TerminalSectionBar(
                  title: 'Weekly submissions',
                  trailing:
                      '${filteredWeeks.length.toString().padLeft(2, '0')} RECORDS',
                ),
                ...items,
              ],
            );
          },
          loading: () =>
              Center(child: CircularProgressIndicator(color: t.lime)),
          error: (e, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              TerminalNoticeBanner(message: 'Error: $e', isError: true),
              const SizedBox(height: 12),
              TerminalActionButton(
                label: 'Retry',
                icon: Icons.refresh,
                outlined: true,
                onPressed: () =>
                    ref.invalidate(timesheetHistoryProvider(widget.email)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthChip(TerminalThemeContext t, String key, String label) {
    final selected = _selectedMonthKey == key;
    return Material(
      color: selected ? t.lime : t.card,
      child: InkWell(
        onTap: () => setState(() => _selectedMonthKey = key),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: selected ? t.lime : t.line, width: 1.5),
          ),
          child: Text(
            label,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: selected ? t.onPrimary : t.muted,
              letterSpacing: 0.7,
            ),
          ),
        ),
      ),
    );
  }

  Map<DateTime, List<TimesheetEntry>> _groupByWeek(
    List<TimesheetEntry> entries,
  ) {
    final Map<DateTime, List<TimesheetEntry>> groups = {};
    for (final entry in entries) {
      final date =
          entry.workDate ??
          (entry.shiftDate != null
              ? DateTime.tryParse(entry.shiftDate!)
              : null);
      if (date != null) {
        final monday = date.subtract(Duration(days: date.weekday - 1));
        final key = DateTime(monday.year, monday.month, monday.day);
        groups.putIfAbsent(key, () => []).add(entry);
      }
    }
    final sortedKeys = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return Map.fromEntries(sortedKeys.map((k) => MapEntry(k, groups[k]!)));
  }

  int _entrySeconds(TimesheetEntry e) {
    if (e.timeWorked != null) {
      final parts = e.timeWorked!.split(':');
      if (parts.length == 3) {
        return (int.tryParse(parts[0]) ?? 0) * 3600 +
            (int.tryParse(parts[1]) ?? 0) * 60 +
            (int.tryParse(parts[2]) ?? 0);
      }
    }
    return 0;
  }

  Widget _buildWeekCard(
    BuildContext context,
    DateTime start,
    DateTime end,
    List<TimesheetEntry> entries,
  ) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final locale = l10n.localeName;
    final dateFormat = DateFormat('dd MMM', locale);
    final yearFormat = DateFormat('yyyy', locale);

    final dayEntries = List.generate(7, (_) => <TimesheetEntry>[]);
    int totalSeconds = 0;

    for (final e in entries) {
      final date =
          e.workDate ??
          (e.shiftDate != null ? DateTime.tryParse(e.shiftDate!) : null);
      if (date != null) {
        final dayIndex = date.weekday - 1;
        if (dayIndex >= 0 && dayIndex < 7) {
          dayEntries[dayIndex].add(e);
        }
      }
      totalSeconds += _entrySeconds(e);
    }

    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final totalStr =
        '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    final overtimeSeconds = totalSeconds > 38 * 3600
        ? totalSeconds - 38 * 3600
        : 0;
    final hasOvertime = overtimeSeconds > 0;
    final stripeColor = hasOvertime ? t.orange : t.lime;

    const weekDays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final datesOfWeek = List.generate(7, (i) => start.add(Duration(days: i)));

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: stripeColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${dateFormat.format(start).toUpperCase()} – ${dateFormat.format(end).toUpperCase()} ${yearFormat.format(end)}',
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        TerminalStatusChip(
                          label: l10n.shiftsCount(entries.length),
                          color: t.muted,
                          fontSize: 9.5,
                        ),
                        if (hasOvertime)
                          TerminalStatusChip(
                            label:
                                'OT +${(overtimeSeconds / 3600).toStringAsFixed(1)}H',
                            color: t.orange,
                            filled: true,
                            fontSize: 9.5,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: '$totalStr HRS',
                color: stripeColor,
                filled: true,
                fontSize: 11,
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: t.bg,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) {
                int daySeconds = 0;
                for (final e in dayEntries[i]) {
                  daySeconds += _entrySeconds(e);
                }
                final hasWork = daySeconds > 0;
                final dayHours = daySeconds / 3600;
                return Column(
                  children: [
                    Text(
                      weekDays[i],
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w700,
                        color: hasWork ? t.lime : t.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: hasWork ? t.lime : t.card,
                        border: Border.all(
                          color: hasWork ? t.lime : t.line,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        datesOfWeek[i].day.toString(),
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w800,
                          color: hasWork ? t.onPrimary : t.muted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hasWork ? '${dayHours.toStringAsFixed(1)}h' : '-',
                      style: t.mono(
                        size: 8.5,
                        weight: FontWeight.w700,
                        color: hasWork ? t.text : t.muted,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          for (final entry in entries) _buildShiftDetailRow(context, entry),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TerminalActionButton(
              label: l10n.viewDetailsButton,
              icon: Icons.launch_rounded,
              outlined: true,
              expand: false,
              height: 38,
              onPressed: () {
                debugPrint(
                  'TIMESHEET_DEBUG: View Details tapped for week starting $start',
                );
                ref.read(timesheetDateProvider.notifier).setDate(start);
                Navigator.pop(context);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftDetailRow(BuildContext context, TimesheetEntry entry) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final entryDate =
        entry.workDate ??
        (entry.shiftDate != null ? DateTime.tryParse(entry.shiftDate!) : null);
    final entryDateStr = entryDate != null
        ? DateFormat('EEE, MMM dd', l10n.localeName).format(entryDate)
        : l10n.unknownDate;

    final startTime = entry.shiftStartTime ?? '00:00';
    final endTime = entry.shiftEndTime ?? '00:00';

    String durationStr = '0.0h';
    if (entry.timeWorked != null) {
      final parts = entry.timeWorked!.split(':');
      if (parts.length == 3) {
        final hrs = int.tryParse(parts[0]) ?? 0;
        final mins = int.tryParse(parts[1]) ?? 0;
        durationStr = '${hrs}h ${mins}m';
      }
    }

    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: t.bg,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          Container(width: 3, height: 26, color: t.cobalt),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entryDateStr.toUpperCase(),
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.schedule_outlined, size: 12, color: t.muted),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '$startTime - $endTime',
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Text(
              durationStr,
              style: t.mono(size: 11, weight: FontWeight.w800, color: t.text),
            ),
          ),
        ],
      ),
    );
  }
}
