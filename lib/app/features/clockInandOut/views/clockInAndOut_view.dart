import 'package:carenest/app/features/clockInandOut/providers/today_work_hours_provider.dart';
import 'package:carenest/app/features/worker/viewmodels/worker_dashboard_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/requests/views/requests_view.dart';
import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/timesheet/models/timesheet_model.dart';
import 'package:carenest/app/features/timesheet/viewmodels/timesheet_viewmodel.dart';
import 'package:carenest/app/features/timesheet/views/timesheet_view.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class _ClockInAndOutViewBody extends ConsumerStatefulWidget {
  final String email;

  const _ClockInAndOutViewBody({required this.email});

  @override
  ConsumerState<_ClockInAndOutViewBody> createState() =>
      _ClockInAndOutViewState();
}

class _ClockInAndOutViewState extends ConsumerState<_ClockInAndOutViewBody> {
  late final PageController _pageController;
  int _currentDayOffset = 0;

  DateTime get _selectedDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + _currentDayOffset);
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 1);
    _pageController.addListener(() {
      final page = _pageController.page?.round() ?? 1;
      final offset = page - 1;
      if (offset != _currentDayOffset) {
        setState(() => _currentDayOffset = offset);
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                BauhausDesign.space3,
                BauhausDesign.space2,
                0,
                0,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: BauhausIconButton(
                  icon: Icons.arrow_back,
                  onPressed: () => Navigator.pop(context),
                  variant: BauhausActionVariant.neutral,
                  isSmall: true,
                ),
              ),
            ),
            _buildTelemetryStrip(),
            _buildActiveHud(),
            const SizedBox(height: BauhausDesign.space3),
            _buildWeeklyHoursTelemetry(),
            const SizedBox(height: BauhausDesign.space3),
            _buildRecentPunchLogs(),
            const SizedBox(height: BauhausDesign.space3),
            _buildDayNavigation(),
            const SizedBox(height: BauhausDesign.space3),
            Expanded(child: _buildShiftCards()),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                BauhausDesign.space4,
                BauhausDesign.space3,
                BauhausDesign.space4,
                BauhausDesign.space6,
              ),
              child: _buildActionButtons(),
            ),
          ],
        ),
      ),
    );
  }

  /// Stitch design strip: weekday-date + live shift status, mono telemetry.
  Widget _buildTelemetryStrip() {
    final t = TerminalTheme.forContext(context);
    final now = DateTime.now();
    const weekdays = <String>['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    const months = <String>[
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(
        BauhausDesign.space4,
        BauhausDesign.space2,
        BauhausDesign.space4,
        0,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Consumer(
        builder: (context, ref, child) {
          final hoursAsync = ref.watch(todayWorkHoursProvider(widget.email));
          final hours = hoursAsync.value ?? 0;
          final onShift = hours > 0;
          return Row(
            children: [
              Container(width: 8, height: 8, color: onShift ? t.lime : t.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${weekdays[now.weekday - 1]} ${now.day} ${months[now.month - 1]} • '
                  '${onShift ? 'ON SHIFT' : 'SHIFT READY'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: t.text,
                  ),
                ),
              ),
              Text(
                '${hours.toStringAsFixed(1)} HRS',
                style: t.mono(size: 11, color: t.muted, letterSpacing: 0.8),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Stitch "ACTIVE HUD": current operation, live elapsed timer and the
  /// real CLOCK IN / CLOCK OUT pair wired to TimerService.
  Widget _buildActiveHud() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: BauhausDesign.space4),
      child: Consumer(
        builder: (context, ref, child) {
          final t = TerminalTheme.forContext(context);
          final timer = ref.watch(timerServiceProvider);
          final dashboardAsync = ref.watch(workerDashboardViewModelProvider);
          final dashboard = dashboardAsync.value;
          final shifts = dashboard?.todayShifts ?? const [];
          final running = timer.isRunning;

          String clientName = '';
          String clientEmail = '';
          if (running && timer.currentTimerClientEmail != null) {
            for (final s in shifts) {
              if (s.clientEmail == timer.currentTimerClientEmail) {
                clientName = s.clientName ?? '';
                clientEmail = s.clientEmail ?? '';
                break;
              }
            }
          }
          if (clientName.isEmpty && shifts.isNotEmpty) {
            clientName = shifts.first.clientName ?? '';
            clientEmail = shifts.first.clientEmail ?? '';
          }

          final h = (timer.elapsedSeconds ~/ 3600).toString().padLeft(2, '0');
          final m = ((timer.elapsedSeconds % 3600) ~/ 60).toString().padLeft(
            2,
            '0',
          );
          final s = (timer.elapsedSeconds % 60).toString().padLeft(2, '0');

          return Container(
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line, width: 2),
              boxShadow: [BoxShadow(color: t.line, offset: const Offset(4, 4))],
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'CURRENT OPERATION',
                        style: t.mono(
                          size: 11,
                          color: t.muted,
                          letterSpacing: 1.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: running ? t.primaryContainer : t.panel,
                        border: Border.all(color: t.line),
                      ),
                      child: Text(
                        running ? 'ONLINE' : 'IDLE',
                        style: t.mono(
                          size: 10,
                          color: running ? t.onPrimaryContainer : t.muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  clientName.isEmpty ? 'No active operation' : clientName,
                  style: t.display(size: 18, weight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                Text(
                  '$h:$m:$s',
                  style: t
                      .mono(size: 36, color: t.lime)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        height: 1.0,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  'ELAPSED SHIFT TIME',
                  style: t.mono(size: 10, color: t.muted, letterSpacing: 1.2),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _ClockActionButton(
                        label: 'CLOCK IN',
                        icon: Icons.login_rounded,
                        enabled: !running && clientEmail.isNotEmpty,
                        onTap: clientEmail.isEmpty
                            ? null
                            : () => ref
                                  .read(timerServiceProvider)
                                  .startTimer(widget.email, clientEmail),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ClockActionButton(
                        label: 'CLOCK OUT',
                        icon: Icons.logout_rounded,
                        enabled: running,
                        accent: true,
                        onTap: running
                            ? () => ref.read(timerServiceProvider).stopTimer()
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Stitch "WEEKLY HOURS TELEMETRY": week total vs 40h with regular,
  /// overtime and days-worked readouts computed from timesheet entries.
  Widget _buildWeeklyHoursTelemetry() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: BauhausDesign.space4),
      child: Consumer(
        builder: (context, ref, child) {
          final t = TerminalTheme.forContext(context);
          final entriesAsync = ref.watch(
            timesheetViewModelProvider(widget.email),
          );
          final entries = entriesAsync.value ?? const <TimesheetEntry>[];

          final now = DateTime.now();
          final monday = DateTime(
            now.year,
            now.month,
            now.day,
          ).subtract(Duration(days: now.weekday - DateTime.monday));
          double weekSeconds = 0;
          final days = <String>{};
          for (final e in entries) {
            final d = DateTime.tryParse(e.shiftDate ?? '');
            if (d == null || d.isBefore(monday)) continue;
            weekSeconds += _entrySeconds(e);
            if (e.shiftDate != null) days.add(e.shiftDate!);
          }
          final hours = weekSeconds / 3600.0;
          final regular = hours.clamp(0, 38);
          final overtime = (hours - 38).clamp(0, hours);

          return Container(
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WEEKLY HOURS TELEMETRY',
                  style: t.mono(size: 11, color: t.muted, letterSpacing: 1.2),
                ),
                const SizedBox(height: 6),
                Text(
                  '${hours.toStringAsFixed(1)} / 40.0 HRS',
                  style: t
                      .mono(size: 22)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _TelemetryStat(
                      label: 'REGULAR',
                      value: '${regular.toStringAsFixed(1)}h',
                      color: t.lime,
                    ),
                    _TelemetryStat(
                      label: 'OVERTIME',
                      value: '${overtime.toStringAsFixed(1)}h',
                      color: t.orange,
                    ),
                    _TelemetryStat(
                      label: 'DAYS',
                      value: '${days.length}',
                      color: t.cobalt,
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Stitch "RECENT PUNCH LOGS": last three timesheet entries with a
  /// VIEW ALL shortcut into the full timesheet.
  Widget _buildRecentPunchLogs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: BauhausDesign.space4),
      child: Consumer(
        builder: (context, ref, child) {
          final t = TerminalTheme.forContext(context);
          final entriesAsync = ref.watch(
            timesheetViewModelProvider(widget.email),
          );
          final dashboardAsync = ref.watch(workerDashboardViewModelProvider);
          final nameByEmail = <String, String>{};
          for (final s in dashboardAsync.value?.todayShifts ?? const []) {
            if (s.clientEmail != null && s.clientName != null) {
              nameByEmail[s.clientEmail!] = s.clientName!;
            }
          }
          final entries =
              (entriesAsync.value ?? const <TimesheetEntry>[])
                  .where((e) => (e.shiftDate ?? '').isNotEmpty)
                  .toList()
                ..sort(
                  (a, b) => (b.shiftDate ?? '').compareTo(a.shiftDate ?? ''),
                );
          final recent = entries.take(3).toList();

          return Container(
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(color: t.line),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'RECENT PUNCH LOGS',
                        style: t.mono(
                          size: 11,
                          color: t.muted,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TimesheetView(email: widget.email),
                        ),
                      ),
                      child: Text(
                        'VIEW ALL',
                        style: t.mono(size: 11, color: t.lime),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (recent.isEmpty)
                  Text(
                    'No punch logs yet.',
                    style: t.mono(size: 11, color: t.muted),
                  )
                else
                  ...recent.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _punchDateLabel(e.shiftDate),
                                  style: t.display(
                                    size: 13,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${e.shiftStartTime ?? '--'} - ${e.shiftEndTime ?? '--'} • ${nameByEmail[e.clientEmail] ?? 'Client'}',
                                  style: t.mono(size: 11, color: t.muted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${(_entrySeconds(e) / 3600).toStringAsFixed(1)} HRS',
                            style: t.mono(size: 12, color: t.lime),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  static double _entrySeconds(TimesheetEntry e) {
    final parts = (e.timeWorked ?? '').split(':');
    if (parts.length != 3) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    final s = int.tryParse(parts[2]) ?? 0;
    return h * 3600 + m * 60 + s.toDouble();
  }

  static String _punchDateLabel(String? shiftDate) {
    final d = DateTime.tryParse(shiftDate ?? '');
    if (d == null) return (shiftDate ?? '--').toUpperCase();
    return DateFormat('EEE d MMM').format(d).toUpperCase();
  }

  Widget _buildDayNavigation() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: BauhausDesign.space4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          BauhausIconButton(
            icon: Icons.chevron_left,
            onPressed: () => _pageController.previousPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            ),
            variant: BauhausActionVariant.neutral,
            isSmall: true,
          ),
          const SizedBox(width: BauhausDesign.space4),
          Text(
            DateFormat('EEE dd/MM').format(_selectedDate).toUpperCase(),
            style: TerminalTheme.textTheme(context).titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(width: BauhausDesign.space4),
          BauhausIconButton(
            icon: Icons.chevron_right,
            onPressed: () => _pageController.nextPage(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
            ),
            variant: BauhausActionVariant.neutral,
            isSmall: true,
          ),
        ],
      ),
    );
  }

  Widget _buildShiftCards() {
    return Consumer(
      builder: (context, ref, child) {
        final dashboardAsync = ref.watch(workerDashboardViewModelProvider);
        return dashboardAsync.when(
          loading: () =>
              const BauhausLoadingState(message: 'Loading shifts...'),
          error: (error, _) => BauhausErrorState(
            message: error.toString(),
            onRetry: () =>
                ref.read(workerDashboardViewModelProvider.notifier).refresh(),
          ),
          data: (dashboard) {
            return PageView(
              controller: _pageController,
              children: [
                _buildDayShiftList(dashboard.todayShifts, -1),
                _buildDayShiftList(dashboard.todayShifts, 0),
                _buildDayShiftList(dashboard.todayShifts, 1),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDayShiftList(List<dynamic> allShifts, int dayOffset) {
    final targetDate = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day + dayOffset,
    );
    final shifts = allShifts.where((shift) {
      final shiftDate = shift.startTime is DateTime
          ? shift.startTime as DateTime
          : DateTime.tryParse(shift.startTime?.toString() ?? '');
      if (shiftDate == null) return dayOffset == 0;
      return shiftDate.year == targetDate.year &&
          shiftDate.month == targetDate.month &&
          shiftDate.day == targetDate.day;
    }).toList();

    if (shifts.isEmpty) {
      return ListView(
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.3,
            child: const BauhausEmptyState(
              icon: Icons.event_busy,
              title: 'No shifts scheduled',
              message: 'No shifts found for this date.',
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: BauhausDesign.space4),
      itemCount: shifts.length,
      separatorBuilder: (_, _) => const SizedBox(height: BauhausDesign.space2),
      itemBuilder: (context, index) => _buildShiftCard(shifts[index]),
    );
  }

  Widget _buildShiftCard(dynamic shift) {
    final startTime = _formatShiftTime(shift.startTime);
    final endTime = _formatShiftTime(shift.endTime);
    final duration = shift.durationHours?.toStringAsFixed(1) ?? '0.0';
    final statusCode = shift.status?.value?.toString() ?? 'pending';
    final clientName = shift.clientName as String? ?? 'Unknown Client';
    final employeeName = shift.employeeName as String? ?? 'Shift';
    final breakMin = shift.breakDuration ?? 0;

    final Color borderColor = () {
      switch (statusCode.toLowerCase()) {
        case 'active':
        case 'in_progress':
          return TerminalTheme.primaryFor(context);
        case 'completed':
          return TerminalTheme.primaryFor(context);
        case 'cancelled':
          return Theme.of(context).colorScheme.onSurfaceVariant;
        default:
          return TerminalTheme.tertiaryFor(context);
      }
    }();

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          left: BorderSide(color: borderColor, width: 4),
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
          right: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
        ),
        boxShadow: const [],
      ),
      padding: const EdgeInsets.all(BauhausDesign.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$startTime — $endTime',
            style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space1),
          Text(
            '$employeeName · ${duration}h · ${breakMin}m break',
            style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: BauhausDesign.space1),
          Text(
            'Client: $clientName',
            style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  String _formatShiftTime(dynamic time) {
    if (time is DateTime) return DateFormat('h:mm a').format(time);
    if (time is String) {
      final parsed = DateTime.tryParse(time);
      if (parsed != null) return DateFormat('h:mm a').format(parsed);
      return time;
    }
    return '--:--';
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => RequestsView(email: widget.email),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                vertical: BauhausDesign.space4,
              ),
              decoration: BoxDecoration(
                color: TerminalTheme.tertiaryFor(context),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: BauhausDesign.borderThick,
                ),
                boxShadow: const [],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 28,
                  ),
                  const SizedBox(height: BauhausDesign.space2),
                  Text(
                    'REQUESTS',
                    style: TerminalTheme.textTheme(context).labelLarge
                        ?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: BauhausDesign.space4),
        Expanded(
          child: GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => TimesheetView(email: widget.email),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                vertical: BauhausDesign.space4,
              ),
              decoration: BoxDecoration(
                color: TerminalTheme.secondaryFor(context),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: BauhausDesign.borderThick,
                ),
                boxShadow: const [],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today,
                    color: Theme.of(context).colorScheme.onSecondary,
                    size: 28,
                  ),
                  const SizedBox(height: BauhausDesign.space2),
                  Text(
                    'TIMESHEET',
                    style: TerminalTheme.textTheme(context).labelLarge
                        ?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: Theme.of(context).colorScheme.onSecondary,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [ClockInAndOutView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class ClockInAndOutView extends StatelessWidget {
  final String email;

  const ClockInAndOutView({super.key, required this.email});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ClockInAndOutViewBody(email: email),
    );
  }
}

class _TelemetryStat extends StatelessWidget {
  const _TelemetryStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: t.panel,
          border: Border.all(color: t.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: t.mono(size: 10, color: t.muted, letterSpacing: 0.8),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: t
                  .mono(size: 15, color: color)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClockActionButton extends StatelessWidget {
  const _ClockActionButton({
    required this.label,
    required this.icon,
    required this.enabled,
    this.accent = false,
    this.onTap,
  });

  final String label;
  final IconData icon;
  final bool enabled;
  final bool accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final bg = !enabled
        ? t.panel
        : accent
        ? t.orange
        : t.lime;
    final fg = !enabled
        ? t.muted
        : accent
        ? Colors.white
        : t.textDark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            border: Border.all(color: t.line),
            boxShadow: enabled && accent
                ? [BoxShadow(color: t.line, offset: const Offset(2, 2))]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                style: t.mono(size: 12, color: fg, letterSpacing: 1.0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
