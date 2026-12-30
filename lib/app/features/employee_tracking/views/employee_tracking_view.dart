import 'dart:async';

import 'package:apple_maps_flutter/apple_maps_flutter.dart' as apple_maps;
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google_maps;

import '../models/employee_tracking_model.dart';
import '../viewmodels/employee_tracking_viewmodel.dart';
import '../widgets/employee_stats_overview.dart';
import '../widgets/employee_status_card.dart';

class EmployeeTrackingView extends ConsumerStatefulWidget {
  const EmployeeTrackingView({super.key});

  @override
  ConsumerState<EmployeeTrackingView> createState() =>
      _EmployeeTrackingViewState();
}

class _EmployeeTrackingViewState extends ConsumerState<EmployeeTrackingView>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();
  Timer? _refreshTimer;
  static const Duration _refreshInterval = Duration(seconds: 30);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(employeeTrackingViewModelProvider.notifier)
          .loadEmployeeTrackingData();
      _startPeriodicRefresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.resumed:
        _startPeriodicRefresh();
        _refreshData();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        _stopPeriodicRefresh();
        break;
      case AppLifecycleState.hidden:
        break;
    }
  }

  void _startPeriodicRefresh() {
    if (_refreshTimer?.isActive == true) {
      return;
    }
    _refreshTimer = Timer.periodic(_refreshInterval, (_) {
      _refreshData();
    });
  }

  void _stopPeriodicRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  Future<void> _refreshData() async {
    try {
      await ref
          .read(employeeTrackingViewModelProvider.notifier)
          .refreshEmployeeTrackingData();
    } catch (_) {
      // Preserve last rendered data when periodic background refresh fails.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopPeriodicRefresh();
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final trackingState = ref.watch(employeeTrackingViewModelProvider);
    final stats = ref.watch(employeeStatsProvider);
    final isRefreshing = trackingState.value?.isRefreshing ?? false;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: _buildAppBar(t, isRefreshing),
      body: trackingState.when(
        data: (state) => _buildContent(state, stats, t),
        loading: () => _buildLoadingState(t),
        error: (error, _) => _buildErrorState(error.toString(), t),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(TerminalThemeContext t, bool isRefreshing) {
    return TerminalAppBar(
      title: 'Employee Tracking',
      centerTitle: false,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Center(
            heightFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: t.onPrimary, width: 1.25),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 6, height: 6, color: t.onPrimary),
                  const SizedBox(width: 6),
                  Text(
                    isRefreshing ? 'SYNCING' : 'GPS // LIVE',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.onPrimary,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          icon: Icon(Icons.refresh, color: t.onPrimary, size: 20),
          tooltip: 'Refresh',
          onPressed: _refreshData,
        ),
        IconButton(
          icon: Icon(Icons.filter_list, color: t.onPrimary, size: 20),
          tooltip: 'Filter',
          onPressed: _showFilterBottomSheet,
        ),
      ],
    );
  }

  Widget _buildTabBar(TerminalThemeContext t) {
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorColor: t.lime,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: t.lime,
        unselectedLabelColor: t.muted,
        labelStyle: t.mono(
          size: 11,
          weight: FontWeight.w800,
          letterSpacing: 0.7,
        ),
        unselectedLabelStyle: t.mono(
          size: 11,
          weight: FontWeight.w700,
          letterSpacing: 0.7,
        ),
        tabs: const [
          Tab(height: 44, text: 'OVERVIEW'),
          Tab(height: 44, text: 'EMPLOYEES'),
          Tab(height: 44, text: 'SHIFTS'),
        ],
      ),
    );
  }

  Widget _buildContent(
    EmployeeTrackingState state,
    Map<String, int> stats,
    TerminalThemeContext t,
  ) {
    return Column(
      children: [
        _buildTabBar(t),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refreshData,
            color: t.lime,
            backgroundColor: t.panel,
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(state, stats, t),
                _buildEmployeesTab(state, t),
                _buildShiftsTab(state, t),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewTab(
    EmployeeTrackingState state,
    Map<String, int> stats,
    TerminalThemeContext t,
  ) {
    final active = stats['active'] ?? 0;
    final onBreak = stats['onBreak'] ?? 0;
    final offline = stats['offline'] ?? 0;

    final liveEmployees =
        state.data.employees
            .where((e) => e.liveLatitude != null && e.liveLongitude != null)
            .toList()
          ..sort((a, b) {
            final aSeen =
                a.liveUpdatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bSeen =
                b.liveUpdatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bSeen.compareTo(aSeen);
          });

    final activeTelemetryCount = liveEmployees.isNotEmpty
        ? liveEmployees.length
        : (active + onBreak);

    final selectedFilterIndex = switch (state.selectedFilter) {
      WorkStatus.active => 1,
      WorkStatus.onBreak => 2,
      _ => 0,
    };

    final visibleWorkers = switch (state.selectedFilter) {
      WorkStatus.active =>
        state.data.employees
            .where((e) => e.status == WorkStatus.active)
            .toList(),
      WorkStatus.onBreak =>
        state.data.employees
            .where((e) => e.status == WorkStatus.onBreak)
            .toList(),
      _ => state.data.employees,
    };

    return SingleChildScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 3-column Live Shift KPI strip
          Row(
            children: [
              Expanded(
                child: _TrackingKpiTile(
                  label: 'ON SHIFT',
                  value: active.toString(),
                  accent: t.lime,
                  valueColor: t.lime,
                  t: t,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TrackingKpiTile(
                  label: 'IDLE',
                  value: onBreak.toString(),
                  accent: t.orange,
                  valueColor: t.orange,
                  t: t,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TrackingKpiTile(
                  label: 'OFF',
                  value: offline.toString(),
                  accent: t.line,
                  valueColor: t.muted,
                  t: t,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Live Telemetry Map panel
          _buildLiveTelemetryPanel(
            liveEmployees: liveEmployees,
            activeTelemetryCount: activeTelemetryCount,
            t: t,
          ),

          const SizedBox(height: 12),

          // Segmented status filter bar
          TerminalFilterBar(
            labels: const ['ALL', 'ON SHIFT', 'IDLE'],
            selectedIndex: selectedFilterIndex,
            onSelected: (index) {
              final nextFilter = switch (index) {
                1 => WorkStatus.active,
                2 => WorkStatus.onBreak,
                _ => null,
              };
              ref
                  .read(employeeTrackingViewModelProvider.notifier)
                  .setEmployeeFilter(nextFilter);
            },
          ),

          const SizedBox(height: 12),

          // Worker status list
          if (visibleWorkers.isEmpty)
            _buildCompactEmptyPanel(
              title: 'NO WORKERS MATCH FILTER',
              subtitle: state.isRefreshing
                  ? 'Synchronizing live telemetry...'
                  : 'No employee records match the selected status.',
              actionLabel: 'FORCE SYNC',
              onAction: _refreshData,
              t: t,
            )
          else
            Column(
              children: [
                for (var i = 0; i < visibleWorkers.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _buildWorkerStatusRow(visibleWorkers[i], t),
                ],
              ],
            ),

          const SizedBox(height: 18),

          // Quick actions matrix
          _buildQuickActionsSection(t),
        ],
      ),
    );
  }

  Widget _buildLiveTelemetryPanel({
    required List<EmployeeStatus> liveEmployees,
    required int activeTelemetryCount,
    required TerminalThemeContext t,
  }) {
    return Container(
      height: 196,
      decoration: BoxDecoration(
        color: t.bg,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (liveEmployees.isNotEmpty)
            _LiveZoneMap(employees: liveEmployees)
          else
            CustomPaint(
              painter: _TacticalGridPainter(
                gridColor: t.card,
                axisColor: t.line,
              ),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.gps_fixed, size: 14, color: t.lime),
                      const SizedBox(width: 8),
                      Text(
                        'NO LIVE GPS SIGNALS',
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w800,
                          color: t.text,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Top-left live telemetry overlay badge
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: t.panel,
                border: Border.all(color: t.line, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    color: liveEmployees.isNotEmpty ? t.lime : t.muted,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'LIVE TELEMETRY // $activeTelemetryCount ACTIVE',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (liveEmployees.isNotEmpty)
            Positioned(
              bottom: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Text(
                  '${liveEmployees.length} GPS PINS',
                  style: t
                      .mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.lime,
                        letterSpacing: 0.6,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWorkerStatusRow(
    EmployeeStatus employee,
    TerminalThemeContext t,
  ) {
    final isActive = employee.status == WorkStatus.active;
    final isIdle = employee.status == WorkStatus.onBreak;
    final stripeColor = isActive ? t.lime : (isIdle ? t.orange : t.muted);

    final avatarBg = isActive ? t.primaryContainer : t.panel;
    final avatarFg = isActive
        ? t.onPrimaryContainer
        : (isIdle ? t.orange : t.muted);

    final displayName = _safeDisplayName(employee.name);
    final siteLabel = _workerSiteLabel(employee);
    final hasGps =
        employee.liveLatitude != null && employee.liveLongitude != null;
    final statusBadgeText = switch (employee.status) {
      WorkStatus.active => hasGps ? 'GPS OK' : 'ACTIVE',
      WorkStatus.onBreak => 'IDLE',
      WorkStatus.offline => 'OFFLINE',
      WorkStatus.clockedOut => 'CLOCKED OUT',
    };
    final statusTextColor = isActive ? t.lime : (isIdle ? t.orange : t.muted);
    final metricColor = isIdle ? t.orange : (isActive ? t.text : t.muted);

    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => _showEmployeeDetails(employee),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: stripeColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        // Square monogram tile
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: avatarBg,
                            border: Border.all(color: t.line, width: 1),
                          ),
                          child: Text(
                            _initialsOf(displayName),
                            style: t.mono(
                              size: 12,
                              weight: FontWeight.w800,
                              color: avatarFg,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Name & site badge
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 14.5,
                                  weight: FontWeight.w700,
                                  color: t.text,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: t.panel,
                                  border: Border.all(color: t.line, width: 1),
                                ),
                                child: Text(
                                  siteLabel.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.mono(
                                    size: 10,
                                    weight: FontWeight.w700,
                                    color: t.muted,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Right telemetry readout & LED status
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formatHoursTelemetry(employee.hoursWorked),
                              style: t
                                  .mono(
                                    size: 12.5,
                                    weight: FontWeight.w800,
                                    color: metricColor,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  color: stripeColor,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  statusBadgeText,
                                  style: t.mono(
                                    size: 10,
                                    weight: FontWeight.w800,
                                    color: statusTextColor,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionsSection(TerminalThemeContext t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TerminalSectionBar(title: 'Actions', trailing: '04'),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildActionTile(
                title: 'ENROLL\nPERSONNEL',
                icon: Icons.person_add,
                background: t.lime,
                foreground: terminalInkOn(t.lime),
                border: t.lime,
                onTap: () => debugPrint('Enroll Personnel tapped'),
                t: t,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildActionTile(
                title: 'DEPLOY\nSHIFT',
                icon: Icons.schedule,
                background: t.card,
                foreground: t.text,
                border: t.orange,
                onTap: _navigateToAssignTab,
                t: t,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _buildActionTile(
                title: 'ARCHIVE\nREPORT',
                icon: Icons.archive,
                background: t.card,
                foreground: t.text,
                border: t.line,
                onTap: _exportReport,
                t: t,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildActionTile(
                title: 'CONFIG\nSYSTEM',
                icon: Icons.settings,
                background: t.panel,
                foreground: t.text,
                border: t.line,
                onTap: () => debugPrint('Config tapped'),
                t: t,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionTile({
    required String title,
    required IconData icon,
    required Color background,
    required Color foreground,
    required Color border,
    required VoidCallback onTap,
    required TerminalThemeContext t,
  }) {
    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: border, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: foreground, size: 20),
              const SizedBox(height: 10),
              Text(
                title,
                style: t.mono(
                  size: 11.5,
                  weight: FontWeight.w800,
                  color: foreground,
                  height: 1.15,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmployeesTab(
    EmployeeTrackingState state,
    TerminalThemeContext t,
  ) {
    final filteredEmployees = state.selectedFilter == null
        ? state.data.employees
        : state.data.employees
              .where((e) => e.status == state.selectedFilter)
              .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: TerminalSectionBar(
            title: 'Personnel Roster',
            trailing:
                '${filteredEmployees.length.toString().padLeft(2, '0')} SHOWN',
          ),
        ),
        EmployeeFilterChips(
          selectedFilter: state.selectedFilter,
          onFilterChanged: (filter) {
            ref
                .read(employeeTrackingViewModelProvider.notifier)
                .setEmployeeFilter(filter);
          },
          statusCounts: ref.watch(employeeStatusCountsProvider),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: filteredEmployees.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: _buildCompactEmptyPanel(
                      title: 'NO EMPLOYEES FOUND',
                      subtitle:
                          'Try another status filter or refresh telemetry.',
                      t: t,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: filteredEmployees.length,
                  itemBuilder: (context, index) {
                    final employee = filteredEmployees[index];
                    return EmployeeStatusCard(
                      employee: employee,
                      onTap: () => _showEmployeeDetails(employee),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildShiftsTab(EmployeeTrackingState state, TerminalThemeContext t) {
    if (state.data.shifts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            stripeColor: t.lime,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Icon(Icons.schedule, color: t.lime, size: 24),
                ),
                const SizedBox(height: 12),
                Text(
                  'NO SHIFTS SCHEDULED',
                  textAlign: TextAlign.center,
                  style: t.display(
                    size: 16,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Assign employees to shifts to see live coverage and activity.',
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: 'CREATE SHIFT',
                        onPressed: _navigateToAssignTab,
                        height: 44,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalActionButton(
                        label: 'REFRESH',
                        outlined: true,
                        onPressed: _refreshData,
                        height: 44,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      itemCount: state.data.shifts.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TerminalSectionBar(
              title: 'Shift Schedule',
              trailing:
                  '${state.data.shifts.length.toString().padLeft(2, '0')} TOTAL',
            ),
          );
        }
        return _buildShiftCard(state.data.shifts[index - 1], t);
      },
    );
  }

  Widget _buildShiftCard(ShiftDetail shift, TerminalThemeContext t) {
    final (accent, badgeLabel) = switch (shift.status) {
      ShiftStatus.scheduled => (t.cobalt, 'SCHEDULED'),
      ShiftStatus.inProgress => (t.lime, 'IN PROGRESS'),
      ShiftStatus.completed => (t.muted, 'COMPLETED'),
      ShiftStatus.cancelled => (t.error, 'CANCELLED'),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TerminalPanel(
        color: t.card,
        borderColor: t.line,
        stripeColor: accent,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    shift.title.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 15,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border.all(color: accent, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 6, height: 6, color: accent),
                      const SizedBox(width: 5),
                      Text(
                        badgeLabel,
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: t.text,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _safeDisplayName(shift.employeeName),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.display(
                size: 13.5,
                weight: FontWeight.w700,
                color: t.text,
              ),
            ),
            if (shift.clientName != null && shift.clientName!.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  'CLIENT: ${shift.clientName!.trim().toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: t.line, width: 1)),
              ),
              child: Row(
                children: [
                  Icon(Icons.access_time, size: 14, color: t.muted),
                  const SizedBox(width: 6),
                  Text(
                    '${_formatTime(shift.startTime)} - ${_formatTime(shift.endTime)}',
                    style: t
                        .mono(size: 11, weight: FontWeight.w700, color: t.text)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  if (shift.location != null &&
                      shift.location!.trim().isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        shift.location!.trim().toUpperCase(),
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w600,
                          color: t.muted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactEmptyPanel({
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
    required TerminalThemeContext t,
  }) {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      stripeColor: t.lime,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: t.display(
              size: 14.5,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            TerminalActionButton(
              label: actionLabel,
              outlined: true,
              height: 40,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingState(TerminalThemeContext t) {
    return Center(
      child: TerminalPanel(
        color: t.panel,
        borderColor: t.line,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: t.lime),
            ),
            const SizedBox(height: 12),
            Text(
              'LOADING TELEMETRY DATA...',
              style: t.mono(
                size: 11,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String error, TerminalThemeContext t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TerminalNoticeBanner(
              message: error,
              isError: true,
              label: 'SYNC ERR',
            ),
            const SizedBox(height: 12),
            TerminalActionButton(
              label: 'RETRY SYNC',
              icon: Icons.refresh,
              onPressed: _refreshData,
            ),
          ],
        ),
      ),
    );
  }

  void _showEmployeeDetails(EmployeeStatus employee) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final t = TerminalTheme.forContext(sheetContext);
        final shifts = ref
            .read(employeeTrackingViewModelProvider.notifier)
            .getEmployeeShifts(employee.id);
        final coords = _formatCoordinates(employee);
        final lastSeen = _formatLastSeen(
          employee.liveUpdatedAt ?? employee.lastSeen,
        );

        return Container(
          height: MediaQuery.of(sheetContext).size.height * 0.72,
          decoration: BoxDecoration(
            color: t.bg,
            borderRadius: BorderRadius.zero,
            border: Border.all(color: t.line, width: 2),
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border(bottom: BorderSide(color: t.line, width: 1.5)),
                ),
                child: Row(
                  children: [
                    Container(width: 4, height: 16, color: t.lime),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _safeDisplayName(employee.name).toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 15,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: t.text, size: 20),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      EmployeeStatusCard(employee: employee, showDetails: true),
                      const SizedBox(height: 12),
                      TerminalPanel(
                        color: t.panel,
                        borderColor: t.line,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'LAST SEEN: ${lastSeen.toUpperCase()}',
                              style: t.mono(
                                size: 10.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.6,
                              ),
                            ),
                            if (coords != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                coords,
                                style: t
                                    .mono(
                                      size: 10.5,
                                      weight: FontWeight.w700,
                                      color: t.lime,
                                      letterSpacing: 0.5,
                                    )
                                    .copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TerminalSectionBar(
                        title: 'Recent Shifts',
                        trailing:
                            '${shifts.length.toString().padLeft(2, '0')} ITEMS',
                      ),
                      const SizedBox(height: 10),
                      if (shifts.isEmpty)
                        _buildCompactEmptyPanel(
                          title: 'NO SHIFTS LOGGED',
                          subtitle: 'No shifts are linked to this worker yet.',
                          t: t,
                        )
                      else
                        ...shifts.map((shift) => _buildShiftCard(shift, t)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final t = TerminalTheme.forContext(sheetContext);
        return Container(
          padding: EdgeInsets.fromLTRB(
            14,
            14,
            14,
            18 + MediaQuery.of(sheetContext).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: t.panel,
            borderRadius: BorderRadius.zero,
            border: Border.all(color: t.line, width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TerminalSectionBar(title: 'Filter Options'),
              const SizedBox(height: 12),
              EmployeeFilterChips(
                selectedFilter: ref
                    .read(employeeTrackingViewModelProvider)
                    .value
                    ?.selectedFilter,
                onFilterChanged: (filter) {
                  ref
                      .read(employeeTrackingViewModelProvider.notifier)
                      .setEmployeeFilter(filter);
                  Navigator.pop(sheetContext);
                },
                statusCounts: ref.read(employeeStatusCountsProvider),
              ),
            ],
          ),
        );
      },
    );
  }

  void _exportReport() {
    final t = TerminalTheme.forContext(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context)!.exportComingSoon.toUpperCase(),
          style: t.mono(
            size: 11,
            weight: FontWeight.w800,
            color: t.text,
            letterSpacing: 0.6,
          ),
        ),
        backgroundColor: t.panel,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: t.cobalt, width: 1.5),
        ),
      ),
    );
  }

  Future<void> _navigateToAssignTab() async {
    final sharedPrefs = SharedPreferencesUtils();
    await sharedPrefs.init();

    final userEmail =
        await sharedPrefs.getUserEmailFromSharedPreferences() ?? '';
    final role = sharedPrefs.getRole() ?? UserRole.admin;
    final organizationId = sharedPrefs.getOrganizationId() ?? '';
    final organizationName = sharedPrefs.getString('organizationName') ?? '';
    final organizationCode = sharedPrefs.getOrganizationCode() ?? '';

    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      Routes.bottomNavBar,
      (route) => false,
      arguments: {
        'email': userEmail,
        'role': role,
        'organizationId': organizationId,
        'organizationName': organizationName,
        'organizationCode': organizationCode,
        'initialIndex': role == UserRole.admin ? 1 : 0,
      },
    );
  }

  String _safeDisplayName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.contains('@')) return 'Employee';
    return trimmed;
  }

  String _initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isEmpty) return '??';
    return parts.first
        .substring(0, parts.first.length >= 2 ? 2 : 1)
        .toUpperCase();
  }

  String _workerSiteLabel(EmployeeStatus employee) {
    if (employee.liveClientName != null &&
        employee.liveClientName!.trim().isNotEmpty) {
      return employee.liveClientName!.trim();
    }
    if (employee.currentLocation != null &&
        employee.currentLocation!.trim().isNotEmpty) {
      return employee.currentLocation!.trim();
    }
    return 'LOCATION PENDING';
  }

  String _formatHoursTelemetry(double hours) {
    final safeHours = hours < 0 ? 0.0 : hours;
    final totalMinutes = (safeHours * 60).round();
    final hh = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final mm = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$hh:$mm HRS';
  }

  String _formatLastSeen(DateTime? lastSeen) {
    if (lastSeen == null) return 'No check-in';
    final now = DateTime.now();
    final diff = now.difference(lastSeen);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  String? _formatCoordinates(EmployeeStatus employee) {
    final lat = employee.liveLatitude;
    final lng = employee.liveLongitude;
    if (lat == null || lng == null) return null;
    return 'LAT ${lat.toStringAsFixed(4)} • LNG ${lng.toStringAsFixed(4)}';
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}

class _TrackingKpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final Color valueColor;
  final TerminalThemeContext t;

  const _TrackingKpiTile({
    required this.label,
    required this.value,
    required this.accent,
    required this.valueColor,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(height: 3, width: double.infinity, color: accent),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: t
                      .mono(
                        size: 24,
                        weight: FontWeight.w800,
                        color: valueColor,
                      )
                      .copyWith(
                        height: 1.0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TacticalGridPainter extends CustomPainter {
  final Color gridColor;
  final Color axisColor;

  _TacticalGridPainter({required this.gridColor, required this.axisColor});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;

    const step = 24.0;
    for (double x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      axisPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.33, 0),
      Offset(size.width * 0.33, size.height),
      axisPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.75, 0),
      Offset(size.width * 0.75, size.height),
      axisPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _TacticalGridPainter oldDelegate) {
    return oldDelegate.gridColor != gridColor ||
        oldDelegate.axisColor != axisColor;
  }
}

class _LiveZoneMap extends StatefulWidget {
  final List<EmployeeStatus> employees;

  const _LiveZoneMap({required this.employees});

  @override
  State<_LiveZoneMap> createState() => _LiveZoneMapState();
}

class _LiveZoneMapState extends State<_LiveZoneMap> {
  google_maps.GoogleMapController? _googleController;

  @override
  void didUpdateWidget(covariant _LiveZoneMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.employees, widget.employees)) {
      _fitMarkers();
    }
  }

  @override
  void dispose() {
    _googleController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.employees.isEmpty) {
      return const SizedBox.shrink();
    }

    final center = _computeCenter();
    final t = TerminalTheme.forContext(context);

    return DecoratedBox(
      decoration: BoxDecoration(color: t.bg),
      child: defaultTargetPlatform == TargetPlatform.iOS
          ? _buildAppleMap(center)
          : _buildGoogleMap(center),
    );
  }

  Widget _buildGoogleMap(google_maps.LatLng center) {
    final markers = widget.employees
        .where((e) => e.liveLatitude != null && e.liveLongitude != null)
        .map(
          (employee) => google_maps.Marker(
            markerId: google_maps.MarkerId(
              employee.id.isNotEmpty ? employee.id : employee.name,
            ),
            position: google_maps.LatLng(
              employee.liveLatitude!,
              employee.liveLongitude!,
            ),
            infoWindow: google_maps.InfoWindow(
              title: employee.name,
              snippet: employee.liveClientName ?? employee.currentLocation,
            ),
          ),
        )
        .toSet();

    return google_maps.GoogleMap(
      initialCameraPosition: google_maps.CameraPosition(
        target: center,
        zoom: 14,
      ),
      markers: markers,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      liteModeEnabled: false,
      onMapCreated: (controller) {
        _googleController = controller;
        _fitMarkers();
      },
    );
  }

  Widget _buildAppleMap(google_maps.LatLng center) {
    final annotations = widget.employees
        .where((e) => e.liveLatitude != null && e.liveLongitude != null)
        .map(
          (employee) => apple_maps.Annotation(
            annotationId: apple_maps.AnnotationId(
              employee.id.isNotEmpty ? employee.id : employee.name,
            ),
            position: apple_maps.LatLng(
              employee.liveLatitude!,
              employee.liveLongitude!,
            ),
          ),
        )
        .toSet();

    return apple_maps.AppleMap(
      initialCameraPosition: apple_maps.CameraPosition(
        target: apple_maps.LatLng(center.latitude, center.longitude),
        zoom: 14,
      ),
      annotations: annotations,
      myLocationEnabled: false,
    );
  }

  google_maps.LatLng _computeCenter() {
    if (widget.employees.isEmpty) {
      return const google_maps.LatLng(-37.8136, 144.9631);
    }

    double latSum = 0;
    double lngSum = 0;
    int count = 0;

    for (final employee in widget.employees) {
      final lat = employee.liveLatitude;
      final lng = employee.liveLongitude;
      if (lat == null || lng == null) continue;
      latSum += lat;
      lngSum += lng;
      count += 1;
    }

    if (count == 0) {
      return const google_maps.LatLng(-37.8136, 144.9631);
    }

    return google_maps.LatLng(latSum / count, lngSum / count);
  }

  void _fitMarkers() {
    if (_googleController == null || widget.employees.isEmpty) return;

    final liveEmployees = widget.employees
        .where((e) => e.liveLatitude != null && e.liveLongitude != null)
        .toList();
    if (liveEmployees.isEmpty) return;

    if (liveEmployees.length == 1) {
      _googleController?.animateCamera(
        google_maps.CameraUpdate.newLatLngZoom(
          google_maps.LatLng(
            liveEmployees.first.liveLatitude!,
            liveEmployees.first.liveLongitude!,
          ),
          15,
        ),
      );
      return;
    }

    double minLat = liveEmployees.first.liveLatitude!;
    double maxLat = liveEmployees.first.liveLatitude!;
    double minLng = liveEmployees.first.liveLongitude!;
    double maxLng = liveEmployees.first.liveLongitude!;

    for (final employee in liveEmployees) {
      minLat = employee.liveLatitude! < minLat
          ? employee.liveLatitude!
          : minLat;
      maxLat = employee.liveLatitude! > maxLat
          ? employee.liveLatitude!
          : maxLat;
      minLng = employee.liveLongitude! < minLng
          ? employee.liveLongitude!
          : minLng;
      maxLng = employee.liveLongitude! > maxLng
          ? employee.liveLongitude!
          : maxLng;
    }

    final bounds = google_maps.LatLngBounds(
      southwest: google_maps.LatLng(minLat, minLng),
      northeast: google_maps.LatLng(maxLat, maxLng),
    );

    _googleController?.animateCamera(
      google_maps.CameraUpdate.newLatLngBounds(bounds, 48),
    );
  }
}
