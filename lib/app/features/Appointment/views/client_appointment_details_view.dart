import 'dart:async';
import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:persistent_bottom_nav_bar_v2/persistent_bottom_nav_bar_v2.dart';
import 'package:carenest/app/core/services/timer_service.dart';
import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:carenest/app/core/services/offline/offline_cache.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:carenest/app/core/services/navigation_service.dart';
import 'package:carenest/app/shared/utils/navigation_helper.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import '../../notes/views/add_notes_view.dart';
import 'package:carenest/app/features/realtime_portal/services/location_publisher.dart';
import 'package:carenest/app/features/Appointment/widgets/shift_selection_dialog.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
const int kTimerDurationInSeconds = 8 * 60 * 60; // 8 hours

class _ClientAndAppointmentDetailsBody extends ConsumerStatefulWidget {
  final String userEmail;
  final String clientEmail;
  final PersistentTabController? controller;

  const _ClientAndAppointmentDetailsBody({
    required this.userEmail,
    required this.clientEmail,
    this.controller,
  });

  @override
  ConsumerState<_ClientAndAppointmentDetailsBody> createState() =>
      _ClientAndAppointmentDetailsState();
}

class _ClientAndAppointmentDetailsState
    extends ConsumerState<_ClientAndAppointmentDetailsBody>
    with TickerProviderStateMixin {
  late final PersistentTabController controller;
  late final ApiMethod apiMethod;
  dynamic setClientAndAppointmentData;
  var clientAndAppointmentData = {};
  late Future<List<Patient>> futureClientsData;
  late final TimerService timerModel;
  bool isCurrentClient = true;
  bool isInitCompleted = false;
  Map<String, dynamic>? _clientDetails;

  // Animation controllers
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _scaleController;
  late AnimationController _timerPulseController;

  // Animations
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _timerPulseAnimation;

  Map<String, dynamic>? get clientDetails => _clientDetails;

  set clientDetails(Map<String, dynamic>? value) {
    _clientDetails = value;
  }

  @override
  void initState() {
    super.initState();
    apiMethod = ref.read(apiMethodProvider);
    _setupAnimations();
    timerModel = ref.read(timerServiceProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _syncTimerWithServer();
      if (timerModel.getTimerClientEmail() != widget.clientEmail ||
          !timerModel.isRunning) {
        timerModel.resetTimer(widget.clientEmail);
      }
    });

    getAppointmentData()
        .then((_) {
          if (!mounted) return;
          setState(() {
            isInitCompleted = true;
            clientDetails =
                clientAndAppointmentData['data']?['clientDetails']
                        ?.isNotEmpty ==
                    true
                ? clientAndAppointmentData['data']!['clientDetails'][0]
                : null;
          });
          _startAnimations();
          // If the shift timer was restored after an app restart, resume
          // publishing live location for the realtime portal.
          if (timerModel.isRunning &&
              timerModel.getTimerClientEmail() == widget.clientEmail) {
            final tracking = _resolveActiveTrackingAppointment();
            if (tracking != null) {
              unawaited(
                WorkerLocationPublisher.instance.start(
                  api: apiMethod,
                  appointmentId: tracking,
                  workerId: widget.userEmail,
                ),
              );
            }
          }
        })
        .catchError((Object error, StackTrace stack) {
          // Never leave the screen on the loading spinner: fall back to the
          // "no client data" state so the worker sees an outcome.
          debugPrint('Failed to load appointment details: $error');
          if (!mounted) return null;
          setState(() {
            isInitCompleted = true;
            clientAndAppointmentData = {};
          });
          return null;
        });
  }

  Future<void> _syncTimerWithServer() async {
    try {
      final timerService = ref.read(timerServiceProvider);
      final response = await apiMethod.getTimerStatus(widget.userEmail);
      final serverTimer = response['timer'];

      if (response['success'] == true &&
          response['isRunning'] == true &&
          serverTimer is Map &&
          serverTimer['startTime'] != null) {
        final startTime = DateTime.tryParse(
          serverTimer['startTime'].toString(),
        );
        if (startTime == null) return;
        final currentTime = DateTime.now();
        final elapsedSeconds = currentTime.difference(startTime).inSeconds;

        timerService.setTimerClientEmail(
          (serverTimer['clientEmail'] ?? widget.clientEmail).toString(),
        );
        timerService.setElapsedSeconds(elapsedSeconds);
        if (!timerService.isRunning) {
          timerService.start();
        }
      } else {
        timerService.stop();
      }
    } catch (e) {
      // Timer sync is best-effort: a failed call must not crash the screen.
      debugPrint('Error syncing timer with server: $e');
    }
  }

  void _setupAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _timerPulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );

    _timerPulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _timerPulseController, curve: Curves.easeInOut),
    );
  }

  void _startAnimations() {
    _fadeController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      _slideController.forward();
    });
    Future.delayed(const Duration(milliseconds: 400), () {
      _scaleController.forward();
    });
    _timerPulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    _timerPulseController.dispose();
    super.dispose();
  }

  Future<void> updateTimerModel() async {
    if (timerModel.isRunning &&
        timerModel.getTimerClientEmail().contains(
          widget.clientEmail.toString(),
        )) {
      debugPrint(
        "1 : ${widget.clientEmail} : ${timerModel.getTimerClientEmail()}",
      );
      //_stopTimer();
      timerModel.stop();
      timerModel.setTimerClientEmail(widget.clientEmail);
    } else if (timerModel.isRunning &&
        (widget.clientEmail != timerModel.getTimerClientEmail())) {
      debugPrint("2");
      return;
    } else {
      // Same empty-list hazard as getAppointmentData: the API returns
      // `clientDetails: []` on 404/error, so `[0]` would throw RangeError.
      final detailsList = clientAndAppointmentData['data']?['clientDetails'];
      final firstDetail = detailsList is List && detailsList.isNotEmpty
          ? detailsList.first
          : null;
      debugPrint(
        "3: ${widget.clientEmail} : ${firstDetail is Map ? firstDetail['clientEmail'] : null}",
      );
      timerModel.start();
      // await _startTimer();
      timerModel.setTimerClientEmail(widget.clientEmail);
    }
  }

  /// True when the shift details on screen came from the offline cache.
  bool _loadedAppointmentDataFromCache = false;

  static bool _isNetworkErrorMessage(String? message) {
    final text = (message ?? '').toLowerCase();
    return text.contains('socketexception') ||
        text.contains('timeoutexception') ||
        text.contains('failed host lookup') ||
        text.contains('network is unreachable') ||
        text.contains('clientexception') ||
        text.contains('connection');
  }

  Future<dynamic> getAppointmentData() async {
    final cacheKey = OfflineCache.appointmentDetailsKey(
      widget.userEmail,
      widget.clientEmail,
    );
    final fresh =
        await apiMethod.getClientAndAppointmentData(
              widget.userEmail,
              widget.clientEmail,
            )
            as Map;
    final freshDetails = fresh['data']?['clientDetails'];
    final freshOk =
        fresh['success'] == true &&
        freshDetails is List &&
        freshDetails.isNotEmpty;
    if (freshOk) {
      _loadedAppointmentDataFromCache = false;
      clientAndAppointmentData = fresh;
      await OfflineCache.writeJson(
        cacheKey,
        Map<String, dynamic>.from(fresh),
      );
    } else {
      // Offline / network failure: fall back to the last cached shift details
      // so the worker can still see the client and end the shift.
      final cached = await OfflineCache.readJson(cacheKey);
      if (cached != null && cached.data['data']?['clientDetails'] is List) {
        _loadedAppointmentDataFromCache = true;
        clientAndAppointmentData = cached.data;
      } else {
        _loadedAppointmentDataFromCache = false;
        clientAndAppointmentData = fresh;
      }
    }

    // The API returns an empty clientDetails list on 404/error. Indexing it
    // blindly threw a RangeError inside initState, which left the spinner
    // running forever.
    final detailsList = clientAndAppointmentData['data']?['clientDetails'];
    final firstDetails = detailsList is List && detailsList.isNotEmpty
        ? detailsList.first
        : null;

    if (mounted) {
      setState(() {
        setClientAndAppointmentData = clientAndAppointmentData;
        isCurrentClient =
            firstDetails is Map &&
            firstDetails['clientEmail'] == widget.clientEmail;
      });
    }
    debugPrint(
      'client apt det for ${widget.clientEmail}: '
      '${firstDetails == null ? 'no client details' : firstDetails['clientEmail']}',
    );
    return clientAndAppointmentData;
  }

  /// Retry the details load after a failure so the worker isn't stuck on an
  /// empty screen.
  Future<void> _retryLoadAppointmentData() async {
    setState(() => isInitCompleted = false);
    try {
      await getAppointmentData();
      if (!mounted) return;
      setState(() {
        isInitCompleted = true;
        clientDetails =
            clientAndAppointmentData['data']?['clientDetails']?.isNotEmpty ==
                true
            ? clientAndAppointmentData['data']!['clientDetails'][0]
            : null;
      });
      _startAnimations();
    } catch (e) {
      debugPrint('Retry failed to load appointment details: $e');
      if (!mounted) return;
      setState(() {
        isInitCompleted = true;
        clientAndAppointmentData = {};
      });
    }
  }

  Future<dynamic> _startTimer(TimerService timerService) async {
    // Check if another timer is already running
    if (!timerService.canStartTimer(widget.userEmail, widget.clientEmail)) {
      final activeTimer = timerService.getActiveTimerInfo();
      _showTimerConflictDialog(
        activeTimer['userEmail'],
        activeTimer['clientEmail'],
      );
      return false;
    }

    try {
      // Get organizationId from SharedPreferences
      final sharedPrefs = SharedPreferencesUtils();
      await sharedPrefs.init();
      final organizationId = sharedPrefs.getString('organizationId');

      var queuedClockInOffline = false;
      try {
        final startResponse = await apiMethod.startTimer(
          userEmail: widget.userEmail,
          clientEmail: widget.clientEmail,
          organizationId: organizationId,
        );
        if (startResponse['success'] != true &&
            _isNetworkErrorMessage(startResponse['message']?.toString())) {
          throw Exception(startResponse['message']?.toString() ?? 'network');
        }
      } catch (e) {
        final connectivity = await Connectivity().checkConnectivity();
        final offline = !connectivity.any(
          (result) => result != ConnectivityResult.none,
        );
        if (!offline && !_isNetworkErrorMessage(e.toString())) rethrow;
        queuedClockInOffline = true;
        await OfflineOutbox.instance.enqueue(
          kind: 'clock_in',
          label: 'Clock in — ${widget.clientEmail}',
          endpoint: 'active-timers/start',
          body: {
            'userEmail': widget.userEmail,
            'clientEmail': widget.clientEmail,
            'organizationId': ?organizationId,
          },
        );
      }

      // Start the surface-persistent timer
      final success = await timerService.startTimer(
        widget.userEmail,
        widget.clientEmail,
      );

      if (success) {
        debugPrint(
          "Timer started successfully for ${widget.userEmail} - ${widget.clientEmail}",
        );
        if (queuedClockInOffline && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Clocked in offline — this will sync when you are back online',
              ),
            ),
          );
        }
        final tracking = _resolveActiveTrackingAppointment();
        if (tracking != null) {
          unawaited(
            WorkerLocationPublisher.instance.start(
              api: apiMethod,
              appointmentId: tracking,
              workerId: widget.userEmail,
            ),
          );
        }
        return true;
      } else {
        debugPrint("Failed to start timer - another timer is running");
        return false;
      }
    } catch (e) {
      debugPrint("Error starting timer: $e");
      return false;
    }
  }

  Future<void> _stopTimer(TimerService timerService) async {
    String? organizationId;
    try {
      // Get organizationId from SharedPreferences
      final sharedPrefs = SharedPreferencesUtils();
      await sharedPrefs.init();
      organizationId = sharedPrefs.getString('organizationId');

      await apiMethod.stopTimer(
        userEmail: widget.userEmail,
        organizationId: organizationId,
        // The end-shift flow immediately calls setWorkedTime, which persists
        // the single worked-time row linked to the selected shift. Letting the
        // stop endpoint also write one double-counted the shift in payroll and
        // analytics.
        persistWorkedTime: false,
      );
      debugPrint("Timer stopped successfully");
    } catch (e) {
      // The worked-time save is the source of truth and is queued separately
      // when offline. Always stop the local clock so the worker does not keep
      // accruing time (and accidentally save the shift twice) after ending it.
      debugPrint("Error stopping server timer: $e");
      final connectivity = await Connectivity().checkConnectivity();
      final offline = !connectivity.any(
        (result) => result != ConnectivityResult.none,
      );
      if (offline || _isNetworkErrorMessage(e.toString())) {
        await OfflineOutbox.instance.enqueue(
          kind: 'clock_out',
          label: 'Clock out — ${widget.clientEmail}',
          endpoint: 'active-timers/stop',
          body: {
            'userEmail': widget.userEmail,
            'organizationId': ?organizationId,
            'persistWorkedTime': false,
          },
        );
      }
    } finally {
      await timerService.stopTimer();
      await WorkerLocationPublisher.instance.stop(api: apiMethod);
    }
  }

  /// Appointment id of the shift being clocked into, matching the ids used by
  /// the realtime portal (schedule item `_id`, else `<assignmentId>_<index>`).
  String? _resolveActiveTrackingAppointment() {
    final data = clientAndAppointmentData['data'];
    if (data is! Map) return null;
    dynamic assigned = data['assignedClient'];
    if (assigned is List) {
      assigned = assigned.firstWhere(
        (c) => c is Map && c['clientEmail'] == widget.clientEmail,
        orElse: () => null,
      );
    }
    if (assigned is! Map) return null;

    final assignmentId = (assigned['_id'] ?? assigned['id'] ?? '').toString();
    final schedule = assigned['schedule'];
    if (schedule is List && schedule.isNotEmpty) {
      final now = DateTime.now();
      final today =
          '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
      final nowMinutes = now.hour * 60 + now.minute;

      // Prefer today's slot whose window covers now (local wall clock); fall
      // back to the first slot dated today, then the first slot.
      var index = -1;
      for (var i = 0; i < schedule.length; i++) {
        final item = schedule[i];
        if (item is! Map || item['date']?.toString() != today) continue;
        final start = _parseMinutesOfDay(item['startTime']);
        final end = _parseMinutesOfDay(item['endTime']);
        if (start == null || end == null) continue;
        final endAdjusted = end <= start ? end + 24 * 60 : end;
        final nowAdjusted =
            nowMinutes < start && endAdjusted > 24 * 60
                ? nowMinutes + 24 * 60
                : nowMinutes;
        if (nowAdjusted >= start && nowAdjusted <= endAdjusted) {
          index = i;
          break;
        }
      }
      if (index < 0) {
        index = schedule.indexWhere(
          (item) => item is Map && item['date']?.toString() == today,
        );
      }
      if (index < 0) index = 0;
      final item = schedule[index];
      final scheduleId = item is Map ? (item['_id'] ?? '').toString() : '';
      if (scheduleId.isNotEmpty) return scheduleId;
      if (assignmentId.isNotEmpty) return '${assignmentId}_$index';
      return null;
    }
    return assignmentId.isNotEmpty ? assignmentId : null;
  }

  int? _parseMinutesOfDay(dynamic value) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(
      (value ?? '').toString().trim(),
    );
    if (match == null) return null;
    final hours = int.tryParse(match.group(1)!);
    final minutes = int.tryParse(match.group(2)!);
    if (hours == null || minutes == null || hours > 23 || minutes > 59) {
      return null;
    }
    return hours * 60 + minutes;
  }

  void _showTimerConflictDialog(
    String? activeUserEmail,
    String? activeClientEmail,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(BauhausDesign.space5),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 2,
              ),
              boxShadow: const [BauhausDesign.shadowHardLg],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TIMER ALREADY RUNNING',
                  style: GoogleFonts.oswald(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: TerminalTheme.primary,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space4),
                Text(
                  'A timer is already running for:\n'
                  'User: ${activeUserEmail ?? 'Unknown'}\n'
                  'Client: ${activeClientEmail ?? 'Unknown'}\n\n'
                  'Please stop the current timer before starting a new one.',
                  style: GoogleFonts.inter(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space5),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                      width: 1.5,
                    ),
                    boxShadow: const [BauhausDesign.shadowHardSm],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'OK',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.oswald(
                            color: Theme.of(context).colorScheme.surface,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _setWorkedTime({int? elapsedSeconds}) async {
    final int seconds = elapsedSeconds ?? timerModel.elapsedSeconds;
    final formattedTime = _formatTime(seconds);
    bool success = false;
    bool shouldRetry = true;
    Map<String, dynamic>? pendingSave;

    while (shouldRetry && !success) {
      try {
        // Refresh before showing the shift picker when possible. Offline, the
        // details screen already has the shift data loaded; keep using it so
        // the end-of-shift flow can still queue a save.
        final previousData = Map<String, dynamic>.from(
          clientAndAppointmentData,
        );
        try {
          await _loadClientData();
        } catch (e) {
          debugPrint('Offline refresh failed; using loaded shift data: $e');
        }

        final refreshed = clientAndAppointmentData;
        final refreshedHasClient =
            refreshed['data'] != null &&
            refreshed['data']['assignedClient'] != null;
        final previousHasClient =
            previousData['data'] != null &&
            previousData['data']['assignedClient'] != null;
        if (!refreshedHasClient && previousHasClient) {
          // A failed network load can replace the payload with an error map.
          // Put the already-rendered shift data back before selecting a shift.
          clientAndAppointmentData = previousData;
        }

        if (!mounted) return;

        if (clientAndAppointmentData['data'] == null ||
            clientAndAppointmentData['data']['assignedClient'] == null) {
          throw Exception('No client data available');
        }

        final selectedShiftIndex = await showShiftSelectionDialog(
          context,
          clientAndAppointmentData['data']['assignedClient'],
          widget.clientEmail,
        );

        if (selectedShiftIndex == null) {
          // User cancelled shift selection. Ask if they want to resume the timer or exit.
          final resume = await _showResumeTimerDialog();
          if (resume == true) {
            await _resumeTimer(seconds);
          }
          return; // Exit setWorkedTime flow
        }

        // Extract shift details
        final assignedClient =
            clientAndAppointmentData['data']['assignedClient'];
        Map<String, dynamic>? currentClient;
        if (assignedClient is List) {
          final found = assignedClient.firstWhere(
            (c) => c['clientEmail'] == widget.clientEmail,
            orElse: () => null,
          );
          if (found != null) {
            currentClient = Map<String, dynamic>.from(found);
          }
        } else if (assignedClient is Map) {
          currentClient = Map<String, dynamic>.from(assignedClient);
        }

        if (currentClient == null) {
          throw Exception('Client details not found');
        }

        String? shiftDate;
        String? shiftStartTime;
        String? shiftEndTime;
        dynamic shiftBreak;
        // Milestone 3.3: Capture shiftType to check for sleepover disturbance
        String? shiftType;

        if (currentClient['schedule'] != null &&
            currentClient['schedule'] is List) {
          final scheduleList = currentClient['schedule'] as List;
          if (selectedShiftIndex >= 0 &&
              selectedShiftIndex < scheduleList.length) {
            final schedule = scheduleList[selectedShiftIndex];
            shiftDate = schedule['date'];
            shiftStartTime = schedule['startTime'];
            shiftEndTime = schedule['endTime'];
            shiftBreak = schedule['break'];
            shiftType = schedule['shiftType']?.toString();
          }
        } else {
          // Fallback to legacy format
          List<dynamic> dates = currentClient['dateList'] ?? [];
          List<dynamic> startTimes = currentClient['startTimeList'] ?? [];
          List<dynamic> endTimes = currentClient['endTimeList'] ?? [];
          List<dynamic> breaks = currentClient['breakList'] ?? [];

          if (selectedShiftIndex >= 0 && selectedShiftIndex < dates.length) {
            shiftDate = dates[selectedShiftIndex]?.toString();
            shiftStartTime = startTimes[selectedShiftIndex]?.toString();
            shiftEndTime = endTimes[selectedShiftIndex]?.toString();
            shiftBreak = breaks[selectedShiftIndex];
          }
        }

        // Confirm details with user first
        final confirmChoice = await _showConfirmShiftDialog({
          'date': shiftDate,
          'startTime': shiftStartTime,
          'endTime': shiftEndTime,
          'break': shiftBreak,
        });

        if (confirmChoice == 'cancel') {
          // Keep timer running
          return;
        } else if (confirmChoice == 'reselect') {
          continue; // Loop back to shift selection
        }

        // Milestone 3.3: SCHADS Clause 25.7 Sleepover Disturbance Check
        // If the selected shift is a sleepover, check if the worker was disturbed.
        List<Map<String, dynamic>>? disturbances;
        bool convertedToActiveNight = false;
        if (shiftType == 'sleepover') {
          final disturbanceResult = await _showSleepoverDisturbanceDialog();
          if (disturbanceResult == null) {
            // Worker chose to cancel or back out of clock-out
            return;
          }
          final rawDist = disturbanceResult['disturbances'];
          if (rawDist is List) {
            disturbances = rawDist
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
          }
          convertedToActiveNight =
              disturbanceResult['convertedToActiveNight'] == true;
        }

        // If confirmed, stop the timer first!
        await _stopTimer(timerModel);

        pendingSave = {
          'userEmail': widget.userEmail,
          'clientEmail': widget.clientEmail,
          'workedTime': formattedTime,
          'shiftIndex': selectedShiftIndex,
          'shiftDate': shiftDate,
          'shiftStartTime': shiftStartTime,
          'shiftEndTime': shiftEndTime,
          'shiftBreak': shiftBreak,
          // Milestone 3.3 fields for offline queue and server payload
          'shiftType': shiftType,
          'disturbances': disturbances,
          'convertedToActiveNight': convertedToActiveNight,
          'clientRequestId':
              '${DateTime.now().microsecondsSinceEpoch}-${widget.clientEmail.hashCode}',
        };

        final response = await apiMethod.setWorkedTime(
          widget.userEmail,
          widget.clientEmail,
          formattedTime,
          selectedShiftIndex,
          shiftDate: shiftDate,
          shiftStartTime: shiftStartTime,
          shiftEndTime: shiftEndTime,
          shiftBreak: shiftBreak,
          clientRequestId: pendingSave['clientRequestId'] as String?,
          // Milestone 3.3 parameters
          shiftType: shiftType,
          disturbances: disturbances,
          convertedToActiveNight: convertedToActiveNight,
        );

        if (response != null) {
          success = true;
          // Update local data with response
          setState(() {
            if (response is Map) {
              clientAndAppointmentData = response;
            } else {
              _loadClientData();
            }
          });

          await _loadClientData();

          if (mounted) {
            final isConverted =
                convertedToActiveNight ||
                (response is Map &&
                    response['data'] is Map &&
                    response['data']['convertedToActiveNight'] == true);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isConverted
                      ? 'Shift saved · Converted to Active Night under SCHADS Award (Disturbance > 60 min)'
                      : AppLocalizations.of(context)!.timeUpdatedSuccessfully,
                ),
              ),
            );
          }
        }
      } catch (e) {
        debugPrint('Error in _setWorkedTime: $e');

        final connectivity = await Connectivity().checkConnectivity();
        final offline = !connectivity.any(
          (result) => result != ConnectivityResult.none,
        );
        final text = e.toString().toLowerCase();
        final networkFailure =
            text.contains('socketexception') ||
            text.contains('timeoutexception') ||
            text.contains('failed host lookup') ||
            text.contains('network is unreachable');
        if (pendingSave != null && (offline || networkFailure)) {
          await OfflineOutbox.instance.enqueue(
            kind: 'worked_time',
            label: 'Worked time — ${pendingSave['clientEmail']}',
            args: Map<String, dynamic>.from(pendingSave),
            idempotencyKey: pendingSave['clientRequestId'] as String?,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!.workedTimeQueuedOffline,
                ),
              ),
            );
          }
          return;
        }

        if (mounted) {
          final choice = await _showInvalidShiftDialog(e.toString());
          if (choice == 'reselect') {
            shouldRetry = true;
          } else if (choice == 'resume') {
            shouldRetry = false;
            await _resumeTimer(seconds);
          } else {
            shouldRetry = false;
          }
        } else {
          shouldRetry = false;
        }
      }
    }
  }

  Future<void> _resumeTimer(int seconds) async {
    try {
      final sharedPrefs = SharedPreferencesUtils();
      await sharedPrefs.init();
      final organizationId = sharedPrefs.getString('organizationId');

      // Start the timer on backend
      await apiMethod.startTimer(
        userEmail: widget.userEmail,
        clientEmail: widget.clientEmail,
        organizationId: organizationId,
      );

      // Start the timer locally with the subtract duration to maintain correct elapsed seconds
      final success = await timerModel.startTimer(
        widget.userEmail,
        widget.clientEmail,
        startTime: DateTime.now().subtract(Duration(seconds: seconds)),
      );

      if (success) {
        timerModel.setTimerClientEmail(widget.clientEmail);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.timerResumedSuccessfully,
              ),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error resuming timer: $e');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error resuming timer: $e')));
      }
    }
  }

  Future<String?> _showConfirmShiftDialog(Map<String, dynamic> shift) async {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(BauhausDesign.space5),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 2,
              ),
              boxShadow: const [BauhausDesign.shadowHardLg],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CONFIRM SHIFT ASSOCIATION',
                  style: GoogleFonts.oswald(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: TerminalTheme.secondary,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space4),
                Text(
                  'Are you sure you want to end your shift and link it to this scheduled shift?\n\n'
                  'Date: ${shift['date']}\n'
                  'Time: ${shift['startTime']} - ${shift['endTime']}\n'
                  'Break: ${shift['break'] ?? 'None'}',
                  style: GoogleFonts.inter(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space5),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: TerminalTheme.success,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 1.5,
                          ),
                          boxShadow: const [BauhausDesign.shadowHardSm],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop('confirm'),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'CONFIRM',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.oswald(
                                  color: Theme.of(context).colorScheme.surface,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: TerminalTheme.accent,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 1.5,
                          ),
                          boxShadow: const [BauhausDesign.shadowHardSm],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop('reselect'),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'RE-SELECT',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.oswald(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BauhausDesign.space2),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                      width: 1.5,
                    ),
                    boxShadow: const [BauhausDesign.shadowHardSm],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop('cancel'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'CANCEL & KEEP TIMER RUNNING',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.oswald(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool?> _showResumeTimerDialog() async {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(BauhausDesign.space5),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 2,
              ),
              boxShadow: const [BauhausDesign.shadowHardLg],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RESUME TIMER?',
                  style: GoogleFonts.oswald(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: TerminalTheme.primary,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space4),
                Text(
                  'You cancelled ending the shift. Do you want to resume the timer where it left off?',
                  style: GoogleFonts.inter(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space5),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: TerminalTheme.success,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 1.5,
                          ),
                          boxShadow: const [BauhausDesign.shadowHardSm],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(true),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'RESUME TIMER',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.oswald(
                                  color: Theme.of(context).colorScheme.surface,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainer,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 1.5,
                          ),
                          boxShadow: const [BauhausDesign.shadowHardSm],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(false),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'DISCARD TIMER',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.oswald(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String?> _showInvalidShiftDialog(String errorMessage) async {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(BauhausDesign.space5),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 2,
              ),
              boxShadow: const [BauhausDesign.shadowHardLg],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SHIFT DETAILS INVALID',
                  style: GoogleFonts.oswald(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: TerminalTheme.primary,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space4),
                Text(
                  'Selected shift is invalid.\n\nError: $errorMessage\n\n'
                  'Please select the correct shift, or resume the timer.',
                  style: GoogleFonts.inter(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space5),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: TerminalTheme.accent,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                      width: 1.5,
                    ),
                    boxShadow: const [BauhausDesign.shadowHardSm],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop('reselect'),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'RE-SELECT CORRECT SHIFT',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.oswald(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: BauhausDesign.space2),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: TerminalTheme.success,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 1.5,
                          ),
                          boxShadow: const [BauhausDesign.shadowHardSm],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop('resume'),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'RESUME TIMER',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.oswald(
                                  color: Theme.of(context).colorScheme.surface,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space2),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainer,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 1.5,
                          ),
                          boxShadow: const [BauhausDesign.shadowHardSm],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop('cancel'),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'DISCARD TIMER',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.oswald(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Update the _loadClientData method to handle errors better
  Future<void> _loadClientData() async {
    try {
      final response = await apiMethod.getClientAndAppointmentData(
        widget.userEmail,
        widget.clientEmail,
      );

      if (mounted) {
        setState(() {
          if (response != null && response is Map) {
            clientAndAppointmentData = response;
            // Also update clientDetails if needed
            clientDetails =
                clientAndAppointmentData['data']?['clientDetails']
                        ?.isNotEmpty ==
                    true
                ? clientAndAppointmentData['data']!['clientDetails'][0]
                : null;
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading client data: $e');
      // Don't throw the error, just log it
    }
  }

  /// Milestone 3.3: SCHADS Clause 25.7 Sleepover disturbance prompt dialog.
  /// Prompts the support worker on clock-out if they experienced disturbance during
  /// a sleepover shift. If cumulative disturbance exceeds 60 minutes, flags the shift
  /// to convert to Active Night hourly billing and payroll.
  Future<Map<String, dynamic>?> _showSleepoverDisturbanceDialog() async {
    final l10n = AppLocalizations.of(context)!;
    int durationMinutes = 0;
    final reasonController = TextEditingController();
    bool hadDisturbance = false;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isConverted = hadDisturbance && durationMinutes > 60;
          return AlertDialog(
            backgroundColor: Theme.of(context).colorScheme.surface,
            shape: const RoundedRectangleBorder(
              side: BorderSide(color: TerminalTheme.neutral, width: 2),
            ),
            title: Text(
              l10n.sleepoverCheckTitle,
              style: GoogleFonts.oswald(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                letterSpacing: 1.0,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.sleepoverDisturbanceQuestion,
                    style: TextStyle(
                      fontSize: 14,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: !hadDisturbance
                                ? TerminalTheme.primary.withValues(alpha: 0.15)
                                : null,
                            side: BorderSide(
                              color: !hadDisturbance
                                  ? TerminalTheme.primary
                                  : Theme.of(context).colorScheme.outline,
                              width: 1.5,
                            ),
                          ),
                          onPressed: () =>
                              setDialogState(() => hadDisturbance = false),
                          child: Text(l10n.sleepoverNoQuiet),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: hadDisturbance
                                ? TerminalTheme.warning.withValues(alpha: 0.2)
                                : null,
                            side: BorderSide(
                              color: hadDisturbance
                                  ? TerminalTheme.warning
                                  : Theme.of(context).colorScheme.outline,
                              width: 1.5,
                            ),
                          ),
                          onPressed: () =>
                              setDialogState(() => hadDisturbance = true),
                          child: Text(l10n.sleepoverYesDisturbed),
                        ),
                      ),
                    ],
                  ),
                  if (hadDisturbance) ...[
                    const SizedBox(height: 16),
                    TextField(
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.sleepoverDisturbanceMinutes,
                        border: const OutlineInputBorder(),
                        hintText: l10n.sleepoverMinutesHint,
                      ),
                      onChanged: (val) {
                        setDialogState(() {
                          durationMinutes = int.tryParse(val.trim()) ?? 0;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reasonController,
                      decoration: InputDecoration(
                        labelText: l10n.sleepoverDisturbanceReason,
                        border: const OutlineInputBorder(),
                        hintText: l10n.sleepoverDisturbanceReasonHint,
                      ),
                      maxLines: 2,
                    ),
                    if (isConverted) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: TerminalTheme.warning.withValues(alpha: 0.15),
                          border: Border.all(color: TerminalTheme.warning),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: TerminalTheme.warning,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.sleepoverConversionWarning,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(null),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () {
                  final disturbances = hadDisturbance && durationMinutes > 0
                      ? [
                          {
                            'startTime': DateTime.now()
                                .subtract(Duration(minutes: durationMinutes))
                                .toIso8601String(),
                            'endTime': DateTime.now().toIso8601String(),
                            'durationMinutes': durationMinutes,
                            'reason': reasonController.text.trim(),
                          },
                        ]
                      : <Map<String, dynamic>>[];
                  Navigator.of(dialogContext).pop({
                    'disturbances': disturbances,
                    'convertedToActiveNight': isConverted,
                  });
                },
                child: Text(l10n.confirm),
              ),
            ],
          );
        },
      ),
    );
    // Note: Do not manually call reasonController.dispose() synchronously here;
    // the dialog route exit transition may still be active and rebuild the TextField.
    return result;
  }

  /// Milestone 3.1: NDIS Short-Notice Cancellation dialog and billing invocation.
  Future<void> _showCancellationDialog(
    Map<String, dynamic> shift,
    String shiftId,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final now = DateTime.now();
    DateTime shiftStart = now;
    if (shift['date'] != null && shift['startTime'] != null) {
      final parsedDate = DateTime.tryParse(shift['date'].toString());
      if (parsedDate != null) {
        final timeParts = shift['startTime'].toString().split(':');
        if (timeParts.length >= 2) {
          shiftStart = DateTime(
            parsedDate.year,
            parsedDate.month,
            parsedDate.day,
            int.tryParse(timeParts[0]) ?? 0,
            int.tryParse(timeParts[1]) ?? 0,
          );
        }
      }
    }
    final diffHours = shiftStart.difference(now).inMinutes / 60.0;
    final noticeHours = diffHours < 0 ? 0.0 : diffHours;
    final noticeController = TextEditingController(
      text: noticeHours.toStringAsFixed(1),
    );
    String reason = 'NSCC';
    bool isSaving = false;
    String? error;

    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: const RoundedRectangleBorder(
            side: BorderSide(color: TerminalTheme.neutral, width: 2),
          ),
          title: Text(
            l10n.cancelAndBill,
            style: GoogleFonts.oswald(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              letterSpacing: 1.0,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${clientDetails?['clientFirstName'] ?? l10n.participantFallback} · ${shift['date']} ${shift['startTime']}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: reason,
                decoration: InputDecoration(
                  labelText: l10n.cancellationReason,
                  border: const OutlineInputBorder(),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'NSCC',
                    child: Text(l10n.nsccShortNotice),
                  ),
                  DropdownMenuItem(
                    value: 'NSDH',
                    child: Text(l10n.nsdhDidNotShow),
                  ),
                ],
                onChanged: isSaving
                    ? null
                    : (value) => setDialogState(() => reason = value ?? 'NSCC'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noticeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.noticeHours,
                  border: const OutlineInputBorder(),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving
                  ? null
                  : () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() {
                        isSaving = true;
                        error = null;
                      });
                      try {
                        final response = await apiMethod
                            .createCancellationCharge(
                              shiftId: shiftId,
                              reason: reason,
                              noticeHours: double.tryParse(
                                noticeController.text.trim(),
                              ),
                            );
                        if (!dialogContext.mounted) return;
                        if (response['success'] == true) {
                          Navigator.of(dialogContext).pop(true);
                          final data = response['data'];
                          final billable = data is Map
                              ? data['billable']
                              : null;
                          final amount = data is Map
                              ? (data['amount'] as num?)?.toDouble()
                              : null;
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  billable == true
                                      ? 'Cancellation fee invoiced'
                                            '${amount != null ? ' · \$${amount.toStringAsFixed(2)}' : ''}.'
                                      : response['message']?.toString() ??
                                            'Shift cancelled. No fee applied.',
                                ),
                              ),
                            );
                            await _loadClientData();
                          }
                        } else {
                          setDialogState(() {
                            isSaving = false;
                            error =
                                response['message']?.toString() ??
                                l10n.cancellationBillingFailed;
                          });
                        }
                      } catch (e) {
                        setDialogState(() {
                          isSaving = false;
                          error = e.toString();
                        });
                      }
                    },
              child: Text(l10n.billCancellation),
            ),
          ],
        ),
      ),
    );
    // Note: Do not manually call noticeController.dispose() synchronously here;
    // the dialog route exit transition may still be active and rebuild the TextField.
  }

  Future<void> _showSwapOfferDialog(Map<String, dynamic> shift) async {
    final reasonController = TextEditingController();
    String urgency = 'Medium';
    String? error;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(BauhausDesign.space5),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 2,
              ),
              boxShadow: const [BauhausDesign.shadowHardLg],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OFFER SHIFT SWAP',
                  style: GoogleFonts.oswald(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: Theme.of(context).colorScheme.onSurface,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space4),
                Text(
                  '${shift['date']} (${shift['startTime']} - ${shift['endTime']})',
                  style: GoogleFonts.robotoMono(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space4),
                DropdownButtonFormField<String>(
                  initialValue: urgency,
                  dropdownColor: Theme.of(context).colorScheme.surface,
                  iconEnabledColor: Theme.of(
                    context,
                  ).colorScheme.onSurfaceVariant,
                  style: GoogleFonts.roboto(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                  ),
                  decoration: BauhausDesign.inputDecoration(context, 'Urgency')
                      .copyWith(
                        labelText: 'URGENCY',
                        labelStyle: GoogleFonts.oswald(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 0.5,
                        ),
                      ),
                  items: ['Low', 'Medium', 'High']
                      .map(
                        (e) => DropdownMenuItem(
                          value: e,
                          child: Text(
                            e,
                            style: GoogleFonts.roboto(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => urgency = v!),
                ),
                const SizedBox(height: BauhausDesign.space3),
                TextField(
                  controller: reasonController,
                  decoration: BauhausDesign.inputDecoration(context, 'Reason')
                      .copyWith(
                        labelText: 'REASON',
                        labelStyle: GoogleFonts.oswald(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 0.5,
                        ),
                      ),
                  maxLines: 2,
                ),
                if (error != null) ...[
                  const SizedBox(height: BauhausDesign.space2),
                  Text(
                    error!,
                    style: const TextStyle(color: TerminalTheme.error),
                  ),
                ],
                const SizedBox(height: BauhausDesign.space5),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 1.5,
                          ),
                          boxShadow: const [BauhausDesign.shadowHardSm],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => Navigator.pop(context),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'CANCEL',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.oswald(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: BauhausDesign.space3),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: TerminalTheme.primary,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 1.5,
                          ),
                          boxShadow: const [BauhausDesign.shadowHardSm],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () async {
                              final sharedPrefs = SharedPreferencesUtils();
                              await sharedPrefs.init();
                              final organizationId = sharedPrefs.getString(
                                'organizationId',
                              );
                              final userId =
                                  sharedPrefs.getString('userId') ??
                                  widget.userEmail;

                              if (organizationId == null) {
                                setState(
                                  () => error = 'Organization ID not found',
                                );
                                return;
                              }

                              final details = {
                                'date': shift['date'],
                                'startTime': shift['startTime'],
                                'endTime': shift['endTime'],
                                'break': shift['break'],
                                'clientName':
                                    '${clientDetails?['clientFirstName'] ?? ''} ${clientDetails?['clientLastName'] ?? ''}'
                                        .trim(),
                                'clientEmail': widget.clientEmail,
                                'reason': reasonController.text,
                                'urgency': urgency,
                              };

                              if (shift['ndisItem'] != null) {
                                details['ndisItem'] = shift['ndisItem'];
                              }

                              if (!context.mounted) return;
                              Navigator.pop(context);

                              try {
                                final response = await apiMethod
                                    .createSwapOffer(
                                      organizationId: organizationId,
                                      userId: userId,
                                      userEmail: widget.userEmail,
                                      details: details,
                                    );

                                if (response['success'] == true) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          AppLocalizations.of(
                                            context,
                                          )!.swapOfferCreated,
                                        ),
                                      ),
                                    );
                                  }
                                } else {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Failed: ${response['message']}',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              } catch (e) {
                                debugPrint('Error creating swap: $e');
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'OFFER',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.oswald(
                                  color: Theme.of(context).colorScheme.surface,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionCell(Map<String, dynamic> shift) {
    bool isPast = false;
    final dateStr = shift['date'];
    if (dateStr != null) {
      try {
        final shiftDate = DateTime.parse(dateStr);
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        isPast = shiftDate.isBefore(today);
      } catch (_) {}
    }

    final shiftId =
        shift['shiftId']?.toString() ??
        shift['_id']?.toString() ??
        shift['id']?.toString();

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: BauhausDesign.space1,
        horizontal: 2,
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isPast
                  ? Theme.of(context).colorScheme.surfaceContainer
                  : TerminalTheme.accent,
              border: Border.all(
                color: isPast
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : Theme.of(context).colorScheme.outline,
                width: 1.5,
              ),
              boxShadow: isPast ? null : const [BauhausDesign.shadowHardXs],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: isPast ? null : () => _showSwapOfferDialog(shift),
                child: Icon(
                  Icons.swap_horiz,
                  color: isPast
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : Theme.of(context).colorScheme.onSurface,
                  size: 16,
                ),
              ),
            ),
          ),
          if (shiftId != null && shiftId.isNotEmpty) ...[
            const SizedBox(width: 4),
            // Milestone 3.1: NDIS Cancellation & billing button
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isPast
                    ? Theme.of(context).colorScheme.surfaceContainer
                    : TerminalTheme.warning,
                border: Border.all(
                  color: isPast
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : Theme.of(context).colorScheme.outline,
                  width: 1.5,
                ),
                boxShadow: isPast ? null : const [BauhausDesign.shadowHardXs],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: isPast
                      ? null
                      : () => _showCancellationDialog(shift, shiftId),
                  child: Icon(
                    Icons.cancel_outlined,
                    color: isPast
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : Theme.of(context).colorScheme.onSurface,
                    size: 16,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Widget _buildProgressIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 2,
              ),
              boxShadow: const [BauhausDesign.shadowHard],
            ),
            child: const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(TerminalTheme.primary),
              strokeWidth: 4,
            ),
          ),
          const SizedBox(height: BauhausDesign.space5),
          Text(
            'LOADING APPOINTMENT DETAILS...',
            style: GoogleFonts.oswald(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.bold,
              fontSize: 14,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  List<TableRow> _buildTableRows() {
    List<TableRow> rows = [];

    debugPrint('Building table rows for client: ${widget.clientEmail}');

    // Add the heading with modern styling
    rows.add(
      TableRow(
        decoration: BoxDecoration(
          color: TerminalTheme.primary.withValues(alpha: 0.1),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(BauhausDesign.radiusSm),
            topRight: Radius.circular(BauhausDesign.radiusSm),
          ),
        ),
        children: [
          _buildTableHeader("Date"),
          _buildTableHeader("Start"),
          _buildTableHeader("End"),
          _buildTableHeader("Break"),
          _buildTableHeader("Swap"),
        ],
      ),
    );

    // Check if assignedClient exists and has schedule data
    if (clientAndAppointmentData['data'] != null &&
        clientAndAppointmentData['data']['assignedClient'] != null) {
      final assignedClient = clientAndAppointmentData['data']['assignedClient'];

      // Handle both new format (schedule array) and legacy format (individual arrays)
      if (assignedClient['schedule'] != null &&
          assignedClient['schedule'] is List) {
        // New format with schedule array
        final scheduleList = assignedClient['schedule'] as List;
        for (int i = 0; i < scheduleList.length; i++) {
          final schedule = scheduleList[i];
          rows.add(
            _buildTableRow(
              schedule['date'] ?? 'N/A',
              schedule['startTime'] ?? 'N/A',
              schedule['endTime'] ?? 'N/A',
              schedule['break'] ?? 'N/A',
              i,
              schedule is Map<String, dynamic>
                  ? schedule
                  : Map<String, dynamic>.from(schedule),
            ),
          );
        }
      } else {
        // Legacy format with separate arrays
        final dateList = assignedClient['dateList'] as List? ?? [];
        final startTimeList = assignedClient['startTimeList'] as List? ?? [];
        final endTimeList = assignedClient['endTimeList'] as List? ?? [];
        final breakList = assignedClient['breakList'] as List? ?? [];

        final maxLength = [
          dateList.length,
          startTimeList.length,
          endTimeList.length,
          breakList.length,
        ].reduce((a, b) => a > b ? a : b);

        for (int i = 0; i < maxLength; i++) {
          final scheduleMap = {
            'date': i < dateList.length ? dateList[i].toString() : 'N/A',
            'startTime': i < startTimeList.length
                ? startTimeList[i].toString()
                : 'N/A',
            'endTime': i < endTimeList.length
                ? endTimeList[i].toString()
                : 'N/A',
            'break': i < breakList.length ? breakList[i].toString() : 'N/A',
          };
          rows.add(
            _buildTableRow(
              scheduleMap['date']!,
              scheduleMap['startTime']!,
              scheduleMap['endTime']!,
              scheduleMap['break']!,
              i,
              scheduleMap,
            ),
          );
        }
      }
    }

    return rows;
  }

  Widget _buildTableHeader(String title) {
    return Container(
      color: Theme.of(context).colorScheme.outline,
      padding: const EdgeInsets.symmetric(
        vertical: BauhausDesign.space3,
        horizontal: BauhausDesign.space1,
      ),
      child: Text(
        title.toUpperCase(),
        textAlign: TextAlign.center,
        style: GoogleFonts.oswald(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.surface,
          fontSize: 12,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  TableRow _buildTableRow(
    String date,
    String startTime,
    String endTime,
    String breakTime,
    int index,
    Map<String, dynamic> schedule,
  ) {
    return TableRow(
      decoration: BoxDecoration(
        color: index.isEven
            ? Theme.of(context).colorScheme.surface
            : Theme.of(context).colorScheme.surface,
      ),
      children: [
        _buildTableCell(date),
        _buildTableCell(startTime),
        _buildTableCell(endTime),
        _buildTableCell(breakTime),
        _buildActionCell(schedule),
      ],
    );
  }

  Widget _buildTableCell(String content) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: BauhausDesign.space3,
        horizontal: BauhausDesign.space2,
      ),
      child: Text(
        content,
        textAlign: TextAlign.center,
        style: GoogleFonts.robotoMono(
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildContent(TimerService timerService, bool isCurrentClientTimer) {
    if (clientAndAppointmentData['data'] == null) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(BauhausDesign.space6),
          padding: const EdgeInsets.all(BauhausDesign.space5),
          decoration: BauhausDesign.cardDecorationFor(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space3),
                decoration: BoxDecoration(
                  color: TerminalTheme.primary.withValues(alpha: 0.1),
                  border: Border.all(color: TerminalTheme.primary, width: 2),
                ),
                child: const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: TerminalTheme.primary,
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              Text(
                'NO CLIENT DATA FOUND',
                style: GoogleFonts.oswald(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              FilledButton.icon(
                onPressed: _retryLoadAppointmentData,
                icon: const Icon(Icons.refresh),
                label: Text(AppLocalizations.of(context)!.retryButton),
              ),
            ],
          ),
        ),
      );
    }

    final clientDetailsList =
        clientAndAppointmentData['data']['clientDetails'] as List?;
    final clientData =
        (clientDetailsList != null && clientDetailsList.isNotEmpty)
        ? clientDetailsList[0]
        : null;

    if (clientData == null) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(BauhausDesign.space6),
          padding: const EdgeInsets.all(BauhausDesign.space5),
          decoration: BauhausDesign.cardDecorationFor(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(BauhausDesign.space3),
                decoration: BoxDecoration(
                  color: TerminalTheme.primary.withValues(alpha: 0.1),
                  border: Border.all(color: TerminalTheme.primary, width: 2),
                ),
                child: const Icon(
                  Icons.error_outline,
                  size: 48,
                  color: TerminalTheme.primary,
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              Text(
                'NO CLIENT DETAILS FOUND',
                style: GoogleFonts.oswald(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: BauhausDesign.space4),
              FilledButton.icon(
                onPressed: _retryLoadAppointmentData,
                icon: const Icon(Icons.refresh),
                label: Text(AppLocalizations.of(context)!.retryButton),
              ),
            ],
          ),
        ),
      );
    }

    // A clock-in only works when the server can resolve the shift: SIL shifts
    // are resolved from the synthesised `schedule`, legacy rows from
    // `dateList`. With neither there is nothing to log against, so the timer
    // is hidden instead of failing with "Selected shift index is invalid".
    final showTimer =
        _hasClockableShift() ||
        (timerService.isRunning && isCurrentClientTimer);

    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(BauhausDesign.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Client Info Card
                _buildClientInfoCard(clientData),
                const SizedBox(height: BauhausDesign.space6),

                // Preferences & Care Notes
                _buildPreferencesCard(clientData),
                const SizedBox(height: BauhausDesign.space6),

                // Schedule Table Card
                _buildScheduleCard(),
                const SizedBox(height: BauhausDesign.space6),

                // Visit History
                _buildHistoryCard(timerService),
                const SizedBox(height: BauhausDesign.space6),

                // Timer Section
                if (showTimer) ...[
                  // TimerService is a ChangeNotifier, but timerServiceProvider
                  // only hands back that instance: its Notifier never re-emits
                  // a new state, so ref.watch cannot rebuild this screen when
                  // the clock starts or stops. Listening to the notifier is
                  // what makes the control flip to END SHIFT in place instead
                  // of only after reopening the participant.
                  ListenableBuilder(
                    listenable: timerService,
                    builder: (context, _) => _buildTimerSection(timerService),
                  ),
                  const SizedBox(height: BauhausDesign.space6),
                ],

                // Action Buttons
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Whether the loaded payload offers at least one shift to log time against.
  ///
  /// SIL roster shifts arrive as a synthesised `schedule` array on the assigned
  /// client; records created before the array format still use `dateList`.
  bool _hasClockableShift() {
    final data = clientAndAppointmentData['data'];
    if (data is! Map) return false;

    final assignedClient = data['assignedClient'];
    Map<dynamic, dynamic>? client;
    if (assignedClient is List) {
      for (final entry in assignedClient) {
        if (entry is Map && entry['clientEmail'] == widget.clientEmail) {
          client = entry;
          break;
        }
      }
    } else if (assignedClient is Map) {
      client = assignedClient;
    }
    if (client == null) return false;

    final schedule = client['schedule'];
    if (schedule is List && schedule.isNotEmpty) return true;

    final dateList = client['dateList'];
    return dateList is List && dateList.isNotEmpty;
  }

  Widget _buildPreferencesCard(Map<String, dynamic> clientData) {
    final preferences =
        clientData['preferences'] as Map<String, dynamic>? ?? {};
    final careNotes = clientData['careNotes'] as String? ?? '';

    if (preferences.isEmpty && careNotes.isEmpty) {
      return const SizedBox.shrink();
    }

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        decoration: BauhausDesign.cardDecorationFor(context),
        child: Padding(
          padding: const EdgeInsets.all(BauhausDesign.space5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(BauhausDesign.space3),
                    decoration: BoxDecoration(
                      color: TerminalTheme.secondary,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.favorite,
                      color: Theme.of(context).colorScheme.surface,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: BauhausDesign.space4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PREFERENCES & CARE',
                          style: GoogleFonts.oswald(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: BauhausDesign.space1),
                        Text(
                          'Important client needs',
                          style: TerminalTheme.textTheme(context).bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space5),
              if (careNotes.isNotEmpty)
                _buildInfoRow(Icons.medical_services, 'Care Notes', careNotes),
              ...preferences.entries.map(
                (e) => _buildInfoRow(
                  Icons.star_outline,
                  e.key.toUpperCase(),
                  e.value.toString(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Map<String, int>? _parseTimeOfDay(String timeStr) {
    try {
      final cleanTime = timeStr.trim().toUpperCase();
      int hour = 0;
      int minute = 0;

      if (cleanTime.contains('AM') || cleanTime.contains('PM')) {
        final parts = cleanTime
            .replaceAll(RegExp(r'[A-Z]'), '')
            .trim()
            .split(':');
        hour = int.parse(parts[0]);
        minute = parts.length > 1 ? int.parse(parts[1]) : 0;
        if (cleanTime.contains('PM') && hour < 12) {
          hour += 12;
        } else if (cleanTime.contains('AM') && hour == 12) {
          hour = 0;
        }
      } else {
        final parts = cleanTime.split(':');
        hour = int.parse(parts[0]);
        minute = parts.length > 1 ? int.parse(parts[1]) : 0;
      }
      return {'hour': hour, 'minute': minute};
    } catch (_) {
      return null;
    }
  }

  DateTime? getShiftEndDateTime(
    String dateStr,
    String? endTimeStr,
    String? startTimeStr,
  ) {
    try {
      final shiftDate = DateTime.parse(dateStr);
      if (endTimeStr == null) return null;

      final endParts = _parseTimeOfDay(endTimeStr);
      if (endParts == null) return null;

      var endDateTime = DateTime(
        shiftDate.year,
        shiftDate.month,
        shiftDate.day,
        endParts['hour']!,
        endParts['minute']!,
      );

      // Check if overnight shift
      if (startTimeStr != null) {
        final startParts = _parseTimeOfDay(startTimeStr);
        if (startParts != null) {
          final startMinutes = startParts['hour']! * 60 + startParts['minute']!;
          final endMinutes = endParts['hour']! * 60 + endParts['minute']!;
          if (endMinutes <= startMinutes) {
            // End time is on the next day
            endDateTime = endDateTime.add(const Duration(days: 1));
          }
        }
      }
      return endDateTime;
    } catch (_) {
      return null;
    }
  }

  Widget _buildHistoryCard(TimerService timerService) {
    if (clientAndAppointmentData['data'] == null ||
        clientAndAppointmentData['data']['assignedClient'] == null) {
      return const SizedBox.shrink();
    }
    final assignedClient = clientAndAppointmentData['data']['assignedClient'];
    final scheduleList = (assignedClient['schedule'] as List?) ?? [];

    // Filter for past visits (completed)
    final now = DateTime.now();
    final pastVisits = scheduleList.where((s) {
      try {
        final dateStr = s['date'];
        final endTimeStr = s['endTime'];
        final startTimeStr = s['startTime'];
        if (dateStr == null) return false;

        final shiftDate = DateTime.parse(dateStr);
        final today = DateTime(now.year, now.month, now.day);

        // If the timer is currently running for this client, and this shift is scheduled for today or yesterday (for overnight shifts)
        if (timerService.isRunning &&
            timerService.getTimerClientEmail() == widget.clientEmail) {
          final isToday =
              shiftDate.year == today.year &&
              shiftDate.month == today.month &&
              shiftDate.day == today.day;
          final isYesterday =
              shiftDate.year == today.subtract(const Duration(days: 1)).year &&
              shiftDate.month ==
                  today.subtract(const Duration(days: 1)).month &&
              shiftDate.day == today.subtract(const Duration(days: 1)).day;
          if (isToday || isYesterday) {
            return false;
          }
        }

        final endDateTime = getShiftEndDateTime(
          dateStr,
          endTimeStr,
          startTimeStr,
        );
        if (endDateTime != null) {
          return endDateTime.isBefore(now);
        }

        // Fallback to simple date check
        return shiftDate.isBefore(today);
      } catch (e) {
        return false;
      }
    }).toList();

    // Sort by date descending
    pastVisits.sort((a, b) {
      return b['date'].compareTo(a['date']);
    });

    final recentVisits = pastVisits.take(3).toList();

    if (recentVisits.isEmpty) return const SizedBox.shrink();

    final timeRecords = (assignedClient['timeRecords'] as List?) ?? [];
    final attendedShiftKeys = <String>{};
    for (var record in timeRecords) {
      if (record['date'] != null && record['startTime'] != null) {
        attendedShiftKeys.add('${record['date']}_${record['startTime']}');
      }
    }

    return Container(
      decoration: BauhausDesign.cardDecorationFor(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space5),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(BauhausDesign.space3),
                  decoration: BoxDecoration(
                    color: TerminalTheme.success,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.history,
                    color: Theme.of(context).colorScheme.surface,
                    size: 24,
                  ),
                ),
                const SizedBox(width: BauhausDesign.space4),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RECENT VISITS',
                      style: GoogleFonts.oswald(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: BauhausDesign.space1),
                    Text(
                      'Previous shifts logged',
                      style: TerminalTheme.textTheme(context).bodyMedium
                          ?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            thickness: 1.5,
            color: Theme.of(context).colorScheme.outline,
          ),
          ...recentVisits.asMap().entries.map((entry) {
            final idx = entry.key;
            final visit = entry.value;
            final shiftKey = '${visit['date']}_${visit['startTime']}';
            final isAttended = attendedShiftKeys.contains(shiftKey);

            return Container(
              decoration: BoxDecoration(
                border: idx < recentVisits.length - 1
                    ? Border(
                        bottom: BorderSide(
                          color: Theme.of(context).colorScheme.outline,
                          width: 1.5,
                        ),
                      )
                    : null,
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(BauhausDesign.space1),
                  decoration: BoxDecoration(
                    color: isAttended
                        ? TerminalTheme.success.withValues(alpha: 0.1)
                        : TerminalTheme.error.withValues(alpha: 0.1),
                    border: Border.all(
                      color: isAttended
                          ? TerminalTheme.success
                          : TerminalTheme.error,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    isAttended ? Icons.check : Icons.close,
                    color: isAttended
                        ? TerminalTheme.success
                        : TerminalTheme.error,
                    size: 16,
                  ),
                ),
                title: Text(
                  visit['date'] ?? 'Unknown Date',
                  style: GoogleFonts.oswald(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${visit['startTime']} - ${visit['endTime']}${isAttended ? '' : ' (NOT ATTENDED)'}',
                  style: GoogleFonts.robotoMono(
                    color: isAttended
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : TerminalTheme.error,
                    fontSize: 12,
                    fontWeight: isAttended
                        ? FontWeight.normal
                        : FontWeight.bold,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildClientInfoCard(Map<String, dynamic> clientData) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Container(
        decoration: BauhausDesign.cardDecorationFor(context),
        child: Padding(
          padding: const EdgeInsets.all(BauhausDesign.space5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(BauhausDesign.space3),
                    decoration: BoxDecoration(
                      color: TerminalTheme.primary,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.person,
                      color: Theme.of(context).colorScheme.surface,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: BauhausDesign.space4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CLIENT INFORMATION',
                          style: GoogleFonts.oswald(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: BauhausDesign.space1),
                        Text(
                          'Personal details and contact information',
                          style: TerminalTheme.textTheme(context).bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space5),
              _buildInfoRow(
                Icons.badge,
                'Full Name',
                '${clientData['clientFirstName'] ?? "No"} ${clientData['clientLastName'] ?? "Name"}',
              ),
              _buildInfoRow(
                Icons.email,
                'Email',
                clientData['clientEmail'] ?? "No email data found",
              ),
              _buildInfoRow(
                Icons.phone,
                'Phone',
                clientData['clientPhone'] ?? "No phone data found",
              ),
              _buildInfoRow(
                Icons.location_on,
                'Address',
                '${clientData['clientAddress'] ?? "No address data found"}, '
                    '${clientData['clientCity'] ?? ""}${clientData['clientCity'] != null && clientData['clientState'] != null ? ', ' : ''}'
                    '${clientData['clientState'] ?? ""} ${clientData['clientZip'] ?? ""}',
              ),
              const SizedBox(height: BauhausDesign.space4),
              // Navigation Button
              _buildNavigationButton(clientData),
            ],
          ),
        ),
      ),
    );
  }

  /// Navigation button to open maps with client address
  Widget _buildNavigationButton(Map<String, dynamic> clientData) {
    final address = clientData['clientAddress'] ?? '';
    final city = clientData['clientCity'] ?? '';
    final state = clientData['clientState'] ?? '';
    final zip = clientData['clientZip'] ?? '';
    final fullAddress = '$address, $city, $state $zip'.trim();

    // Don't show button if no address data
    if (address.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      height: 48,
      decoration: BoxDecoration(
        color: TerminalTheme.accent,
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHard],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            final success = await NavigationHelper.openDirectionsToAddress(
              fullAddress,
            );
            if (!success && mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppLocalizations.of(context)!.couldNotOpenMaps),
                  duration: Duration(seconds: 2),
                ),
              );
            }
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.directions,
                color: Theme.of(context).colorScheme.onSurface,
                size: 22,
              ),
              const SizedBox(width: BauhausDesign.space2),
              Text(
                (AppLocalizations.of(context)?.appointmentDetailsOpenMaps ??
                        'Get Directions')
                    .toUpperCase(),
                style: GoogleFonts.oswald(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: BauhausDesign.space4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(BauhausDesign.space2),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 1.5,
              ),
            ),
            child: Icon(
              icon,
              size: 16,
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
          const SizedBox(width: BauhausDesign.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: GoogleFonts.oswald(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space1),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard() {
    return Container(
      decoration: BauhausDesign.cardDecorationFor(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(BauhausDesign.space5),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(BauhausDesign.space3),
                  decoration: BoxDecoration(
                    color: TerminalTheme.accent,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.schedule,
                    color: Theme.of(context).colorScheme.surface,
                    size: 24,
                  ),
                ),
                const SizedBox(width: BauhausDesign.space4),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SCHEDULE DETAILS',
                      style: GoogleFonts.oswald(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: BauhausDesign.space1),
                    Text(
                      'Appointment dates and times',
                      style: TerminalTheme.textTheme(context).bodyMedium
                          ?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(
              horizontal: BauhausDesign.space5,
              vertical: BauhausDesign.space2,
            ),
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 2,
              ),
            ),
            child: Table(
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: Theme.of(context).colorScheme.outline,
                  width: 1.5,
                ),
                verticalInside: BorderSide(
                  color: Theme.of(context).colorScheme.outline,
                  width: 1.5,
                ),
              ),
              columnWidths: const {
                0: FlexColumnWidth(2.2),
                1: FlexColumnWidth(1.4),
                2: FlexColumnWidth(1.4),
                3: FlexColumnWidth(1.1),
                4: FlexColumnWidth(1.5),
              },
              children: _buildTableRows(),
            ),
          ),
          const SizedBox(height: BauhausDesign.space5),
        ],
      ),
    );
  }

  Widget _buildTimerSection(TimerService timerService) {
    final isRunning =
        timerService.isRunning &&
        timerService.getTimerClientEmail() == widget.clientEmail;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
        boxShadow: const [BauhausDesign.shadowHard],
      ),
      child: Padding(
        padding: const EdgeInsets.all(BauhausDesign.space6),
        child: Column(
          children: [
            // Timer Display
            AnimatedBuilder(
              animation: _timerPulseController,
              builder: (context, child) {
                return Transform.scale(
                  scale: isRunning ? _timerPulseAnimation.value : 1.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: BauhausDesign.space5,
                      horizontal: BauhausDesign.space6,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outline,
                        width: 2,
                      ),
                      boxShadow: const [BauhausDesign.shadowHardSm],
                    ),
                    child: Text(
                      (timerService.isRunning &&
                              (widget.clientEmail ==
                                  timerService.getTimerClientEmail()))
                          ? timerService.getFormattedTime(
                              timerService.elapsedSeconds,
                            )
                          : timerService.isRunning
                          ? "00:00:00"
                          : timerService.getFormattedTime(
                              timerService.elapsedSeconds,
                            ),
                      style: GoogleFonts.robotoMono(
                        fontSize: 38,
                        fontWeight: FontWeight.bold,
                        color: isRunning
                            ? TerminalTheme.success
                            : Theme.of(context).colorScheme.onSurface,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: BauhausDesign.space6),

            // Timer Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: Container(
                decoration: BoxDecoration(
                  color: isRunning
                      ? TerminalTheme.primary
                      : TerminalTheme.success,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 2,
                  ),
                  boxShadow: const [BauhausDesign.shadowHard],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () async {
                      if (timerService.isRunning &&
                          timerService.getTimerClientEmail() !=
                              widget.clientEmail) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Another client\'s shift is currently active',
                            ),
                          ),
                        );
                        return;
                      }
                      if (timerService.isRunning &&
                          timerService.getTimerClientEmail() ==
                              widget.clientEmail) {
                        // Start the end shift flow (will confirm, stop timer, and log shift details)
                        await _setWorkedTime(
                          elapsedSeconds: timerService.elapsedSeconds,
                        );
                      } else {
                        // Try to start new timer
                        final success = await _startTimer(timerService);
                        if (success) {
                          timerService.setTimerClientEmail(widget.clientEmail);
                          // Show success message
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                AppLocalizations.of(
                                  context,
                                )!.timerStartedSuccessfully,
                              ),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      }
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isRunning ? Icons.stop : Icons.play_arrow,
                          size: 24,
                          color: Theme.of(context).colorScheme.surface,
                        ),
                        const SizedBox(width: BauhausDesign.space2),
                        Text(
                          (isRunning ? 'End Shift' : 'Start Shift')
                              .toUpperCase(),
                          style: GoogleFonts.oswald(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.surface,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Map Button
        Container(
          width: double.infinity,
          height: 56,
          margin: const EdgeInsets.only(bottom: BauhausDesign.space4),
          decoration: BoxDecoration(
            color: TerminalTheme.accent,
            border: Border.all(
              color: Theme.of(context).colorScheme.outline,
              width: 2,
            ),
            boxShadow: const [BauhausDesign.shadowHard],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                if (clientDetails != null) {
                  final address = clientDetails?['clientAddress'] ?? '';
                  final city = clientDetails?['clientCity'] ?? '';
                  final state = clientDetails?['clientState'] ?? '';
                  final zipCode = clientDetails?['clientZipCode'] ?? '';
                  final fullAddress = '$address, $city, $state, $zipCode';
                  navigationService.openMapWithAddress(fullAddress);
                }
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.map,
                    size: 24,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'VIEW IN MAP',
                    style: GoogleFonts.oswald(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Notes Button
        Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            color: TerminalTheme.primary,
            border: Border.all(
              color: Theme.of(context).colorScheme.outline,
              width: 2,
            ),
            boxShadow: const [BauhausDesign.shadowHard],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddNotesView(
                      userEmail: widget.userEmail,
                      clientEmail: widget.clientEmail,
                      clientDetails: clientDetails,
                    ),
                  ),
                );
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.note_add,
                    size: 24,
                    color: Theme.of(context).colorScheme.surface,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'ADD NOTES',
                    style: GoogleFonts.oswald(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.surface,
                      letterSpacing: 1.0,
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

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final timerService = ref.watch(timerServiceProvider);
        final isCurrentClientTimer =
            timerService.timerClientEmail == widget.clientEmail;
        if (timerModel.elapsedSeconds == kTimerDurationInSeconds) {
          timerModel.stop();
        }

        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            title: Text(
              'CLIENT DETAILS',
              style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.onPrimary,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
            backgroundColor: TerminalTheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
            systemOverlayStyle: SystemUiOverlayStyle.light,
            scrolledUnderElevation: 0,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
            shape: Border(
              bottom: BorderSide(
                color: Theme.of(context).colorScheme.onSurface,
                width: 2,
              ),
            ),
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: isInitCompleted
              ? _buildContent(timerService, isCurrentClientTimer)
              : _buildProgressIndicator(),
        );
      },
    );
  }
}


/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [ClientAndAppointmentDetails] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class ClientAndAppointmentDetails extends StatelessWidget {
  final String userEmail;
  final String clientEmail;
  final PersistentTabController? controller;

  const ClientAndAppointmentDetails({super.key, required this.userEmail, required this.clientEmail, this.controller});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ClientAndAppointmentDetailsBody(userEmail: userEmail, clientEmail: clientEmail, controller: controller),
    );
  }
}
