import 'dart:async';

import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/core/services/navigation_service.dart';
import 'package:carenest/app/core/services/offline/offline_cache.dart';
import 'package:carenest/app/core/services/offline/offline_outbox.dart';
import 'package:carenest/app/core/services/timer_service.dart';
import 'package:carenest/app/features/Appointment/widgets/shift_selection_dialog.dart';
import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/notes/views/add_notes_view.dart';
import 'package:carenest/app/features/realtime_portal/services/location_publisher.dart';
import 'package:carenest/app/shared/utils/navigation_helper.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:persistent_bottom_nav_bar_v2/persistent_bottom_nav_bar_v2.dart';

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
  bool _loadedAppointmentDataFromCache = false;
  Map<String, dynamic>? _clientDetails;
  String _workerDisplayName = 'Employee';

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
  set clientDetails(Map<String, dynamic>? value) => _clientDetails = value;

  @override
  void initState() {
    super.initState();
    apiMethod = ref.read(apiMethodProvider);
    _setupAnimations();
    timerModel = ref.read(timerServiceProvider);
    _loadWorkerDisplayName();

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
          debugPrint('Failed to load appointment details: $error');
          if (!mounted) return null;
          setState(() {
            isInitCompleted = true;
            clientAndAppointmentData = {};
          });
          return null;
        });
  }

  Future<void> _loadWorkerDisplayName() async {
    try {
      final prefs = SharedPreferencesUtils();
      await prefs.init();
      final first = prefs.getString('firstName')?.trim() ?? '';
      final last = prefs.getString('lastName')?.trim() ?? '';
      final combined = '$first $last'.trim();
      final fallback = prefs.getString('userName')?.trim() ?? '';
      final chosen = combined.isNotEmpty
          ? combined
          : (fallback.isNotEmpty && !fallback.contains('@')
                ? fallback
                : 'Employee');
      if (mounted && chosen != _workerDisplayName) {
        setState(() => _workerDisplayName = chosen);
      }
    } catch (_) {}
  }

  String _clientDisplayName(Map<String, dynamic>? data) {
    if (data == null) return 'Participant';
    final first = (data['clientFirstName'] ?? '').toString().trim();
    final last = (data['clientLastName'] ?? '').toString().trim();
    final combined = '$first $last'.trim();
    if (combined.isNotEmpty) return combined;
    final name = (data['clientName'] ?? '').toString().trim();
    if (name.isNotEmpty && !name.contains('@')) return name;
    return 'Participant';
  }

  Map<dynamic, dynamic>? _findAssignedClientMap() {
    final data = clientAndAppointmentData['data'];
    if (data is! Map) return null;
    final assigned = data['assignedClient'];
    if (assigned is List) {
      for (final entry in assigned) {
        if (entry is Map && entry['clientEmail'] == widget.clientEmail) {
          return entry;
        }
      }
      return null;
    }
    if (assigned is Map) return assigned;
    return null;
  }

  Map<String, dynamic>? _resolveFeaturedShift(
    Map<dynamic, dynamic>? assignedClient,
  ) {
    if (assignedClient == null) return null;
    final schedule = assignedClient['schedule'];
    if (schedule is! List || schedule.isEmpty) return null;

    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    for (final entry in schedule) {
      if (entry is Map && entry['date']?.toString() == today) {
        return Map<String, dynamic>.from(entry);
      }
    }
    final first = schedule.first;
    return first is Map ? Map<String, dynamic>.from(first) : null;
  }

  double? _computeShiftDurationHours(String? startStr, String? endStr) {
    if (startStr == null || endStr == null) return null;
    final startParts = _parseTimeOfDay(startStr);
    final endParts = _parseTimeOfDay(endStr);
    if (startParts == null || endParts == null) return null;
    final startMin = startParts['hour']! * 60 + startParts['minute']!;
    var endMin = endParts['hour']! * 60 + endParts['minute']!;
    if (endMin <= startMin) endMin += 24 * 60;
    return (endMin - startMin) / 60.0;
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
        final elapsedSeconds = DateTime.now().difference(startTime).inSeconds;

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
      debugPrint('Error syncing timer with server: $e');
    }
  }

  void _setupAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 450),
      vsync: this,
    );
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _timerPulseController = AnimationController(
      duration: const Duration(milliseconds: 1100),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeOut));
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );
    _scaleAnimation = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOutCubic),
    );
    _timerPulseAnimation = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(parent: _timerPulseController, curve: Curves.easeInOut),
    );
  }

  void _startAnimations() {
    _fadeController.forward();
    _slideController.forward();
    _scaleController.forward();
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
        timerModel.getTimerClientEmail().contains(widget.clientEmail)) {
      timerModel.stop();
      timerModel.setTimerClientEmail(widget.clientEmail);
    } else if (timerModel.isRunning &&
        (widget.clientEmail != timerModel.getTimerClientEmail())) {
      return;
    } else {
      timerModel.start();
      timerModel.setTimerClientEmail(widget.clientEmail);
    }
  }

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
      await OfflineCache.writeJson(cacheKey, Map<String, dynamic>.from(fresh));
    } else {
      final cached = await OfflineCache.readJson(cacheKey);
      if (cached != null && cached.data['data']?['clientDetails'] is List) {
        _loadedAppointmentDataFromCache = true;
        clientAndAppointmentData = cached.data;
      } else {
        _loadedAppointmentDataFromCache = false;
        clientAndAppointmentData = fresh;
      }
    }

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
    return clientAndAppointmentData;
  }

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
    if (!timerService.canStartTimer(widget.userEmail, widget.clientEmail)) {
      final activeTimer = timerService.getActiveTimerInfo();
      _showTimerConflictDialog(
        activeTimer['userEmail'],
        activeTimer['clientEmail'],
      );
      return false;
    }

    try {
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

      final success = await timerService.startTimer(
        widget.userEmail,
        widget.clientEmail,
      );

      if (success) {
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
      }
      return false;
    } catch (e) {
      debugPrint('Error starting timer: $e');
      return false;
    }
  }

  Future<void> _stopTimer(TimerService timerService) async {
    String? organizationId;
    try {
      final sharedPrefs = SharedPreferencesUtils();
      await sharedPrefs.init();
      organizationId = sharedPrefs.getString('organizationId');

      await apiMethod.stopTimer(
        userEmail: widget.userEmail,
        organizationId: organizationId,
        persistWorkedTime: false,
      );
    } catch (e) {
      debugPrint('Error stopping server timer: $e');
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

  String? _resolveActiveTrackingAppointment() {
    final assigned = _findAssignedClientMap();
    if (assigned == null) return null;

    final assignmentId = (assigned['_id'] ?? assigned['id'] ?? '').toString();
    final schedule = assigned['schedule'];
    if (schedule is List && schedule.isNotEmpty) {
      final now = DateTime.now();
      final today =
          '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}';
      final nowMinutes = now.hour * 60 + now.minute;

      var index = -1;
      for (var i = 0; i < schedule.length; i++) {
        final item = schedule[i];
        if (item is! Map || item['date']?.toString() != today) continue;
        final start = _parseMinutesOfDay(item['startTime']);
        final end = _parseMinutesOfDay(item['endTime']);
        if (start == null || end == null) continue;
        final endAdjusted = end <= start ? end + 24 * 60 : end;
        final nowAdjusted = nowMinutes < start && endAdjusted > 24 * 60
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
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})',
    ).firstMatch((value ?? '').toString().trim());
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
    final isSameWorker = activeUserEmail == widget.userEmail;
    final isSameClient = activeClientEmail == widget.clientEmail;
    final t = TerminalTheme.forContext(context);

    showDialog(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.danger,
        icon: Icons.timer_off_outlined,
        title: const Text('TIMER ALREADY RUNNING'),
        content: Text(
          'An active shift timer is currently running for '
          '${isSameWorker ? _workerDisplayName : 'another worker'} '
          'and ${isSameClient ? _clientDisplayName(clientDetails) : 'another participant'}.\n\n'
          'Please stop the current timer before starting a new shift.',
          style: t.mono(
            size: 12,
            weight: FontWeight.w500,
            color: t.text,
            height: 1.45,
          ),
        ),
        actions: [
          TerminalActionButton(
            label: 'OK',
            expand: false,
            height: 40,
            background: t.lime,
            foreground: terminalInkOn(t.lime),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }

  Future<void> _setWorkedTime({int? elapsedSeconds}) async {
    final int seconds = elapsedSeconds ?? timerModel.elapsedSeconds;
    final formattedTime = _formatTime(seconds);
    var success = false;
    var shouldRetry = true;
    Map<String, dynamic>? pendingSave;

    while (shouldRetry && !success) {
      try {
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
          final resume = await _showResumeTimerDialog();
          if (resume == true) {
            await _resumeTimer(seconds);
          }
          return;
        }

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
          final dates = (currentClient['dateList'] as List?) ?? [];
          final startTimes = (currentClient['startTimeList'] as List?) ?? [];
          final endTimes = (currentClient['endTimeList'] as List?) ?? [];
          final breaks = (currentClient['breakList'] as List?) ?? [];

          if (selectedShiftIndex >= 0 && selectedShiftIndex < dates.length) {
            shiftDate = dates[selectedShiftIndex]?.toString();
            shiftStartTime = startTimes[selectedShiftIndex]?.toString();
            shiftEndTime = endTimes[selectedShiftIndex]?.toString();
            shiftBreak = breaks[selectedShiftIndex];
          }
        }

        final confirmChoice = await _showConfirmShiftDialog({
          'date': shiftDate,
          'startTime': shiftStartTime,
          'endTime': shiftEndTime,
          'break': shiftBreak,
        });

        if (confirmChoice == 'cancel') {
          return;
        } else if (confirmChoice == 'reselect') {
          continue;
        }

        // Milestone 3.3: SCHADS Clause 25.7 Sleepover Disturbance Check
        List<Map<String, dynamic>>? disturbances;
        var convertedToActiveNight = false;
        if (shiftType == 'sleepover') {
          final disturbanceResult = await _showSleepoverDisturbanceDialog();
          if (disturbanceResult == null) {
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
          shiftType: shiftType,
          disturbances: disturbances,
          convertedToActiveNight: convertedToActiveNight,
        );

        if (response != null) {
          success = true;
          setState(() {
            if (response is Map) {
              clientAndAppointmentData = response;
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

      await apiMethod.startTimer(
        userEmail: widget.userEmail,
        clientEmail: widget.clientEmail,
        organizationId: organizationId,
      );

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

  Future<String?> _showConfirmShiftDialog(Map<String, dynamic> shift) {
    final t = TerminalTheme.forContext(context);
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.info,
        icon: Icons.event_available_outlined,
        title: const Text('CONFIRM SHIFT ASSOCIATION'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Link this completed shift to the scheduled window below?',
              style: t.mono(
                size: 12,
                weight: FontWeight.w500,
                color: t.text,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              stripeColor: t.cobalt,
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DATE: ${shift['date'] ?? 'N/A'}',
                    style: t
                        .mono(size: 11.5, weight: FontWeight.w800)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'TIME: ${shift['startTime'] ?? 'N/A'} - ${shift['endTime'] ?? 'N/A'}',
                    style: t
                        .mono(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: t.lime,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'BREAK: ${shift['break'] ?? 'None'}',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w600,
                      color: t.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TerminalActionButton(
            label: 'CANCEL & KEEP RUNNING',
            outlined: true,
            expand: false,
            height: 38,
            onPressed: () => Navigator.of(dialogContext).pop('cancel'),
          ),
          TerminalActionButton(
            label: 'RE-SELECT',
            expand: false,
            height: 38,
            background: t.orange,
            foreground: terminalInkOn(t.orange),
            onPressed: () => Navigator.of(dialogContext).pop('reselect'),
          ),
          TerminalActionButton(
            label: 'CONFIRM',
            expand: false,
            height: 38,
            background: t.lime,
            foreground: terminalInkOn(t.lime),
            onPressed: () => Navigator.of(dialogContext).pop('confirm'),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showResumeTimerDialog() {
    final t = TerminalTheme.forContext(context);
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.play_arrow,
        title: const Text('RESUME TIMER?'),
        content: Text(
          'You cancelled ending the shift. Resume the timer where it left off?',
          style: t.mono(
            size: 12,
            weight: FontWeight.w500,
            color: t.text,
            height: 1.45,
          ),
        ),
        actions: [
          TerminalActionButton(
            label: 'DISCARD TIMER',
            outlined: true,
            expand: false,
            height: 38,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          TerminalActionButton(
            label: 'RESUME TIMER',
            expand: false,
            height: 38,
            background: t.lime,
            foreground: terminalInkOn(t.lime),
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
  }

  Future<String?> _showInvalidShiftDialog(String errorMessage) {
    final t = TerminalTheme.forContext(context);
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.danger,
        icon: Icons.error_outline,
        title: const Text('SHIFT DETAILS INVALID'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TerminalNoticeBanner(
              message: errorMessage,
              isError: true,
              label: 'ERROR',
            ),
            const SizedBox(height: 12),
            Text(
              'Please select the correct shift, or resume the timer.',
              style: t.mono(
                size: 12,
                weight: FontWeight.w500,
                color: t.text,
                height: 1.4,
              ),
            ),
          ],
        ),
        actions: [
          TerminalActionButton(
            label: 'DISCARD',
            outlined: true,
            expand: false,
            height: 38,
            onPressed: () => Navigator.of(dialogContext).pop('cancel'),
          ),
          TerminalActionButton(
            label: 'RESUME TIMER',
            expand: false,
            height: 38,
            background: t.cobalt,
            foreground: terminalInkOn(t.cobalt),
            onPressed: () => Navigator.of(dialogContext).pop('resume'),
          ),
          TerminalActionButton(
            label: 'RE-SELECT SHIFT',
            expand: false,
            height: 38,
            background: t.orange,
            foreground: terminalInkOn(t.orange),
            onPressed: () => Navigator.of(dialogContext).pop('reselect'),
          ),
        ],
      ),
    );
  }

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
    }
  }

  /// Milestone 3.3: SCHADS Clause 25.7 Sleepover disturbance prompt dialog.
  Future<Map<String, dynamic>?> _showSleepoverDisturbanceDialog() async {
    final l10n = AppLocalizations.of(context)!;
    var durationMinutes = 0;
    final reasonController = TextEditingController();
    var hadDisturbance = false;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final t = TerminalTheme.forContext(context);
          final isConverted = hadDisturbance && durationMinutes > 60;
          return BauhausDialog(
            tone: BauhausDialogTone.info,
            icon: Icons.nightlight_outlined,
            title: Text(l10n.sleepoverCheckTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.sleepoverDisturbanceQuestion,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w500,
                    color: t.text,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.sleepoverNoQuiet,
                        uppercase: false,
                        outlined: hadDisturbance,
                        height: 40,
                        background: !hadDisturbance ? t.lime : null,
                        foreground: !hadDisturbance
                            ? terminalInkOn(t.lime)
                            : t.text,
                        borderColor: !hadDisturbance ? t.lime : t.line,
                        onPressed: () =>
                            setDialogState(() => hadDisturbance = false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.sleepoverYesDisturbed,
                        uppercase: false,
                        outlined: !hadDisturbance,
                        height: 40,
                        background: hadDisturbance ? t.orange : null,
                        foreground: hadDisturbance
                            ? terminalInkOn(t.orange)
                            : t.text,
                        borderColor: hadDisturbance ? t.orange : t.line,
                        onPressed: () =>
                            setDialogState(() => hadDisturbance = true),
                      ),
                    ),
                  ],
                ),
                if (hadDisturbance) ...[
                  const SizedBox(height: 14),
                  BauhausTextField(
                    label: l10n.sleepoverDisturbanceMinutes,
                    labelInside: true,
                    hintText: l10n.sleepoverMinutesHint,
                    keyboardType: TextInputType.number,
                    onChanged: (val) {
                      setDialogState(() {
                        durationMinutes = int.tryParse(val.trim()) ?? 0;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  BauhausTextField(
                    controller: reasonController,
                    label: l10n.sleepoverDisturbanceReason,
                    hintText: l10n.sleepoverDisturbanceReasonHint,
                    maxLines: 2,
                  ),
                  if (isConverted) ...[
                    const SizedBox(height: 12),
                    TerminalNoticeBanner(
                      message: l10n.sleepoverConversionWarning,
                      isError: false,
                      label: 'SCHADS',
                    ),
                  ],
                ],
              ],
            ),
            actions: [
              TerminalActionButton(
                label: l10n.cancel,
                uppercase: false,
                outlined: true,
                expand: false,
                height: 38,
                onPressed: () => Navigator.of(dialogContext).pop(null),
              ),
              TerminalActionButton(
                label: l10n.confirm,
                uppercase: false,
                expand: false,
                height: 38,
                background: t.lime,
                foreground: terminalInkOn(t.lime),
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
              ),
            ],
          );
        },
      ),
    );
    return result;
  }

  /// Milestone 3.1: NDIS Short-Notice Cancellation dialog and billing invocation.
  Future<void> _showCancellationDialog(
    Map<String, dynamic> shift,
    String shiftId,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final now = DateTime.now();
    var shiftStart = now;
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
    var reason = 'NSCC';
    var isSaving = false;
    String? error;

    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final t = TerminalTheme.forContext(context);
          final clientName = _clientDisplayName(clientDetails);
          return BauhausDialog(
            tone: BauhausDialogTone.danger,
            icon: Icons.cancel_outlined,
            title: Text(l10n.cancelAndBill.toUpperCase()),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$clientName · ${shift['date']} ${shift['startTime']}',
                  style: t
                      .mono(size: 12, weight: FontWeight.w800, color: t.text)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const SizedBox(height: 14),
                BauhausDropdownField<String>(
                  label: l10n.cancellationReason,
                  initialValue: reason,
                  enabled: !isSaving,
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
                  onChanged: (value) =>
                      setDialogState(() => reason = value ?? 'NSCC'),
                ),
                const SizedBox(height: 12),
                BauhausTextField(
                  controller: noticeController,
                  label: l10n.noticeHours,
                  enabled: !isSaving,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  TerminalNoticeBanner(message: error!, isError: true),
                ],
              ],
            ),
            actions: [
              TerminalActionButton(
                label: l10n.cancel,
                uppercase: false,
                outlined: true,
                expand: false,
                height: 38,
                onPressed: isSaving
                    ? null
                    : () => Navigator.of(dialogContext).pop(false),
              ),
              TerminalActionButton(
                label: l10n.billCancellation,
                uppercase: false,
                expand: false,
                height: 38,
                isLoading: isSaving,
                background: t.orange,
                foreground: terminalInkOn(t.orange),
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
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showSwapOfferDialog(Map<String, dynamic> shift) async {
    final reasonController = TextEditingController();
    var urgency = 'Medium';
    String? error;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final t = TerminalTheme.forContext(context);
          return BauhausDialog(
            tone: BauhausDialogTone.primary,
            icon: Icons.swap_horiz,
            title: const Text('OFFER SHIFT SWAP'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${shift['date']} (${shift['startTime']} - ${shift['endTime']})',
                  style: t
                      .mono(size: 12, weight: FontWeight.w800, color: t.lime)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const SizedBox(height: 14),
                BauhausDropdownField<String>(
                  label: 'URGENCY',
                  initialValue: urgency,
                  items: ['Low', 'Medium', 'High']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => urgency = v);
                  },
                ),
                const SizedBox(height: 12),
                BauhausTextField(
                  controller: reasonController,
                  label: 'REASON',
                  maxLines: 2,
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  TerminalNoticeBanner(message: error!, isError: true),
                ],
              ],
            ),
            actions: [
              TerminalActionButton(
                label: 'CANCEL',
                outlined: true,
                expand: false,
                height: 38,
                onPressed: () => Navigator.pop(dialogContext),
              ),
              TerminalActionButton(
                label: 'OFFER',
                expand: false,
                height: 38,
                background: t.lime,
                foreground: terminalInkOn(t.lime),
                onPressed: () async {
                  final sharedPrefs = SharedPreferencesUtils();
                  await sharedPrefs.init();
                  final organizationId = sharedPrefs.getString(
                    'organizationId',
                  );
                  final userId =
                      sharedPrefs.getString('userId') ?? widget.userEmail;

                  if (organizationId == null) {
                    setDialogState(() => error = 'Organization ID not found');
                    return;
                  }

                  final details = <String, dynamic>{
                    'date': shift['date'],
                    'startTime': shift['startTime'],
                    'endTime': shift['endTime'],
                    'break': shift['break'],
                    'clientName': _clientDisplayName(clientDetails),
                    'clientEmail': widget.clientEmail,
                    'reason': reasonController.text,
                    'urgency': urgency,
                  };

                  if (shift['ndisItem'] != null) {
                    details['ndisItem'] = shift['ndisItem'];
                  }

                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);

                  try {
                    final response = await apiMethod.createSwapOffer(
                      organizationId: organizationId,
                      userId: userId,
                      userEmail: widget.userEmail,
                      details: details,
                    );

                    if (!mounted) return;
                    if (response['success'] == true) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text(
                            AppLocalizations.of(this.context)!.swapOfferCreated,
                          ),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text('Failed: ${response['message']}'),
                        ),
                      );
                    }
                  } catch (e) {
                    debugPrint('Error creating swap: $e');
                  }
                },
              ),
            ],
          );
        },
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

  bool _hasClockableShift() {
    final client = _findAssignedClientMap();
    if (client == null) return false;
    final schedule = client['schedule'];
    if (schedule is List && schedule.isNotEmpty) return true;
    final dateList = client['dateList'];
    return dateList is List && dateList.isNotEmpty;
  }

  Map<String, int>? _parseTimeOfDay(String timeStr) {
    try {
      final cleanTime = timeStr.trim().toUpperCase();
      var hour = 0;
      var minute = 0;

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

      if (startTimeStr != null) {
        final startParts = _parseTimeOfDay(startTimeStr);
        if (startParts != null) {
          final startMinutes = startParts['hour']! * 60 + startParts['minute']!;
          final endMinutes = endParts['hour']! * 60 + endParts['minute']!;
          if (endMinutes <= startMinutes) {
            endDateTime = endDateTime.add(const Duration(days: 1));
          }
        }
      }
      return endDateTime;
    } catch (_) {
      return null;
    }
  }

  List<Map<String, dynamic>> _extractScheduleList() {
    final assignedClient = _findAssignedClientMap();
    if (assignedClient == null) return [];

    if (assignedClient['schedule'] is List) {
      return (assignedClient['schedule'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    final dateList = assignedClient['dateList'] as List? ?? [];
    final startTimeList = assignedClient['startTimeList'] as List? ?? [];
    final endTimeList = assignedClient['endTimeList'] as List? ?? [];
    final breakList = assignedClient['breakList'] as List? ?? [];
    if (dateList.isEmpty &&
        startTimeList.isEmpty &&
        endTimeList.isEmpty &&
        breakList.isEmpty) {
      return [];
    }

    final maxLength = [
      dateList.length,
      startTimeList.length,
      endTimeList.length,
      breakList.length,
    ].reduce((a, b) => a > b ? a : b);

    return List.generate(maxLength, (i) {
      return {
        'date': i < dateList.length ? dateList[i].toString() : 'N/A',
        'startTime': i < startTimeList.length
            ? startTimeList[i].toString()
            : 'N/A',
        'endTime': i < endTimeList.length ? endTimeList[i].toString() : 'N/A',
        'break': i < breakList.length ? breakList[i].toString() : 'N/A',
      };
    });
  }

  String _fullAddress(Map<String, dynamic> data) {
    final address = (data['clientAddress'] ?? '').toString().trim();
    final city = (data['clientCity'] ?? '').toString().trim();
    final state = (data['clientState'] ?? '').toString().trim();
    final zip = (data['clientZip'] ?? data['clientZipCode'] ?? '')
        .toString()
        .trim();
    final parts = [
      if (address.isNotEmpty) address,
      if (city.isNotEmpty) city,
      if (state.isNotEmpty || zip.isNotEmpty) '$state $zip'.trim(),
    ];
    return parts.join(', ');
  }

  Widget _buildHeroHeader(
    BuildContext context,
    Map<String, dynamic> clientData,
    Map<String, dynamic>? featuredShift,
    TimerService timerService,
  ) {
    final t = TerminalTheme.forContext(context);
    final isRunningHere =
        timerService.isRunning &&
        timerService.getTimerClientEmail() == widget.clientEmail;
    final isConflict = timerService.isRunning && !isRunningHere;

    final badgeLabel = isRunningHere
        ? 'IN PROGRESS'
        : isConflict
        ? 'OTHER SHIFT LIVE'
        : featuredShift != null
        ? 'SCHEDULED'
        : 'STANDBY';
    final badgeColor = isRunningHere
        ? t.lime
        : isConflict
        ? t.orange
        : t.cobalt;

    final scheduleMeta = featuredShift != null
        ? '${featuredShift['date'] ?? 'SHIFT'} • ${featuredShift['startTime'] ?? '--:--'} - ${featuredShift['endTime'] ?? '--:--'}'
        : 'NO ACTIVE WINDOW';

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1.5,
      stripeColor: badgeColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  scheduleMeta.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: badgeLabel,
                color: badgeColor,
                showLed: true,
                fontSize: 9.5,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CLIENT',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _clientDisplayName(clientData),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 16,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: t.line,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SUPPORT WORKER',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _workerDisplayName.toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 16,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if ((clientData['clientEmail'] ?? '')
              .toString()
              .trim()
              .isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.email_outlined, size: 13, color: t.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    clientData['clientEmail'].toString().trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if ((clientData['clientPhone'] ?? '')
              .toString()
              .trim()
              .isNotEmpty) ...[
            const SizedBox(height: 10),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.phone_outlined, size: 13, color: t.muted),
                const SizedBox(width: 6),
                Text(
                  clientData['clientPhone'].toString().trim(),
                  style: t
                      .mono(size: 11, weight: FontWeight.w700, color: t.text)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLocationCard(
    BuildContext context,
    Map<String, dynamic> clientData,
  ) {
    final t = TerminalTheme.forContext(context);
    final address = _fullAddress(clientData);
    final hasAddress = (clientData['clientAddress'] ?? '')
        .toString()
        .trim()
        .isNotEmpty;

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.cobalt,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Icon(
              Icons.location_on_outlined,
              color: terminalInkOn(t.cobalt),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasAddress ? 'SERVICE LOCATION' : 'LOCATION PENDING',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.cobalt,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  hasAddress ? address.toUpperCase() : 'NO ADDRESS ON FILE',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                ),
              ],
            ),
          ),
          if (hasAddress) ...[
            const SizedBox(width: 8),
            TerminalActionButton(
              label:
                  (AppLocalizations.of(context)?.appointmentDetailsOpenMaps ??
                  'MAPS'),
              outlined: true,
              expand: false,
              height: 34,
              borderColor: t.cobalt,
              foreground: t.cobalt,
              onPressed: () async {
                final success = await NavigationHelper.openDirectionsToAddress(
                  address,
                );
                if (!success && mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(this.context)!.couldNotOpenMaps,
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveNdisCard(
    BuildContext context,
    Map<String, dynamic>? featuredShift,
  ) {
    final t = TerminalTheme.forContext(context);
    final rawNdis = featuredShift?['ndisItem'];
    if (rawNdis is! Map) return const SizedBox.shrink();

    final itemName = (rawNdis['itemName'] ?? rawNdis['name'] ?? '')
        .toString()
        .trim();
    final itemNumber = (rawNdis['itemNumber'] ?? rawNdis['code'] ?? '')
        .toString()
        .trim();
    if (itemName.isEmpty && itemNumber.isEmpty) return const SizedBox.shrink();

    final durationHours = _computeShiftDurationHours(
      featuredShift?['startTime']?.toString(),
      featuredShift?['endTime']?.toString(),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TerminalPanel(
        color: t.panel,
        borderColor: t.line,
        borderWidth: 1,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'SERVICE & NDIS ITEM',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                Text(
                  'ACTIVE BILLING',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              (itemName.isNotEmpty ? itemName : 'NDIS SUPPORT').toUpperCase(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.display(
                size: 15,
                weight: FontWeight.w800,
                color: t.text,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.line, width: 1),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ITEM CODE',
                            style: t.mono(
                              size: 9,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            itemNumber.isNotEmpty ? itemNumber : 'N/A',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t
                                .mono(
                                  size: 12,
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
                    Container(
                      width: 1,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: t.line,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DURATION',
                            style: t.mono(
                              size: 9,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            durationHours != null
                                ? '${durationHours.toStringAsFixed(2)} HRS'
                                : 'N/A',
                            style: t
                                .mono(
                                  size: 12,
                                  weight: FontWeight.w800,
                                  color: t.lime,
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
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerTelemetryPanel(
    BuildContext context,
    TimerService timerService,
  ) {
    final t = TerminalTheme.forContext(context);
    final isRunning =
        timerService.isRunning &&
        timerService.getTimerClientEmail() == widget.clientEmail;
    final clockText = isRunning
        ? timerService.getFormattedTime(timerService.elapsedSeconds)
        : timerService.isRunning
        ? '00:00:00'
        : timerService.getFormattedTime(timerService.elapsedSeconds);

    return TerminalPanel(
      color: t.panel,
      borderColor: isRunning ? t.lime : t.line,
      borderWidth: 1.5,
      stripeColor: isRunning ? t.lime : t.muted,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _timerPulseController,
            builder: (context, _) => Container(
              width: 10,
              height: 10,
              color: (isRunning ? t.lime : t.muted).withValues(
                alpha: isRunning ? _timerPulseAnimation.value : 0.7,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isRunning ? 'ACTIVE SHIFT TIMER' : 'SHIFT TIMER STANDBY',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: isRunning ? t.lime : t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  clockText,
                  style: t
                      .mono(
                        size: 28,
                        weight: FontWeight.w800,
                        color: isRunning ? t.lime : t.text,
                        letterSpacing: 1.2,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
          TerminalStatusChip(
            label: isRunning ? 'LIVE' : 'READY',
            color: isRunning ? t.lime : t.cobalt,
            filled: isRunning,
            fontSize: 9.5,
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesPanel(
    BuildContext context,
    Map<String, dynamic> clientData,
  ) {
    final t = TerminalTheme.forContext(context);
    final preferences =
        clientData['preferences'] as Map<String, dynamic>? ?? {};
    final careNotes = (clientData['careNotes'] as String? ?? '').trim();

    if (preferences.isEmpty && careNotes.isEmpty) {
      return const SizedBox.shrink();
    }

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(
            title: '01 // CARE NOTES & PREFERENCES',
            trailing: '${preferences.length + (careNotes.isNotEmpty ? 1 : 0)}',
            accent: t.cobalt,
          ),
          const SizedBox(height: 10),
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            borderWidth: 1,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (careNotes.isNotEmpty) ...[
                  Text(
                    'CARE NOTES',
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    careNotes,
                    style: t.mono(
                      size: 11.5,
                      weight: FontWeight.w500,
                      color: t.text,
                      height: 1.4,
                    ),
                  ),
                  if (preferences.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Divider(color: t.line, height: 1, thickness: 1),
                    const SizedBox(height: 10),
                  ],
                ],
                for (final entry in preferences.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            entry.key.toUpperCase(),
                            style: t.mono(
                              size: 10,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: Text(
                            entry.value.toString(),
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w600,
                              color: t.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleRosterSection(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scheduleList = _extractScheduleList();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: '02 // SCHEDULE ROSTER',
          trailing:
              '${scheduleList.length} ${scheduleList.length == 1 ? 'SHIFT' : 'SHIFTS'}',
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        if (scheduleList.isEmpty)
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            borderWidth: 1,
            padding: const EdgeInsets.all(14),
            child: Text(
              'NO SCHEDULED SHIFTS FOUND',
              style: t.mono(size: 11, weight: FontWeight.w700, color: t.muted),
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < scheduleList.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _buildScheduleShiftRow(context, scheduleList[i], today),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildScheduleShiftRow(
    BuildContext context,
    Map<String, dynamic> shift,
    DateTime today,
  ) {
    final t = TerminalTheme.forContext(context);
    var isPast = false;
    final dateStr = shift['date']?.toString();
    if (dateStr != null) {
      try {
        final shiftDate = DateTime.parse(dateStr);
        isPast = shiftDate.isBefore(today);
      } catch (_) {}
    }

    final shiftId =
        shift['shiftId']?.toString() ??
        shift['_id']?.toString() ??
        shift['id']?.toString();

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: isPast ? t.muted : t.lime,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      dateStr ?? 'N/A',
                      style: t
                          .mono(
                            size: 12,
                            weight: FontWeight.w800,
                            color: isPast ? t.muted : t.text,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    if (isPast)
                      TerminalStatusChip(
                        label: 'PAST',
                        color: t.muted,
                        fontSize: 8.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${shift['startTime'] ?? 'N/A'} – ${shift['endTime'] ?? 'N/A'} • BREAK: ${shift['break'] ?? 'N/A'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 10.5,
                        weight: FontWeight.w600,
                        color: isPast ? t.muted : t.lime,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: isPast ? null : () => _showSwapOfferDialog(shift),
            child: Tooltip(
              message: 'Offer shift swap',
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isPast ? t.card : t.cobalt.withValues(alpha: 0.16),
                  border: Border.all(
                    color: isPast ? t.line : t.cobalt,
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.swap_horiz,
                  size: 18,
                  color: isPast ? t.muted : t.cobalt,
                ),
              ),
            ),
          ),
          if (shiftId != null && shiftId.isNotEmpty) ...[
            const SizedBox(width: 6),
            InkWell(
              onTap: isPast
                  ? null
                  : () => _showCancellationDialog(shift, shiftId),
              child: Tooltip(
                message: 'Cancel & bill',
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isPast ? t.card : t.orange.withValues(alpha: 0.16),
                    border: Border.all(
                      color: isPast ? t.line : t.orange,
                      width: 1.2,
                    ),
                  ),
                  child: Icon(
                    Icons.cancel_outlined,
                    size: 18,
                    color: isPast ? t.muted : t.orange,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistorySection(BuildContext context, TimerService timerService) {
    final t = TerminalTheme.forContext(context);
    final assignedClient = _findAssignedClientMap();
    if (assignedClient == null) return const SizedBox.shrink();
    final scheduleList = (assignedClient['schedule'] as List?) ?? [];

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final pastVisits = scheduleList.where((s) {
      try {
        final dateStr = s['date'];
        final endTimeStr = s['endTime'];
        final startTimeStr = s['startTime'];
        if (dateStr == null) return false;

        final shiftDate = DateTime.parse(dateStr);
        if (timerService.isRunning &&
            timerService.getTimerClientEmail() == widget.clientEmail) {
          final isToday =
              shiftDate.year == today.year &&
              shiftDate.month == today.month &&
              shiftDate.day == today.day;
          final yesterday = today.subtract(const Duration(days: 1));
          final isYesterday =
              shiftDate.year == yesterday.year &&
              shiftDate.month == yesterday.month &&
              shiftDate.day == yesterday.day;
          if (isToday || isYesterday) return false;
        }

        final endDateTime = getShiftEndDateTime(
          dateStr,
          endTimeStr,
          startTimeStr,
        );
        if (endDateTime != null) return endDateTime.isBefore(now);
        return shiftDate.isBefore(today);
      } catch (_) {
        return false;
      }
    }).toList();

    pastVisits.sort((a, b) => (b['date'] ?? '').compareTo(a['date'] ?? ''));
    final recentVisits = pastVisits.take(3).toList();
    if (recentVisits.isEmpty) return const SizedBox.shrink();

    final timeRecords = (assignedClient['timeRecords'] as List?) ?? [];
    final attendedShiftKeys = <String>{};
    for (final record in timeRecords) {
      if (record['date'] != null && record['startTime'] != null) {
        attendedShiftKeys.add('${record['date']}_${record['startTime']}');
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: '03 // RECENT VISITS',
          trailing: '${recentVisits.length} LOGGED',
          accent: t.cobalt,
        ),
        const SizedBox(height: 10),
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < recentVisits.length; i++) ...[
                if (i > 0) Divider(color: t.line, height: 1, thickness: 1),
                Builder(
                  builder: (_) {
                    final visit = recentVisits[i];
                    final shiftKey = '${visit['date']}_${visit['startTime']}';
                    final isAttended = attendedShiftKeys.contains(shiftKey);
                    final accent = isAttended ? t.lime : t.error;
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.16),
                              border: Border.all(color: accent, width: 1.2),
                            ),
                            child: Icon(
                              isAttended ? Icons.check : Icons.close,
                              size: 14,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (visit['date'] ?? 'Unknown Date').toString(),
                                  style: t
                                      .mono(
                                        size: 12,
                                        weight: FontWeight.w800,
                                        color: t.text,
                                      )
                                      .copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${visit['startTime']} - ${visit['endTime']}',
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
                              ],
                            ),
                          ),
                          TerminalStatusChip(
                            label: isAttended ? 'ATTENDED' : 'MISSED',
                            color: accent,
                            fontSize: 9,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMissingDataPanel(BuildContext context, String heading) {
    final t = TerminalTheme.forContext(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.error,
          borderWidth: 1.5,
          stripeColor: t.error,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TerminalStatusChip(label: 'UNAVAILABLE', color: t.error),
              const SizedBox(height: 12),
              Text(
                heading,
                textAlign: TextAlign.center,
                style: t.display(size: 16, weight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              TerminalActionButton(
                label: AppLocalizations.of(context)!.retryButton,
                uppercase: false,
                icon: Icons.refresh,
                onPressed: _retryLoadAppointmentData,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.line, width: 1.5),
            ),
            child: CircularProgressIndicator(color: t.lime, strokeWidth: 3),
          ),
          const SizedBox(height: 14),
          Text(
            'LOADING SHIFT DETAILS...',
            style: t.mono(
              size: 11,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleClockButtonPressed(TimerService timerService) async {
    if (timerService.isRunning &&
        timerService.getTimerClientEmail() != widget.clientEmail) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Another client's shift is currently active"),
        ),
      );
      return;
    }

    if (timerService.isRunning &&
        timerService.getTimerClientEmail() == widget.clientEmail) {
      await _setWorkedTime(elapsedSeconds: timerService.elapsedSeconds);
    } else {
      final success = await _startTimer(timerService);
      if (success == true) {
        timerService.setTimerClientEmail(widget.clientEmail);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.timerStartedSuccessfully,
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Widget _buildBottomBar(
    BuildContext context,
    TimerService timerService,
    bool showTimer,
  ) {
    final t = TerminalTheme.forContext(context);
    final isRunning =
        timerService.isRunning &&
        timerService.getTimerClientEmail() == widget.clientEmail;

    return TerminalBottomActionBar(
      child: Row(
        children: [
          Expanded(
            child: TerminalActionButton(
              label: 'ADD NOTE',
              icon: Icons.note_add_outlined,
              outlined: true,
              height: 46,
              borderColor: t.line,
              foreground: t.text,
              onPressed: () {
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
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: showTimer
                ? TerminalActionButton(
                    label: isRunning ? 'END SHIFT' : 'START SHIFT',
                    icon: isRunning ? Icons.stop : Icons.timer_outlined,
                    height: 46,
                    background: isRunning ? t.orange : t.lime,
                    foreground: terminalInkOn(isRunning ? t.orange : t.lime),
                    onPressed: () => _handleClockButtonPressed(timerService),
                  )
                : TerminalActionButton(
                    label: 'VIEW IN MAP',
                    icon: Icons.map_outlined,
                    height: 46,
                    background: t.cobalt,
                    foreground: terminalInkOn(t.cobalt),
                    onPressed: () {
                      if (clientDetails != null) {
                        final fullAddress = _fullAddress(clientDetails!);
                        if (fullAddress.isNotEmpty) {
                          navigationService.openMapWithAddress(fullAddress);
                        }
                      }
                    },
                  ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final t = TerminalTheme.forContext(context);
        final timerService = ref.watch(timerServiceProvider);
        final isCurrentClientTimer =
            timerService.timerClientEmail == widget.clientEmail;
        if (timerModel.elapsedSeconds == kTimerDurationInSeconds) {
          timerModel.stop();
        }

        final clientDetailsList =
            clientAndAppointmentData['data']?['clientDetails'] as List?;
        final clientData =
            (clientDetailsList != null && clientDetailsList.isNotEmpty)
            ? Map<String, dynamic>.from(clientDetailsList[0] as Map)
            : null;
        final assignedClient = _findAssignedClientMap();
        final featuredShift = _resolveFeaturedShift(assignedClient);
        final showTimer =
            _hasClockableShift() ||
            (timerService.isRunning && isCurrentClientTimer);

        return Scaffold(
          backgroundColor: t.bg,
          appBar: TerminalAppBar(
            title: 'SHIFT DETAILS',
            centerTitle: false,
            actions: [
              Center(
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: t.onPrimary, width: 1.2),
                    ),
                    child: Text(
                      _loadedAppointmentDataFromCache
                          ? 'CACHE // SYNC'
                          : 'NDIS // LIVE',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.onPrimary,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: !isInitCompleted
              ? _buildProgressIndicator(context)
              : clientAndAppointmentData['data'] == null
              ? _buildMissingDataPanel(context, 'NO CLIENT DATA FOUND')
              : clientData == null
              ? _buildMissingDataPanel(context, 'NO CLIENT DETAILS FOUND')
              : FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: ListenableBuilder(
                      listenable: timerService,
                      builder: (context, _) => SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TerminalSectionBar(
                              title: 'CLIENT INFORMATION',
                              trailing: featuredShift != null
                                  ? 'NDIS // LIVE'
                                  : 'STANDBY',
                              accent: t.lime,
                            ),
                            const SizedBox(height: 10),
                            _buildHeroHeader(
                              context,
                              clientData,
                              featuredShift,
                              timerService,
                            ),
                            const SizedBox(height: 12),
                            _buildLocationCard(context, clientData),
                            const SizedBox(height: 12),
                            _buildActiveNdisCard(context, featuredShift),
                            if (showTimer) ...[
                              _buildTimerTelemetryPanel(context, timerService),
                              const SizedBox(height: 16),
                            ],
                            _buildPreferencesPanel(context, clientData),
                            if (((clientData['preferences'] as Map?)
                                        ?.isNotEmpty ??
                                    false) ||
                                (clientData['careNotes']?.toString().trim() ??
                                        '')
                                    .isNotEmpty)
                              const SizedBox(height: 16),
                            _buildScheduleRosterSection(context),
                            const SizedBox(height: 16),
                            _buildHistorySection(context, timerService),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          bottomNavigationBar:
              isInitCompleted &&
                  clientAndAppointmentData['data'] != null &&
                  clientData != null
              ? ListenableBuilder(
                  listenable: timerService,
                  builder: (context, _) =>
                      _buildBottomBar(context, timerService, showTimer),
                )
              : null,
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

  const ClientAndAppointmentDetails({
    super.key,
    required this.userEmail,
    required this.clientEmail,
    this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ClientAndAppointmentDetailsBody(
        userEmail: userEmail,
        clientEmail: clientEmail,
        controller: controller,
      ),
    );
  }
}
