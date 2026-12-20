import 'dart:async';
import 'dart:typed_data';
import 'package:carenest/app/features/clockInandOut/views/clockInAndOut_view.dart';
import 'package:carenest/app/features/expenses/views/expense_management_view.dart';
import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/core/services/timer_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:persistent_bottom_nav_bar_v2/persistent_bottom_nav_bar_v2.dart';

import 'package:carenest/app/features/admin/views/bank_details_view.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

// Bauhaus Widgets
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/features/home/widgets/bauhaus_home_header.dart';
import 'package:carenest/app/features/home/widgets/bauhaus_action_card.dart';
import 'package:carenest/app/features/home/widgets/bauhaus_appointment_card.dart';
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

// Employee Features
import 'package:carenest/app/features/notifications/views/notification_settings_view.dart';
import 'package:carenest/app/features/offline/views/offline_sync_dashboard.dart';
import 'package:carenest/app/features/home/viewmodels/home_viewmodel.dart';
import 'package:carenest/app/core/providers/connectivity_providers.dart';
import 'package:carenest/app/features/home/models/home_dashboard_data.dart';
import 'package:carenest/app/features/teams/models/team_models.dart';
import 'package:google_fonts/google_fonts.dart';

class EmployeeHomeView extends ConsumerStatefulWidget {
  final String email;
  final Uint8List? photoData;
  final PersistentTabController? controller;
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;

  const EmployeeHomeView({
    super.key,
    required this.email,
    this.photoData,
    this.controller,
    this.organizationId,
    this.organizationName,
    this.organizationCode,
  });

  @override
  ConsumerState<EmployeeHomeView> createState() => _EmployeeHomeViewState();
}

class _EmployeeHomeViewState extends ConsumerState<EmployeeHomeView> {
  ColorScheme get _colorScheme => Theme.of(context).colorScheme;

  final PageController _pageController = PageController();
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
    _pageController.dispose();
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

  @override
  Widget build(BuildContext context) {
    // Current user's name logic
    String displayUserName = 'User';
    if (eml != null && eml is Map) {
      displayUserName = eml['firstName'] ?? 'User';
    }

    final photoDataState = ref.watch(photoDataProvider);
    final photoData = photoDataState.photoData;
    final homeState = ref.watch(homeViewModelProvider);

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
      backgroundColor: _colorScheme.surface,
      body: Stack(
        children: [
          // Background pattern
          Positioned.fill(
            child: Opacity(
              opacity: 0.05,
              child: Image.asset(
                'assets/images/grid_pattern.png',
                repeat: ImageRepeat.repeat,
              ),
            ),
          ),
          RefreshIndicator(
            onRefresh: _refreshData,
            color: BauhausDesign.primary,
            backgroundColor: _colorScheme.surface,
            strokeWidth: 3,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  // Bold Bauhaus Header
                  BauhausHomeHeader(
                    userName: displayUserName,
                    organizationName: widget.organizationName,
                    photoData: photoData ?? widget.photoData,
                    onRefresh: _refreshData,
                  ),

                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- EMERGENCY BROADCASTS ---
                        homeState.when(
                          data: (data) {
                            final currentUserId = ref.watch(userIdProvider);
                            final unacknowledged = data.activeBroadcasts.where((
                              b,
                            ) {
                              if (currentUserId == null) return true;
                              return !b.acknowledgments.contains(currentUserId);
                            }).toList();

                            return unacknowledged.isNotEmpty
                                ? _buildEmergencyBanners(
                                    context,
                                    unacknowledged,
                                  )
                                : const SizedBox.shrink();
                          },
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                        // --- APPOINTMENTS ---
                        BauhausSectionHeader(
                          title: AppLocalizations.of(context)!.upcomingShifts,
                        ),
                        const SizedBox(height: 8),

                        homeState.when(
                          data: (data) {
                            final appointments = data.upcomingAppointments;

                            // Side effects: Reminders and Geofences (only if not already done for this data)
                            // We can use ref.listen for this instead, see below

                            if (appointments.isEmpty) {
                              // A failed appointment fetch must not masquerade
                              // as "no shifts": offer a retry instead.
                              if (data.shiftsUnavailable) {
                                return BauhausErrorState(
                                  title: AppLocalizations.of(
                                    context,
                                  )!.errorLoadingDashboard,
                                  message:
                                      data.shiftsErrorMessage ??
                                      AppLocalizations.of(
                                        context,
                                      )!.noUpcomingShiftsMessage,
                                  retryText: AppLocalizations.of(
                                    context,
                                  )!.retryButton,
                                  onRetry: () => ref
                                      .read(homeViewModelProvider.notifier)
                                      .loadDashboard(widget.email),
                                );
                              }
                              return BauhausEmptyState(
                                title: AppLocalizations.of(
                                  context,
                                )!.noUpcomingAppointments,
                                message: AppLocalizations.of(
                                  context,
                                )!.noUpcomingShiftsMessage,
                                icon: Icons.calendar_today_outlined,
                              );
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (data.isStale) ...[
                                  _buildStaleBanner(context, data.lastSyncedAt),
                                  const SizedBox(height: 8),
                                ],
                                ListView.separated(
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: appointments.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 16),
                                  itemBuilder: (context, index) {
                                    final appointment = appointments[index];
                                    final clientEmail =
                                        appointment['clientEmail']
                                            ?.toString() ??
                                        '';

                                    return BauhausAppointmentCard(
                                      appointment: appointment,
                                      onTap: () {
                                        // SIL cards without a resolved participant
                                        // have no email; the details screen keys on
                                        // it, so explain instead of doing nothing.
                                        if (clientEmail.isEmpty) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                AppLocalizations.of(
                                                  context,
                                                )!.clientDetailsUnavailable,
                                              ),
                                            ),
                                          );
                                          return;
                                        }
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                ClientAndAppointmentDetails(
                                                  userEmail: widget.email,
                                                  clientEmail: clientEmail,
                                                ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                              ],
                            );
                          },
                          loading: () => _buildBauhausSkeleton(),
                          error: (e, _) => BauhausErrorState(
                            title: AppLocalizations.of(
                              context,
                            )!.errorLoadingDashboard,
                            message: e.toString(),
                            retryText: AppLocalizations.of(
                              context,
                            )!.retryButton,
                            onRetry: () => ref
                                .read(homeViewModelProvider.notifier)
                                .loadDashboard(widget.email),
                          ),
                        ),
                        const SizedBox(height: 48),

                        // --- QUICK ACTIONS ---
                        BauhausSectionHeader(
                          title: AppLocalizations.of(context)!.quickActions,
                        ),
                        const SizedBox(height: 16),

                        // Clock In Action
                        BauhausActionCard(
                          title: AppLocalizations.of(context)!.timeClock,
                          description: AppLocalizations.of(
                            context,
                          )!.timeClockDesc,
                          icon: Icons.timer_outlined,
                          baseColor: BauhausDesign.success,
                          actionLabel: AppLocalizations.of(context)!.open,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    ClockInAndOutView(email: widget.email),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 16),

                        // Secure Messaging — only visible when on shift
                        homeState.when(
                          data: (data) {
                            final hasActiveShift = data.upcomingAppointments
                                .any((appt) {
                                  final s = appt['_shiftStatus']?.toString();
                                  return s == 'in_progress' || s == 'overtime';
                                });
                            if (!hasActiveShift) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: BauhausActionCard(
                                title: 'In-Shift Messaging',
                                description:
                                    'Securely chat with your client during your active shift.',
                                icon: Icons.message_outlined,
                                baseColor: BauhausDesign.secondary,
                                actionLabel: 'OPEN CHAT',
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => SecureMessagingView(
                                        userId: widget.email,
                                        userType: 'employee',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),

                        // Leave Tracker
                        BauhausActionCard(
                          title: AppLocalizations.of(context)!.leaveTracker,
                          description: AppLocalizations.of(
                            context,
                          )!.leaveTrackerDesc,
                          icon: Icons.flight_takeoff,
                          baseColor: BauhausDesign.secondary,
                          actionLabel: AppLocalizations.of(context)!.open,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    LeaveTrackerView(userEmail: widget.email),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 16),

                        // Training & Compliance Action
                        BauhausActionCard(
                          title: AppLocalizations.of(
                            context,
                          )!.trainingCompliance,
                          description: AppLocalizations.of(
                            context,
                          )!.trainingComplianceDesc,
                          icon: Icons.school_outlined,
                          baseColor: BauhausDesign.warning,
                          actionLabel: AppLocalizations.of(context)!.openHub,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const TrainingComplianceHubView(),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 24),

                        // Expense Action
                        BauhausActionCard(
                          title: AppLocalizations.of(context)!.trackExpenses,
                          description: AppLocalizations.of(
                            context,
                          )!.trackExpensesDesc,
                          icon: Icons.receipt_long_outlined,
                          baseColor: BauhausDesign.secondary,
                          actionLabel: AppLocalizations.of(
                            context,
                          )!.openDashboard,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ExpenseManagementView(
                                  adminEmail: widget.email,
                                  organizationId: widget.organizationId,
                                  organizationName: widget.organizationName,
                                ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 24),

                        // Shift Exchange Action
                        BauhausActionCard(
                          title: AppLocalizations.of(context)!.shiftExchange,
                          description: AppLocalizations.of(
                            context,
                          )!.shiftExchangeDesc,
                          icon: Icons
                              .swap_horiz_outlined, // or Icons.local_offer_outlined
                          baseColor:
                              BauhausDesign.primary, // Red/Primary for action
                          actionLabel: AppLocalizations.of(context)!.viewOffers,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ShiftExchangeView(),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 24),

                        // Mileage Tracker Action
                        BauhausActionCard(
                          title: AppLocalizations.of(context)!.mileageTracker,
                          description: AppLocalizations.of(
                            context,
                          )!.mileageTrackerDesc,
                          icon: Icons.route_outlined,
                          baseColor:
                              BauhausDesign.accent, // Yellow for distinction
                          actionLabel: AppLocalizations.of(
                            context,
                          )!.startTracking,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const MileageTrackerView(),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 24),

                        // Earnings Dashboard Action
                        BauhausActionCard(
                          title: AppLocalizations.of(context)!.earnings,
                          description: AppLocalizations.of(
                            context,
                          )!.earningsDesc,
                          icon: Icons.monetization_on_outlined,
                          baseColor: _colorScheme.secondary,
                          actionLabel: AppLocalizations.of(
                            context,
                          )!.viewEarnings,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EarningsDashboardView(
                                  organizationId: widget.organizationId,
                                  organizationName: widget.organizationName,
                                ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 24),

                        // My Payslips Action
                        BauhausActionCard(
                          title: 'My Payslips',
                          description:
                              'View, download and share your issued payslips.',
                          icon: Icons.receipt_long_rounded,
                          baseColor: BauhausDesign.info,
                          actionLabel: 'VIEW PAYSLIPS',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PayslipsView(
                                  organizationId: widget.organizationId ?? '',
                                  isAdmin: false,
                                  employeeEmail: widget.email,
                                  adminEmail: widget.email,
                                ),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 48),

                        // --- PERSONAL SETTINGS ---
                        BauhausSectionHeader(title: 'Personal Settings'),
                        const SizedBox(height: 16),

                        // My Availability (Smart Scheduling)
                        BauhausActionCard(
                          title: 'My Availability',
                          description:
                              'Set the days and hours you can work so Smart Scheduling can roster you',
                          icon: Icons.event_available_outlined,
                          baseColor: BauhausDesign.secondary,
                          actionLabel: 'Manage',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const EmployeeAvailabilityView(),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 16),

                        // Superannuation Details
                        BauhausActionCard(
                          title: 'Superannuation',
                          description:
                              'View or update your super fund and member number used on payslips',
                          icon: Icons.savings_outlined,
                          baseColor: BauhausDesign.info,
                          actionLabel: 'Manage',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const SuperannuationSettingsView(),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 16),

                        // Notification Settings
                        BauhausActionCard(
                          title: 'Smart Notifications',
                          description:
                              'Configure geofence alerts, quiet hours, and notification preferences',
                          icon: Icons.notifications_active_outlined,
                          baseColor: BauhausDesign.warning,
                          actionLabel: 'Settings',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const NotificationSettingsView(),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: 16),

                        // Offline Mode
                        BauhausActionCard(
                          title: 'Offline Mode',
                          description:
                              'Work offline and sync your personal data when online',
                          icon: Icons.cloud_off_outlined,
                          baseColor: BauhausDesign.secondary,
                          actionLabel: 'Open',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    OfflineSyncDashboard(userId: widget.email),
                              ),
                            );
                          },
                        ),

                        const SizedBox(height: BauhausDesign.space12),

                        // --- BANKING DETAILS ---
                        BauhausSectionHeader(
                          title: AppLocalizations.of(context)!.bankingPayouts,
                        ),
                        const SizedBox(height: BauhausDesign.space4),

                        // Employee Bank Details Card (View/Edit)
                        _buildBauhausEmployeeBankCard(),

                        const SizedBox(height: BauhausDesign.space12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBauhausEmployeeBankCard() {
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

    // padding: EdgeInsets.zero so the header strip can bleed to the card edges.
    // BauhausCard pads by space4 by default, which inset this strip by 16 and made
    // a full-bleed header impossible. The body below then carries the single
    // space4 inset, so header copy and body copy land on the same left edge.
    return BauhausCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              vertical: BauhausDesign.space3,
              horizontal: BauhausDesign.space4,
            ),
            decoration: BoxDecoration(
              color: _colorScheme.inverseSurface, // Black Header
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppLocalizations.of(context)!.primaryAccount.toUpperCase(),
                  style: BauhausDesign.getTextTheme(context).titleMedium
                      ?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: _colorScheme.onInverseSurface,
                      ),
                ),
                Icon(
                  Icons.account_balance,
                  color: _colorScheme.onInverseSurface,
                  size: BauhausDesign.iconMd,
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: _bankDetailsLoading
                ? const Center(child: BauhausLoadingState(showMessage: false))
                : !_hasBankDetails
                ? Column(
                    children: [
                      Text(
                        AppLocalizations.of(context)!.noBankDetails,
                        style: BauhausDesign.getTextTheme(context).bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: BauhausActionButton(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const BankDetailsView(),
                              ),
                            );
                            await _loadEmployeeBankDetails();
                          },
                          text: AppLocalizations.of(
                            context,
                          )!.addBankDetails.toUpperCase(),
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bankName.toUpperCase(),
                        style: BauhausDesign.getTextTheme(
                          context,
                        ).headlineSmall,
                      ),
                      const SizedBox(height: BauhausDesign.space2),
                      Text(
                        maskedAccount,
                        style: BauhausDesign.getTextTheme(context).labelMedium
                            ?.copyWith(color: _colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: BauhausDesign.space6),
                      SizedBox(
                        width: double.infinity,
                        // secondary + isOutlined, not ghost. The ghost variant
                        // returns a bare TextButton before isOutlined is
                        // considered, so this rendered as a full-width centred
                        // label with no border, no fill and Material's default
                        // padding: nothing that reads as a control.
                        child: BauhausActionButton(
                          variant: BauhausActionVariant.secondary,
                          isOutlined: true,
                          isFullWidth: true,
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const BankDetailsView(),
                              ),
                            );
                            await _loadEmployeeBankDetails();
                          },
                          icon: Icons.edit,
                          text: AppLocalizations.of(
                            context,
                          )!.editButton.toUpperCase(),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaleBanner(BuildContext context, DateTime? lastSyncedAt) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final time = lastSyncedAt == null
        ? l10n.offlineBannerMessage
        : l10n.lastSynced(
            DateFormat('d MMM, h:mm a').format(lastSyncedAt.toLocal()),
          );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BauhausDesign.space3,
        vertical: BauhausDesign.space2,
      ),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        border: Border.all(color: scheme.outline, width: 2),
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 18,
            color: scheme.onTertiaryContainer,
          ),
          const SizedBox(width: BauhausDesign.space2),
          Expanded(
            child: Text(
              time,
              style: BauhausDesign.getTextTheme(context).labelSmall?.copyWith(
                color: scheme.onTertiaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBauhausSkeleton() {
    return Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        color: _colorScheme.surface,
        border: Border.all(color: _colorScheme.outline.withValues(alpha: 0.3)),
      ),
      child: const Center(child: BauhausLoadingState(showMessage: false)),
    );
  }

  Widget _buildEmergencyBanners(
    BuildContext context,
    List<EmergencyBroadcast> broadcasts,
  ) {
    return Column(
      children: broadcasts.map<Widget>((b) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 24),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _colorScheme.error, // Bauhaus Red
            border: Border.all(color: _colorScheme.outline, width: 2),
            boxShadow: [
              BoxShadow(color: _colorScheme.shadow, offset: const Offset(4, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: _colorScheme.onError,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'EMERGENCY ALERT',
                      style: GoogleFonts.outfit(
                        color: _colorScheme.onError,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                b.message,
                style: GoogleFonts.inter(
                  color: _colorScheme.onError,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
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
                            content: Text(
                              AppLocalizations.of(
                                context,
                              )!.acknowledgeFailed(e.toString()),
                            ),
                            backgroundColor: _colorScheme.inverseSurface,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _colorScheme.inverseSurface,
                    foregroundColor: _colorScheme.onInverseSurface,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    'ACKNOWLEDGE',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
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
}
