import 'dart:async';
import 'dart:typed_data';

import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/core/services/timer_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/admin/views/bank_details_view.dart';
import 'package:carenest/app/features/clockInandOut/views/clockInAndOut_view.dart';
import 'package:carenest/app/features/expenses/views/expense_management_view.dart';
import 'package:carenest/app/features/home/models/home_dashboard_data.dart';
import 'package:carenest/app/features/home/viewmodels/home_viewmodel.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/Appointment/views/client_appointment_details_view.dart';
import 'package:carenest/app/features/realtime_portal/views/secure_messaging_view.dart';
import 'package:carenest/app/services/reminder/reminder_provider.dart';
import 'package:carenest/app/services/geofence/geofence_provider.dart';
import 'package:carenest/app/services/geofence/geofence_service.dart';
import 'package:carenest/app/features/requests/views/shift_exchange_view.dart';
import 'package:carenest/app/features/earnings/views/earnings_dashboard_view.dart';
import 'package:carenest/app/features/payroll/views/payslips_view.dart';
import 'package:carenest/app/features/settings/views/superannuation_settings_view.dart';
import 'package:carenest/app/features/availability/views/employee_availability_view.dart';
import 'package:carenest/app/features/leave/views/leave_tracker_view.dart';
import 'package:carenest/app/features/training_compliance/views/training_compliance_hub_view.dart';
import 'package:carenest/app/features/mileage/views/mileage_tracker_view.dart';
import 'package:carenest/app/features/notifications/views/notification_settings_view.dart';
import 'package:carenest/app/features/offline/views/offline_sync_dashboard.dart';
import 'package:carenest/app/core/providers/connectivity_providers.dart';
import 'package:carenest/app/features/teams/models/team_models.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

class EmployeeHomeView extends ConsumerStatefulWidget {
  final String email;
  final Uint8List? photoData;
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;

  /// Switches the shell to the Settings tab (the HUD avatar button).
  final VoidCallback? onOpenSettings;

  const EmployeeHomeView({
    super.key,
    required this.email,
    this.photoData,
    this.organizationId,
    this.organizationName,
    this.organizationCode,
    this.onOpenSettings,
  });

  @override
  ConsumerState<EmployeeHomeView> createState() => _EmployeeHomeViewState();
}

class _EmployeeHomeViewState extends ConsumerState<EmployeeHomeView> {
  ColorScheme get _colorScheme => Theme.of(context).colorScheme;

  Timer? _broadcastPollTimer;
  dynamic eml;
  var initialData = {};

  // Bank details state
  bool _bankDetailsLoading = false;
  bool _hasBankDetails = false;
  Map<String, dynamic>? _bankDetails;

  @override
  void dispose() {
    _broadcastPollTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(photoDataProvider.notifier).fetchPhotoData(widget.email);
    });
    _initializeData();
    _startBroadcastPolling();
  }

  /// Poll active broadcasts and recompute shift statuses every 15 seconds
  /// so emergency alerts and shift badges update without manual refresh.
  /// Skipped while offline so the timer doesn't hammer a dead connection.
  void _startBroadcastPolling() {
    _broadcastPollTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!mounted) return;
      if ((ref.read(isOnlineProvider).value ?? true) == false) return;
      ref.read(homeViewModelProvider.notifier).pollBroadcasts();
      ref.read(homeViewModelProvider.notifier).recomputeShiftStatuses();
    });
  }

  Future<void> _initializeData() async {
    try {
      final photoDataNotifier = ref.read(photoDataProvider.notifier);
      await photoDataNotifier.fetchPhotoData(widget.email);

      await getInitData();
      await _loadEmployeeBankDetails();

      // Load home dashboard data using ViewModel
      await ref
          .read(homeViewModelProvider.notifier)
          .loadDashboard(widget.email);
    } catch (e) {
      debugPrint('Error initializing data: $e');
    }
  }

  Future<void> _loadEmployeeBankDetails() async {
    setState(() {
      _bankDetailsLoading = true;
    });
    try {
      final apiMethod = ref.read(apiMethodProvider);
      final response = await apiMethod.getBankDetails();
      if (response['success'] == true && response['data'] is Map) {
        setState(() {
          _bankDetails = Map<String, dynamic>.from(response['data'] as Map);
          _hasBankDetails = true;
        });
      } else {
        setState(() {
          _hasBankDetails = false;
        });
      }
    } catch (e) {
      setState(() {
        _hasBankDetails = false;
      });
    } finally {
      setState(() {
        _bankDetailsLoading = false;
      });
    }
  }

  Future<dynamic> getInitData() async {
    try {
      final apiMethod = ref.read(apiMethodProvider);
      initialData = await apiMethod.getInitData(widget.email);
      setState(() {
        eml = initialData;
      });
      return initialData;
    } catch (e) {
      debugPrint('Error fetching initial data: $e');
    }
  }

  DateTime? _parseDateTime(dynamic date, dynamic time) {
    try {
      if (date == null || time == null) return null;

      String dateStr = date.toString().trim();
      String timeStr = time.toString().trim();

      DateTime parsedDate;
      if (dateStr.contains('-')) {
        parsedDate = DateTime.parse(dateStr);
      } else if (dateStr.contains('/')) {
        final parts = dateStr.split('/');
        if (parts.length == 3) {
          parsedDate = DateTime(
            int.parse(parts[2]),
            int.parse(parts[0]),
            int.parse(parts[1]),
          );
        } else {
          try {
            // Try DD/MM/YYYY fallback
            parsedDate = DateTime(
              int.parse(parts[2]),
              int.parse(parts[1]),
              int.parse(parts[0]),
            );
          } catch (e) {
            return null;
          }
        }
      } else {
        return null;
      }

      TimeOfDay parsedTime;
      if (timeStr.contains(':')) {
        final timeParts = timeStr.split(':');
        if (timeParts.length >= 2) {
          try {
            int hour = int.parse(timeParts[0].trim());
            String minutePart = timeParts[1].replaceAll(RegExp(r'[^0-9]'), '');
            int minute = minutePart.isNotEmpty ? int.parse(minutePart) : 0;

            if (timeStr.toUpperCase().contains('PM') && hour != 12) {
              hour += 12;
            } else if (timeStr.toUpperCase().contains('AM') && hour == 12) {
              hour = 0;
            }
            parsedTime = TimeOfDay(hour: hour, minute: minute);
          } catch (e) {
            return null;
          }
        } else {
          return null;
        }
      } else {
        return null;
      }

      return DateTime(
        parsedDate.year,
        parsedDate.month,
        parsedDate.day,
        parsedTime.hour,
        parsedTime.minute,
      );
    } catch (e) {
      return null;
    }
  }

  /// Schedule shift reminders for upcoming appointments.
  void _scheduleAppointmentReminders(List<Map<String, dynamic>> appointments) {
    try {
      final reminderScheduler = ref.read(reminderSchedulerProvider);

      for (final appointment in appointments) {
        // Extract schedule data
        final scheduleList = appointment['schedule'] as List?;
        if (scheduleList == null || scheduleList.isEmpty) continue;

        final schedule = scheduleList[0];
        final shiftStartTime = _parseDateTime(
          schedule['date'],
          schedule['startTime'],
        );

        if (shiftStartTime == null) continue;

        // Extract client name
        final clientName =
            appointment['clientFirstName']?.toString() ??
            appointment['clientName']?.toString() ??
            'Client';

        // Extract appointment ID (try multiple possible fields)
        final appointmentId =
            appointment['_id']?.toString() ??
            appointment['id']?.toString() ??
            '${appointment.hashCode}';

        // Extract client address if available
        final clientAddress = appointment['clientAddress']?.toString();

        // Schedule reminders
        reminderScheduler.scheduleShiftReminders(
          appointmentId: appointmentId,
          clientName: clientName,
          shiftStartTime: shiftStartTime,
          userEmail: widget.email,
          clientAddress: clientAddress,
        );
      }

      debugPrint(
        'HomeView: Scheduled reminders for ${appointments.length} appointments',
      );
    } catch (e) {
      debugPrint('HomeView: Error scheduling reminders: $e');
    }
  }

  /// Register geofences for upcoming appointments with valid location data
  Future<void> _registerGeofences(
    List<Map<String, dynamic>> appointments,
  ) async {
    try {
      final geofenceService = ref.read(geofenceServiceProvider);
      final isEnabled = await geofenceService.isGeofencingEnabled();

      if (!isEnabled) return;

      for (final appointment in appointments) {
        // Extract schedule data
        final scheduleList = appointment['schedule'] as List?;
        if (scheduleList == null || scheduleList.isEmpty) continue;

        final schedule = scheduleList[0];
        final shiftStartTime = _parseDateTime(
          schedule['date'],
          schedule['startTime'],
        );

        if (shiftStartTime == null) continue;

        // Only register for upcoming shifts (e.g. within next 24 hours)
        final now = DateTime.now();
        if (shiftStartTime.isBefore(now) ||
            shiftStartTime.difference(now).inHours > 24) {
          continue;
        }

        // Extract location data
        final clientLat = double.tryParse(
          appointment['clientLatitude']?.toString() ?? '',
        );
        final clientLng = double.tryParse(
          appointment['clientLongitude']?.toString() ?? '',
        );

        if (clientLat == null || clientLng == null) continue;

        final clientId = appointment['clientId']?.toString() ?? '';
        final clientName =
            appointment['clientFirstName']?.toString() ??
            appointment['clientName']?.toString() ??
            'Client';
        final appointmentId =
            appointment['_id']?.toString() ??
            appointment['id']?.toString() ??
            '';

        await geofenceService.registerGeofence(
          GeofenceLocation(
            clientId: clientId,
            clientName: clientName,
            latitude: clientLat,
            longitude: clientLng,
            appointmentId: appointmentId,
            shiftStartTime: shiftStartTime,
          ),
        );
      }

      // If we have geofences and enabled, ensure monitoring is active
      if (geofenceService.activeGeofences.isNotEmpty &&
          !geofenceService.isMonitoring) {
        // Initialize monitoring if not already active
        initializeGeofenceMonitoring(ref);
      }
    } catch (e) {
      debugPrint('Error registering geofences: $e');
    }
  }

  Future<void> _refreshData() async {
    try {
      await _initializeData();
      await ref
          .read(homeViewModelProvider.notifier)
          .refreshSilently(widget.email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.dataRefreshedSuccess),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error refreshing data: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Build — "Dark Kinetic Terminal" (employee dashboard only)
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    String displayUserName = 'User';
    if (eml != null && eml is Map) {
      displayUserName = (eml['firstName'] ?? 'User').toString();
    }

    final homeState = ref.watch(homeViewModelProvider);
    final timerService = ref.watch(timerServiceProvider);
    final isOnline = ref.watch(isOnlineProvider).value ?? true;
    final userId = ref.watch(userIdProvider);

    // Trigger shift status recompute whenever the timer ticks
    ref.listen<TimerService>(timerServiceProvider, (prev, next) {
      ref.read(homeViewModelProvider.notifier).recomputeShiftStatuses();
    });

    // Side effects for reminders and geofencing
    ref.listen<AsyncValue<HomeDashboardData>>(homeViewModelProvider, (
      previous,
      next,
    ) {
      if (next.hasValue) {
        final data = next.value!;
        if (data.upcomingAppointments.isNotEmpty) {
          _scheduleAppointmentReminders(data.upcomingAppointments);
          _registerGeofences(data.upcomingAppointments);
        }
      }
    });

    return Scaffold(
      backgroundColor: TerminalTheme.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refreshData,
          color: TerminalTheme.lime,
          backgroundColor: TerminalTheme.panel,
          strokeWidth: 3,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHudBar(
                  context,
                  displayUserName: displayUserName,
                  isOnline: isOnline,
                ),
                const SizedBox(height: 12),
                _buildTelemetryHero(
                  context,
                  displayUserName: displayUserName,
                  userId: userId,
                  timerService: timerService,
                  homeState: homeState,
                ),
                const SizedBox(height: 16),
                homeState.when(
                  data: (data) {
                    final currentUserId = ref.watch(userIdProvider);
                    final unacknowledged = data.activeBroadcasts.where((b) {
                      if (currentUserId == null) return true;
                      return !b.acknowledgments.contains(currentUserId);
                    }).toList();
                    return unacknowledged.isNotEmpty
                        ? _buildEmergencyBanners(context, unacknowledged)
                        : const SizedBox.shrink();
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                _buildUpcomingShiftsSection(context, homeState),
                const SizedBox(height: 18),
                _buildCommandKeypad(context, homeState),
                const SizedBox(height: 18),
                _buildSettingsPanel(context, isOnline: isOnline),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HUD top bar
  // ---------------------------------------------------------------------------

  String _orgInitials() {
    final name = (widget.organizationName ?? '').trim();
    if (name.isEmpty) return 'CN';
    final words = name
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.length == 1) {
      final w = words.first;
      return w.substring(0, w.length >= 3 ? 3 : w.length).toUpperCase();
    }
    return words.take(3).map((w) => w[0]).join().toUpperCase();
  }

  Widget _buildHudBar(
    BuildContext context, {
    required String displayUserName,
    required bool isOnline,
  }) {
    final trimmed = displayUserName.trim();
    final initial = trimmed.isEmpty ? 'U' : trimmed[0].toUpperCase();
    return Container(
      decoration: TerminalTheme.panelDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          const _BlinkLed(),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${_orgInitials()} // TERMINAL',
              style: TerminalTheme.mono(size: 11, letterSpacing: 1.2),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          _HudChip(
            label: isOnline ? 'SYNC: OK' : 'SYNC: OFF',
            color: isOnline ? TerminalTheme.lime : TerminalTheme.orange,
            onTap: _openOfflineMode,
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Open settings',
            child: InkWell(
              onTap: widget.onOpenSettings,
              child: Container(
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                color: TerminalTheme.lime,
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: TerminalTheme.mono(size: 13, color: TerminalTheme.bg),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Telemetry hero + segmented clock-in deck
  // ---------------------------------------------------------------------------

  static String _formatClock(int totalSeconds) {
    final s = totalSeconds < 0 ? 0 : totalSeconds;
    final h = (s ~/ 3600).toString().padLeft(2, '0');
    final m = ((s % 3600) ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$h:$m:$sec';
  }

  Map<String, dynamic>? _activeAppointmentFor(
    List<Map<String, dynamic>> appointments,
    TimerService timer,
  ) {
    if (!timer.isRunning) return null;
    for (final a in appointments) {
      if (a['clientEmail']?.toString() == timer.timerClientEmail) return a;
    }
    for (final a in appointments) {
      final s = a['_shiftStatus']?.toString();
      if (s == 'in_progress' || s == 'overtime') return a;
    }
    return null;
  }

  int _activeShiftSegments(
    Map<String, dynamic>? appointment,
    TimerService timer,
  ) {
    if (appointment == null || !timer.isRunning) return 0;
    final schedule = appointment['schedule'];
    if (schedule is! List || schedule.isEmpty || schedule.first is! Map) {
      return 0;
    }
    final first = schedule.first as Map;
    final start = _parseDateTime(first['date'], first['startTime']);
    var end = _parseDateTime(first['date'], first['endTime']);
    if (start == null || end == null) return 0;
    if (!end.isAfter(start)) end = end.add(const Duration(days: 1));
    final total = end.difference(start).inSeconds;
    if (total <= 0) return 0;
    final fraction = (timer.elapsedSeconds / total).clamp(0.0, 1.0);
    return (fraction * 6).round().clamp(0, 6);
  }

  Widget _buildTelemetryHero(
    BuildContext context, {
    required String displayUserName,
    required String? userId,
    required TimerService timerService,
    required AsyncValue<HomeDashboardData> homeState,
  }) {
    final running = timerService.isRunning;
    final dateLabel = DateFormat('EEE d MMM').format(DateTime.now()).toUpperCase();
    final appointments =
        homeState.value?.upcomingAppointments ?? const <Map<String, dynamic>>[];
    final active = _activeAppointmentFor(appointments, timerService);
    final filled = _activeShiftSegments(active, timerService);
    final shortId = (userId != null && userId.length >= 4)
        ? userId.substring(userId.length - 4).toUpperCase()
        : '----';
    final clock = _formatClock(running ? timerService.elapsedSeconds : 0);

    return Container(
      decoration: TerminalTheme.panelDecoration(
        border: TerminalTheme.lime,
        width: 1.5,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$dateLabel • ${running ? 'SESSION ACTIVE' : 'SHIFT READY'}',
                  style: TerminalTheme.mono(
                    size: 11,
                    color: TerminalTheme.lime,
                    letterSpacing: 1.4,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'ID: $shortId',
                style: TerminalTheme.mono(size: 11, color: TerminalTheme.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'HELLO, ${displayUserName.toUpperCase()}',
            style: TerminalTheme.display(
              size: 26,
              weight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(6, (i) {
              return Expanded(
                child: Container(
                  height: 5,
                  margin: EdgeInsets.only(right: i == 5 ? 0 : 4),
                  color: i < filled ? TerminalTheme.lime : TerminalTheme.line,
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: TerminalTheme.bg,
              border: Border.all(color: TerminalTheme.line),
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        running ? 'SESSION ACTIVE' : 'ELAPSED SHIFT TIME',
                        style: TerminalTheme.mono(
                          size: 11,
                          weight: FontWeight.w500,
                          color: TerminalTheme.muted,
                          letterSpacing: 0.6,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        clock,
                        style: TerminalTheme.mono(
                          size: 24,
                          color: TerminalTheme.lime,
                        ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _HudButton(
                  label: running ? 'CLOCK OUT' : 'CLOCK IN',
                  icon: running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  color: running ? TerminalTheme.orange : TerminalTheme.lime,
                  onTap: running ? _openActiveShift : _openTimeClock,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Upcoming shifts — horizontal snap deck
  // ---------------------------------------------------------------------------

  Widget _sectionLabel(String text) => Text(
    text,
    style: TerminalTheme.mono(
      size: 11,
      color: TerminalTheme.muted,
      letterSpacing: 1.2,
    ),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );

  Widget _buildUpcomingShiftsSection(
    BuildContext context,
    AsyncValue<HomeDashboardData> homeState,
  ) {
    return homeState.when(
      data: (data) {
        final appointments = data.upcomingAppointments;
        final count = appointments.length.toString().padLeft(2, '0');
        if (appointments.isEmpty) {
          if (data.shiftsUnavailable) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sectionLabel('UPCOMING SHIFTS [--]'),
                const SizedBox(height: 8),
                _TerminalNotice(
                  icon: Icons.cloud_off_outlined,
                  color: TerminalTheme.orange,
                  title: AppLocalizations.of(context)!.errorLoadingDashboard,
                  message:
                      data.shiftsErrorMessage ??
                      AppLocalizations.of(context)!.noUpcomingShiftsMessage,
                  actionLabel: AppLocalizations.of(context)!.retryButton,
                  onAction: () => ref
                      .read(homeViewModelProvider.notifier)
                      .loadDashboard(widget.email),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sectionLabel('UPCOMING SHIFTS [00]'),
              const SizedBox(height: 8),
              _TerminalNotice(
                icon: Icons.calendar_today_outlined,
                color: TerminalTheme.lime,
                title: AppLocalizations.of(context)!.noUpcomingAppointments,
                message: AppLocalizations.of(context)!.noUpcomingShiftsMessage,
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.isStale) ...[
              _buildStaleBanner(context, data.lastSyncedAt),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(child: _sectionLabel('UPCOMING SHIFTS [$count]')),
                const SizedBox(width: 8),
                Text(
                  'SWIPE →',
                  style: TerminalTheme.mono(size: 11, color: TerminalTheme.lime),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 132,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: appointments.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) =>
                    _buildShiftCard(context, appointments[index], index),
              ),
            ),
          ],
        );
      },
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionLabel('UPCOMING SHIFTS [..]'),
          const SizedBox(height: 8),
          _buildTerminalSkeleton(),
        ],
      ),
      error: (e, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _sectionLabel('UPCOMING SHIFTS [--]'),
          const SizedBox(height: 8),
          _TerminalNotice(
            icon: Icons.error_outline,
            color: TerminalTheme.orange,
            title: AppLocalizations.of(context)!.errorLoadingDashboard,
            message: e.toString(),
            actionLabel: AppLocalizations.of(context)!.retryButton,
            onAction: () =>
                ref.read(homeViewModelProvider.notifier).loadDashboard(widget.email),
          ),
        ],
      ),
    );
  }

  Widget _buildShiftCard(
    BuildContext context,
    Map<String, dynamic> appointment,
    int index,
  ) {
    Map<String, dynamic>? clientDetails;
    final rawDetails = appointment['clientDetails'];
    if (rawDetails is Map) {
      clientDetails = Map<String, dynamic>.from(rawDetails);
    } else if (rawDetails is List && rawDetails.isNotEmpty && rawDetails.first is Map) {
      clientDetails = Map<String, dynamic>.from(rawDetails.first as Map);
    }

    String clientName = appointment['clientName']?.toString() ?? '';
    if (clientName.isEmpty && clientDetails != null) {
      clientName =
          clientDetails['clientName']?.toString() ??
          '${clientDetails['clientFirstName'] ?? ''} ${clientDetails['clientLastName'] ?? ''}'
              .trim();
    }
    if (clientName.isEmpty) {
      clientName =
          '${appointment['clientFirstName'] ?? ''} ${appointment['clientLastName'] ?? ''}'
              .trim();
    }
    if (clientName.isEmpty) clientName = 'Client';

    String date = '';
    String time = '';
    final schedule = appointment['schedule'];
    if (schedule is List && schedule.isNotEmpty && schedule.first is Map) {
      final first = schedule.first as Map;
      date = first['date']?.toString() ?? '';
      time = '${first['startTime'] ?? ''} - ${first['endTime'] ?? ''}';
    }
    final status = appointment['_shiftStatus']?.toString();
    final badgeColors = [
      TerminalTheme.cobalt,
      TerminalTheme.orange,
      TerminalTheme.lime,
    ];
    final badgeBg = badgeColors[index % badgeColors.length];
    final badgeFg = badgeBg == TerminalTheme.lime
        ? TerminalTheme.bg
        : Colors.white;

    return SizedBox(
      width: 230,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openShiftDetails(appointment),
          child: Container(
            decoration: TerminalTheme.tileDecoration(),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      color: badgeBg,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      child: Text(
                        date.toUpperCase(),
                        style: TerminalTheme.mono(size: 11, color: badgeFg),
                        maxLines: 1,
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.arrow_outward,
                      size: 16,
                      color: TerminalTheme.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  clientName.toUpperCase(),
                  style: TerminalTheme.display(size: 16, weight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  time,
                  style: TerminalTheme.mono(size: 12, color: TerminalTheme.lime),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (status == 'in_progress' || status == 'overtime') ...[
                  const SizedBox(height: 6),
                  Text(
                    status == 'overtime' ? 'OVERTIME' : 'IN PROGRESS',
                    style: TerminalTheme.mono(
                      size: 10,
                      color: TerminalTheme.orange,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openShiftDetails(Map<String, dynamic> appointment) {
    final clientEmail = appointment['clientEmail']?.toString() ?? '';
    if (clientEmail.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: TerminalTheme.panel,
          content: Text(
            AppLocalizations.of(context)!.clientDetailsUnavailable,
            style: TerminalTheme.mono(size: 12, color: TerminalTheme.text),
          ),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ClientAndAppointmentDetails(
          userEmail: widget.email,
          clientEmail: clientEmail,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Command keypad
  // ---------------------------------------------------------------------------

  Widget _buildCommandKeypad(
    BuildContext context,
    AsyncValue<HomeDashboardData> homeState,
  ) {
    final hasActiveShift =
        homeState.value?.upcomingAppointments.any((appt) {
          final s = appt['_shiftStatus']?.toString();
          return s == 'in_progress' || s == 'overtime';
        }) ??
        false;

    final tiles = <Widget>[
      _KeypadTile(
        label: 'TIME CLOCK',
        icon: Icons.timer_outlined,
        iconColor: TerminalTheme.lime,
        onTap: _openTimeClock,
      ),
      _KeypadTile(
        label: 'LEAVE',
        icon: Icons.flight_takeoff,
        onTap: _openLeave,
      ),
      _KeypadTile(
        label: 'TRAINING',
        icon: Icons.school_outlined,
        onTap: _openTraining,
      ),
      _KeypadTile(
        label: 'EXPENSES',
        icon: Icons.receipt_long_outlined,
        onTap: _openExpenses,
      ),
      _KeypadTile(
        label: 'EXCHANGE',
        icon: Icons.swap_horiz,
        background: TerminalTheme.orange,
        foreground: TerminalTheme.bg,
        onTap: _openShiftExchange,
      ),
      _KeypadTile(
        label: 'MILEAGE',
        icon: Icons.route_outlined,
        onTap: _openMileage,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel('COMMAND KEYPAD'),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.02,
          children: tiles,
        ),
        const SizedBox(height: 8),
        _CobaltButton(
          label: 'EARNINGS & PAY SUMMARY',
          icon: Icons.payments_outlined,
          trailing: 'OPEN →',
          onTap: _openEarnings,
        ),
        const SizedBox(height: 8),
        Container(
          decoration: TerminalTheme.panelDecoration(),
          child: Column(
            children: [
              _PanelRow(
                label: 'MY PAYSLIPS',
                action: 'OPEN →',
                onTap: _openPayslips,
              ),
              if (hasActiveShift) ...[
                Container(height: 1, color: TerminalTheme.line),
                _PanelRow(
                  label: 'IN-SHIFT MESSAGING',
                  action: 'OPEN →',
                  onTap: _openMessaging,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Settings + banking panel
  // ---------------------------------------------------------------------------

  Widget _buildSettingsPanel(BuildContext context, {required bool isOnline}) {
    return Container(
      decoration: TerminalTheme.panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PanelRow(
            label: 'MY AVAILABILITY',
            action: 'MANAGE →',
            onTap: _openAvailability,
          ),
          Container(height: 1, color: TerminalTheme.line),
          _PanelRow(
            label: 'SUPERANNUATION',
            action: 'MANAGE →',
            onTap: _openSuperannuation,
          ),
          Container(height: 1, color: TerminalTheme.line),
          _PanelRow(
            label: 'SMART NOTIFICATIONS',
            action: 'SETTINGS →',
            onTap: _openNotifications,
          ),
          Container(height: 1, color: TerminalTheme.line),
          _PanelRow(
            label: 'OFFLINE MODE',
            badge: isOnline ? 'ACTIVE' : 'OFFLINE',
            badgeColor: isOnline ? TerminalTheme.lime : TerminalTheme.orange,
            onTap: _openOfflineMode,
          ),
          Container(height: 1, color: TerminalTheme.line),
          _buildBankingBlock(context),
        ],
      ),
    );
  }

  Widget _buildBankingBlock(BuildContext context) {
    String maskedAccount = 'Hidden';
    String bankName = 'Bank Name';

    if (_bankDetails != null && (_bankDetails!['accountNumber'] is String)) {
      final acc = (_bankDetails!['accountNumber'] as String).trim();
      if (acc.isNotEmpty) {
        final last4 = acc.length >= 4 ? acc.substring(acc.length - 4) : acc;
        maskedAccount = '•••• •••• $last4';
      }
      bankName = (_bankDetails?['bankName'] ?? 'Bank').toString();
    }

    return Container(
      color: TerminalTheme.card,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'BANKING & PAYOUTS // PRIMARY ACCOUNT',
            style: TerminalTheme.mono(
              size: 11,
              weight: FontWeight.w500,
              color: TerminalTheme.muted,
              letterSpacing: 0.6,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          if (_bankDetailsLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: TerminalTheme.lime,
                ),
              ),
            )
          else if (!_hasBankDetails) ...[
            Text(
              AppLocalizations.of(context)!.noBankDetails,
              style: TerminalTheme.mono(
                size: 12,
                weight: FontWeight.w500,
                color: TerminalTheme.text,
              ),
            ),
            const SizedBox(height: 10),
            _OutlineLimeButton(
              label: '+ ${AppLocalizations.of(context)!.addBankDetails.toUpperCase()}',
              onTap: _openBankDetails,
            ),
          ] else ...[
            Text(
              bankName.toUpperCase(),
              style: TerminalTheme.display(size: 14, weight: FontWeight.w700),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              maskedAccount,
              style: TerminalTheme.mono(
                size: 12,
                weight: FontWeight.w500,
                color: TerminalTheme.muted,
              ),
            ),
            const SizedBox(height: 10),
            _OutlineLimeButton(
              label: AppLocalizations.of(context)!.editButton.toUpperCase(),
              onTap: _openBankDetails,
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Notices / banners / skeleton (terminal styled)
  // ---------------------------------------------------------------------------

  Widget _buildStaleBanner(BuildContext context, DateTime? lastSyncedAt) {
    final l10n = AppLocalizations.of(context)!;
    final time = lastSyncedAt == null
        ? l10n.offlineBannerMessage
        : l10n.lastSynced(
            DateFormat('d MMM, h:mm a').format(lastSyncedAt.toLocal()),
          );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: TerminalTheme.panel,
        border: Border.all(color: TerminalTheme.orange),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 16,
            color: TerminalTheme.orange,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              time,
              style: TerminalTheme.mono(
                size: 11,
                weight: FontWeight.w500,
                color: TerminalTheme.text,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTerminalSkeleton() {
    return Container(
      height: 120,
      decoration: TerminalTheme.panelDecoration(),
      child: const Center(
        child: SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2, color: TerminalTheme.lime),
        ),
      ),
    );
  }

  Widget _buildEmergencyBanners(
    BuildContext context,
    List<EmergencyBroadcast> broadcasts,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: broadcasts.map<Widget>((b) {
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: TerminalTheme.orange,
            border: Border.all(color: TerminalTheme.orange),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: TerminalTheme.bg,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'EMERGENCY ALERT',
                      style: TerminalTheme.display(
                        size: 18,
                        weight: FontWeight.w800,
                        color: TerminalTheme.bg,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                b.message,
                style: TerminalTheme.mono(
                  size: 12,
                  weight: FontWeight.w500,
                  color: TerminalTheme.bg,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (b.id == null) return;
                    try {
                      await ref
                          .read(homeViewModelProvider.notifier)
                          .acknowledgeBroadcast(widget.email, b.id!);
                    } catch (e) {
                      debugPrint('Error acknowledging broadcast: $e');
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: TerminalTheme.panel,
                            content: Text(
                              AppLocalizations.of(
                                context,
                              )!.acknowledgeFailed(e.toString()),
                              style: TerminalTheme.mono(
                                size: 12,
                                color: TerminalTheme.text,
                              ),
                            ),
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TerminalTheme.bg,
                    foregroundColor: TerminalTheme.lime,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'ACKNOWLEDGE',
                    style: TerminalTheme.mono(
                      size: 12,
                      color: TerminalTheme.lime,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation
  // ---------------------------------------------------------------------------

  Future<void> _push(Widget screen) {
    return Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _openTimeClock() => _push(ClockInAndOutView(email: widget.email));

  void _openActiveShift() {
    final timer = ref.read(timerServiceProvider);
    final clientEmail = timer.timerClientEmail;
    if (clientEmail.isNotEmpty) {
      _push(
        ClientAndAppointmentDetails(
          userEmail: widget.email,
          clientEmail: clientEmail,
        ),
      );
    } else {
      _openTimeClock();
    }
  }

  void _openLeave() => _push(LeaveTrackerView(userEmail: widget.email));

  void _openTraining() => _push(const TrainingComplianceHubView());

  void _openExpenses() => _push(
    ExpenseManagementView(
      adminEmail: widget.email,
      organizationId: widget.organizationId,
      organizationName: widget.organizationName,
    ),
  );

  void _openShiftExchange() => _push(const ShiftExchangeView());

  void _openMileage() => _push(const MileageTrackerView());

  void _openEarnings() => _push(
    EarningsDashboardView(
      organizationId: widget.organizationId,
      organizationName: widget.organizationName,
    ),
  );

  void _openPayslips() => _push(
    PayslipsView(
      organizationId: widget.organizationId ?? '',
      isAdmin: false,
      employeeEmail: widget.email,
      adminEmail: widget.email,
    ),
  );

  void _openMessaging() => _push(
    SecureMessagingView(userId: widget.email, userType: 'employee'),
  );

  void _openAvailability() => _push(const EmployeeAvailabilityView());

  void _openSuperannuation() => _push(const SuperannuationSettingsView());

  void _openNotifications() => _push(const NotificationSettingsView());

  void _openOfflineMode() =>
      _push(OfflineSyncDashboard(userId: widget.email));

  Future<void> _openBankDetails() async {
    await _push(const BankDetailsView());
    await _loadEmployeeBankDetails();
  }
}

// -----------------------------------------------------------------------------
// Terminal widgets
// -----------------------------------------------------------------------------

/// Blinking lime LED on the HUD bar.
class _BlinkLed extends StatefulWidget {
  const _BlinkLed();

  @override
  State<_BlinkLed> createState() => _BlinkLedState();
}

class _BlinkLedState extends State<_BlinkLed>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        // Hard on/off steps like a hardware LED.
        final on = (_controller.value * 2).floor().isEven;
        return Container(
          width: 10,
          height: 10,
          color: on ? TerminalTheme.lime : TerminalTheme.lime.withValues(alpha: 0.25),
        );
      },
    );
  }
}

class _HudChip extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _HudChip({required this.label, required this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: TerminalTheme.card,
            border: Border.all(color: TerminalTheme.line),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Text(
            label,
            style: TerminalTheme.mono(size: 11, color: color),
            maxLines: 1,
          ),
        ),
      ),
    );
  }
}

class _HudButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _HudButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: color,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: TerminalTheme.bg),
              const SizedBox(width: 6),
              Text(
                label,
                style: TerminalTheme.mono(size: 11, color: TerminalTheme.bg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeypadTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color? iconColor;
  final Color? background;
  final Color? foreground;
  final VoidCallback onTap;

  const _KeypadTile({
    required this.label,
    required this.icon,
    this.iconColor,
    this.background,
    this.foreground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = foreground ?? TerminalTheme.text;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: background ?? TerminalTheme.panel,
            border: Border.all(color: background ?? TerminalTheme.line),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: iconColor ?? fg),
              const Spacer(),
              Text(
                label,
                style: TerminalTheme.mono(
                  size: 11,
                  color: fg,
                  height: 1.15,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CobaltButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final String trailing;
  final VoidCallback onTap;

  const _CobaltButton({
    required this.label,
    required this.icon,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: TerminalTheme.cobalt,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 20, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TerminalTheme.mono(
                    size: 11,
                    color: Colors.white,
                    letterSpacing: 1.0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                trailing,
                style: TerminalTheme.mono(size: 11, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PanelRow extends StatelessWidget {
  final String label;
  final String? action;
  final String? badge;
  final Color? badgeColor;
  final VoidCallback onTap;

  const _PanelRow({
    required this.label,
    this.action,
    this.badge,
    this.badgeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TerminalTheme.mono(size: 11, letterSpacing: 0.6),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              if (badge != null)
                Container(
                  color: badgeColor ?? TerminalTheme.lime,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    badge!,
                    style: TerminalTheme.mono(size: 10, color: TerminalTheme.bg),
                  ),
                )
              else
                Text(
                  action ?? '→',
                  style: TerminalTheme.mono(
                    size: 11,
                    color: TerminalTheme.lime,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutlineLimeButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _OutlineLimeButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: TerminalTheme.lime),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Text(
            label,
            style: TerminalTheme.mono(size: 11, color: TerminalTheme.lime),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _TerminalNotice extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _TerminalNotice({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: TerminalTheme.panelDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: TerminalTheme.mono(size: 12, color: TerminalTheme.text),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: TerminalTheme.mono(
              size: 11,
              weight: FontWeight.w500,
              color: TerminalTheme.muted,
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 10),
            _OutlineLimeButton(label: actionLabel!, onTap: onAction!),
          ],
        ],
      ),
    );
  }
}
