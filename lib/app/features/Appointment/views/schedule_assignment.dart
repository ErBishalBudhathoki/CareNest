import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/assignment/views/enhanced_ndis_item_selection_view.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/domain/models/ndis_item.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/pricing/viewmodels/scoped_pricing_editor.dart';
import 'package:carenest/app/features/pricing/widgets/regional_price_editor.dart';
import 'package:carenest/app/features/shift_assignment/views/shift_assignment_success_view.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_time_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/flushbar_widget.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class ScheduleAssignment extends ConsumerStatefulWidget {
  final String userEmail;
  final String clientEmail;
  final String? userFullName;
  final String? clientFullName;
  final String? clientId;
  final String? organizationId;
  final String? initialDate;
  final String? initialStartTime;
  final String? initialEndTime;
  final String? initialBreakValue;
  final bool? initialHighIntensity;
  final Map<String, dynamic>? initialNdisItem;

  const ScheduleAssignment({
    super.key,
    required this.userEmail,
    required this.clientEmail,
    this.userFullName,
    this.clientFullName,
    this.clientId,
    this.organizationId,
    this.initialDate,
    this.initialStartTime,
    this.initialEndTime,
    this.initialBreakValue,
    this.initialHighIntensity,
    this.initialNdisItem,
    this.silContext,
  });

  /// SIL context (propertyId / rosterOfCareId) forwarded to the backend so the
  /// submitted schedule is mirrored into the Shift store. Null for general
  /// assignments.
  final Map<String, dynamic>? silContext;

  @override
  ConsumerState<ScheduleAssignment> createState() => _TimeAndDatePickerState();
}

class _TimeAndDatePickerState extends ConsumerState<ScheduleAssignment> {
  late DateTime _focusedDay = DateTime.now();
  // Sensible shift defaults (09:00–17:00) so the form starts valid;
  // explicit initial times still override these in initState.
  TimeOfDay _focusedTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _focusedTime1 = const TimeOfDay(hour: 17, minute: 0);
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>(
    debugLabel: 'time_date_picker_scaffold_key',
  );
  bool _isVisibleDate = true;
  bool _isVisibleTime = true;
  bool _isVisibleTime1 = true;
  String _selectedBreak = 'No';
  final List<String> breakOptionItems = ['Yes', 'No'];

  late final ApiMethod apiMethod;
  List<String> dateList = [];
  List<String> startTimeList = [];
  List<String> endTimeList = [];
  List<String> breakList = [];
  List<bool> highIntensityList = [];
  List<NDISItem?> ndisItemList = [];
  List<bool> customPricingSetList = [];
  List<double?> customPriceList = [];
  List<String?> pricingTypeList = [];
  List<String?> pricingScopeList = [];
  bool _isSubmitting = false;
  bool _isHighIntensity = false;
  String? _resolvedOrganizationId;
  String? _resolvedClientId;
  String _resolvedUserState = 'NSW';

  // NDIS Item Selection
  NDISItem? _selectedNdisItem;
  final TextEditingController _searchController = TextEditingController();

  // Custom pricing variables (for global selection)
  bool _isCustomPriceSet = false;
  double? _customPrice;
  String? _pricingType;
  String? _customPriceScope;

  // Error states
  String? _ndisError;
  String? _scheduleError;
  List<String> _validationErrors = [];

  String? get _effectiveOrganizationId {
    final candidate = (widget.organizationId?.trim().isNotEmpty ?? false)
        ? widget.organizationId
        : _resolvedOrganizationId;
    return (candidate != null && candidate.trim().isNotEmpty)
        ? candidate.trim()
        : null;
  }

  String? get _effectiveClientId {
    final widgetClientId = widget.clientId?.trim();
    if (widgetClientId != null && widgetClientId.isNotEmpty) {
      return widgetClientId;
    }
    final resolvedClientId = _resolvedClientId?.trim();
    if (resolvedClientId != null && resolvedClientId.isNotEmpty) {
      return resolvedClientId;
    }
    final emailFallback = widget.clientEmail.trim();
    return emailFallback.isNotEmpty ? emailFallback : null;
  }

  String _safePersonName(String? raw, String fallback) {
    final cleaned = (raw ?? '').trim();
    if (cleaned.isEmpty || cleaned.contains('@')) return fallback;
    return cleaned;
  }

  Future<void> _returnToAdminDashboard() async {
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
      },
    );
  }

  @override
  void initState() {
    super.initState();
    apiMethod = ref.read(app_providers.apiMethodProvider);
    _applyVoicePrefill();
    _resolvePricingContext();
  }

  void _applyVoicePrefill() {
    final initialDate = widget.initialDate?.trim();
    if (initialDate != null && initialDate.isNotEmpty) {
      final parsedDate = DateTime.tryParse(initialDate);
      if (parsedDate != null) {
        _focusedDay = DateTime(
          parsedDate.year,
          parsedDate.month,
          parsedDate.day,
        );
        _isVisibleDate = false;
      }
    }

    final startTime = _parseTimeOfDay(widget.initialStartTime);
    if (startTime != null) {
      _focusedTime = startTime;
      _isVisibleTime = false;
    }

    final endTime = _parseTimeOfDay(widget.initialEndTime);
    if (endTime != null) {
      _focusedTime1 = endTime;
      _isVisibleTime1 = false;
    }

    if (widget.initialBreakValue == 'Yes' || widget.initialBreakValue == 'No') {
      _selectedBreak = widget.initialBreakValue!;
    }

    if (widget.initialHighIntensity != null) {
      _isHighIntensity = widget.initialHighIntensity!;
    }

    final initialNdisItem = _buildInitialNdisItem(widget.initialNdisItem);
    if (initialNdisItem != null) {
      _selectedNdisItem = initialNdisItem;
    }
  }

  TimeOfDay? _parseTimeOfDay(String? rawValue) {
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})$',
    ).firstMatch(rawValue?.trim() ?? '');
    if (match == null) {
      return null;
    }

    final hour = int.tryParse(match.group(1) ?? '');
    final minute = int.tryParse(match.group(2) ?? '');
    if (hour == null || minute == null) {
      return null;
    }

    return TimeOfDay(hour: hour, minute: minute);
  }

  NDISItem? _buildInitialNdisItem(Map<String, dynamic>? rawItem) {
    if (rawItem == null || rawItem.isEmpty) {
      return null;
    }

    final itemNumber = rawItem['itemNumber']?.toString().trim() ?? '';
    if (itemNumber.isEmpty) {
      return null;
    }

    return NDISItem(
      itemNumber: itemNumber,
      itemName: rawItem['itemName']?.toString().trim() ?? '',
      supportCategoryNumber:
          rawItem['supportCategoryNumber']?.toString().trim() ?? '',
      supportCategoryName:
          rawItem['supportCategoryName']?.toString().trim() ?? '',
      registrationGroupNumber:
          rawItem['registrationGroupNumber']?.toString().trim() ?? '',
      registrationGroupName:
          rawItem['registrationGroupName']?.toString().trim() ?? '',
      unit: rawItem['unit']?.toString().trim() ?? 'H',
      type: rawItem['type']?.toString().trim() ?? 'Priced Supports',
      isQuotable: rawItem['isQuotable'] == true,
      regionalPrices: <PriceRegion, double?>{},
      supportPurposeId: rawItem['supportPurposeId']?.toString().trim() ?? '0',
      generalCategory: rawItem['generalCategory']?.toString().trim() ?? '',
      supportCategoryNumberPACE: rawItem['supportCategoryNumberPACE']
          ?.toString(),
      supportCategoryNamePACE: rawItem['supportCategoryNamePACE']?.toString(),
      nonFaceToFaceSupport: rawItem['nonFaceToFaceSupport']?.toString(),
      providerTravel: rawItem['providerTravel']?.toString(),
      shortNoticeCancellations: rawItem['shortNoticeCancellations']?.toString(),
      ndiaRequestedReports: rawItem['ndiaRequestedReports']?.toString(),
      irregularSILSupports: rawItem['irregularSILSupports']?.toString(),
    );
  }

  Future<void> _resolvePricingContext() async {
    try {
      final prefs = SharedPreferencesUtils();
      await prefs.init();

      final organizationId =
          widget.organizationId ?? prefs.getOrganizationId() ?? '';
      final userState = prefs.getString('userState') ?? 'NSW';
      String? clientId = widget.clientId;

      if (clientId == null || clientId.trim().isEmpty) {
        final clients = await apiMethod.fetchClientData();
        for (final client in clients) {
          if (client.clientEmail.toLowerCase() ==
              widget.clientEmail.toLowerCase()) {
            clientId = client.id;
            if (client.clientState != null &&
                client.clientState!.trim().isNotEmpty) {
              _resolvedUserState = client.clientState!.trim().toUpperCase();
            }
            break;
          }
        }
      }

      if ((clientId == null || clientId.trim().isEmpty) &&
          organizationId.trim().isNotEmpty) {
        final organizationClients = await apiMethod.getClientsByOrganizationId(
          organizationId,
        );
        for (final client in organizationClients) {
          final email = (client['clientEmail'] ?? '').toString().trim();
          if (email.toLowerCase() == widget.clientEmail.toLowerCase()) {
            final rawId = client['_id'] ?? client['id'] ?? client['clientId'];
            clientId = rawId?.toString();
            final clientState = client['clientState']?.toString().trim();
            if (clientState != null && clientState.isNotEmpty) {
              _resolvedUserState = clientState.toUpperCase();
            }
            break;
          }
        }
      }

      if (clientId == null || clientId.trim().isEmpty) {
        clientId = widget.clientEmail.trim();
      }

      if (!mounted) return;
      setState(() {
        _resolvedOrganizationId = organizationId.trim().isEmpty
            ? null
            : organizationId;
        _resolvedClientId = (clientId != null && clientId.trim().isNotEmpty)
            ? clientId
            : null;
        if (_resolvedUserState == 'NSW') {
          _resolvedUserState = userState.trim().isEmpty
              ? 'NSW'
              : userState.trim().toUpperCase();
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _resolvedOrganizationId =
            _resolvedOrganizationId ?? widget.organizationId;
        _resolvedClientId = _resolvedClientId ?? widget.clientId;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _addCardWidget() {
    setState(() {
      _scheduleError = null;
      _validationErrors.clear();
    });

    final validationError = _validateCurrentSchedule();
    if (validationError != null) {
      setState(() {
        _scheduleError = validationError;
      });
      return;
    }

    setState(() {
      dateList.add(DateFormat('yyyy-MM-dd').format(_focusedDay));
      startTimeList.add(_focusedTime.format(context));
      endTimeList.add(_focusedTime1.format(context));
      breakList.add(_selectedBreak);
      ndisItemList.add(_selectedNdisItem);
      highIntensityList.add(_isHighIntensity);
      customPricingSetList.add(_isCustomPriceSet);
      customPriceList.add(_customPrice);
      pricingTypeList.add(_pricingType);
      pricingScopeList.add(_customPriceScope);
      _scheduleError = null;
      _validationErrors.clear();
    });
  }

  void _clearValidationErrors() {
    if (_scheduleError != null || _validationErrors.isNotEmpty) {
      setState(() {
        _scheduleError = null;
        _validationErrors.clear();
      });
    }
  }

  String? _validateCurrentSchedule() {
    final selectedDate = DateTime(
      _focusedDay.year,
      _focusedDay.month,
      _focusedDay.day,
    );
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    if (selectedDate.isBefore(today)) {
      return AppLocalizations.of(context)!.cannotSchedulePast;
    }

    final startDateTime = DateTime(
      _focusedDay.year,
      _focusedDay.month,
      _focusedDay.day,
      _focusedTime.hour,
      _focusedTime.minute,
    );

    final rawEndDateTime = DateTime(
      _focusedDay.year,
      _focusedDay.month,
      _focusedDay.day,
      _focusedTime1.hour,
      _focusedTime1.minute,
    );

    final endDateTime = _normalizeEndDateTime(startDateTime, rawEndDateTime);

    if (!endDateTime.isAfter(startDateTime)) {
      return AppLocalizations.of(context)!.startBeforeEnd;
    }

    final duration = endDateTime.difference(startDateTime);
    if (duration.inMinutes < 30) {
      return AppLocalizations.of(context)!.minimumDuration30;
    }

    for (var i = 0; i < dateList.length; i++) {
      if (_hasTimeConflict(i, startDateTime, endDateTime)) {
        return AppLocalizations.of(context)!.timeConflictExisting;
      }
    }

    return null;
  }

  /// Inline validation for the currently picked time range.
  String? _currentTimeRangeError() {
    final start = DateTime(
      _focusedDay.year,
      _focusedDay.month,
      _focusedDay.day,
      _focusedTime.hour,
      _focusedTime.minute,
    );
    final rawEnd = DateTime(
      _focusedDay.year,
      _focusedDay.month,
      _focusedDay.day,
      _focusedTime1.hour,
      _focusedTime1.minute,
    );
    final end = _normalizeEndDateTime(start, rawEnd);
    if (!end.isAfter(start)) {
      return AppLocalizations.of(context)!.startBeforeEnd;
    }
    if (end.difference(start).inMinutes < 30) {
      return AppLocalizations.of(context)!.minimumDuration30;
    }
    return null;
  }

  List<String> _validateAllSchedules() {
    final errors = <String>[];
    if (dateList.isEmpty) {
      errors.add(AppLocalizations.of(context)!.addAtLeastOne);
      return errors;
    }
    if (_selectedNdisItem == null) {
      errors.add(AppLocalizations.of(context)!.selectNdisItem);
    }
    if (!_areListsConsistent()) {
      errors.add(AppLocalizations.of(context)!.scheduleDataInconsistent);
      return errors;
    }
    for (var i = 0; i < dateList.length; i++) {
      final scheduleError = _validateScheduleAtIndex(i);
      if (scheduleError != null) {
        errors.add(
          AppLocalizations.of(
            context,
          )!.scheduleError('${i + 1}', scheduleError),
        );
      }
    }
    for (var i = 0; i < dateList.length; i++) {
      for (var j = i + 1; j < dateList.length; j++) {
        if (_hasTimeConflictBetweenSchedules(i, j)) {
          errors.add(
            AppLocalizations.of(
              context,
            )!.timeConflictBetween('${i + 1}', '${j + 1}', dateList[i]),
          );
        }
      }
    }
    return errors;
  }

  bool _areListsConsistent() {
    final expectedLength = dateList.length;
    return startTimeList.length == expectedLength &&
        endTimeList.length == expectedLength &&
        breakList.length == expectedLength &&
        ndisItemList.length == expectedLength &&
        highIntensityList.length == expectedLength &&
        customPricingSetList.length == expectedLength &&
        customPriceList.length == expectedLength &&
        pricingTypeList.length == expectedLength;
  }

  String? _validateScheduleAtIndex(int index) {
    try {
      final scheduleDate = DateTime.parse(dateList[index]);
      final today = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );

      if (scheduleDate.isBefore(today)) {
        return AppLocalizations.of(context)!.dateCannotBePast;
      }

      final timeValidation = _validateTimeLogic(index);
      if (timeValidation != null) {
        return timeValidation;
      }

      if (ndisItemList[index] == null) {
        return AppLocalizations.of(context)!.ndisItemRequired;
      }

      if (highIntensityList[index] == true &&
          !isHighIntensityPricingItem(ndisItemList[index]!)) {
        return AppLocalizations.of(context)!.highIntensityItemMismatch;
      }

      return null;
    } catch (_) {
      return AppLocalizations.of(context)!.invalidScheduleData;
    }
  }

  String? _validateTimeLogic(int index) {
    try {
      final scheduleDate = DateTime.parse(dateList[index]);
      final scheduleRange = _buildScheduleDateTimeRange(
        scheduleDate,
        startTimeList[index],
        endTimeList[index],
      );

      if (scheduleRange == null) {
        return AppLocalizations.of(context)!.invalidTimeFormat;
      }

      final startDateTime = scheduleRange['start']!;
      final endDateTime = scheduleRange['end']!;

      if (!endDateTime.isAfter(startDateTime)) {
        return AppLocalizations.of(context)!.startBeforeEnd;
      }

      if (endDateTime.difference(startDateTime).inMinutes < 30) {
        return AppLocalizations.of(context)!.minimumDuration;
      }

      return null;
    } catch (_) {
      return AppLocalizations.of(context)!.timeValidationError;
    }
  }

  DateTime? _parseTimeString(String timeStr, DateTime date) {
    try {
      final timeParts = timeStr.split(':');
      if (timeParts.length != 2) return null;

      var hour = int.parse(timeParts[0]);
      final minuteAndPeriod = timeParts[1];

      int minute;
      var isPM = false;

      if (minuteAndPeriod.toLowerCase().contains('pm')) {
        isPM = true;
        minute = int.parse(minuteAndPeriod.split(' ')[0]);
      } else if (minuteAndPeriod.toLowerCase().contains('am')) {
        minute = int.parse(minuteAndPeriod.split(' ')[0]);
      } else {
        minute = int.parse(minuteAndPeriod);
      }

      if (isPM && hour != 12) {
        hour += 12;
      } else if (!isPM && hour == 12) {
        hour = 0;
      }

      return DateTime(date.year, date.month, date.day, hour, minute);
    } catch (_) {
      return null;
    }
  }

  DateTime _normalizeEndDateTime(DateTime startDateTime, DateTime endDateTime) {
    if (endDateTime.isBefore(startDateTime)) {
      return endDateTime.add(const Duration(days: 1));
    }
    return endDateTime;
  }

  Map<String, DateTime>? _buildScheduleDateTimeRange(
    DateTime scheduleDate,
    String startTimeStr,
    String endTimeStr,
  ) {
    final startDateTime = _parseTimeString(startTimeStr, scheduleDate);
    final rawEndDateTime = _parseTimeString(endTimeStr, scheduleDate);

    if (startDateTime == null || rawEndDateTime == null) {
      return null;
    }

    return {
      'start': startDateTime,
      'end': _normalizeEndDateTime(startDateTime, rawEndDateTime),
    };
  }

  bool _hasTimeConflict(int existingIndex, DateTime newStart, DateTime newEnd) {
    try {
      final existingScheduleDate = DateTime.parse(dateList[existingIndex]);
      final existingScheduleRange = _buildScheduleDateTimeRange(
        existingScheduleDate,
        startTimeList[existingIndex],
        endTimeList[existingIndex],
      );

      if (existingScheduleRange == null) {
        return false;
      }

      final existingStart = existingScheduleRange['start']!;
      final existingEnd = existingScheduleRange['end']!;

      return newStart.isBefore(existingEnd) && newEnd.isAfter(existingStart);
    } catch (_) {
      return false;
    }
  }

  bool _hasTimeConflictBetweenSchedules(int index1, int index2) {
    try {
      final schedule1 = _buildScheduleDateTimeRange(
        DateTime.parse(dateList[index1]),
        startTimeList[index1],
        endTimeList[index1],
      );
      final schedule2 = _buildScheduleDateTimeRange(
        DateTime.parse(dateList[index2]),
        startTimeList[index2],
        endTimeList[index2],
      );

      if (schedule1 == null || schedule2 == null) {
        return false;
      }

      final start1 = schedule1['start']!;
      final end1 = schedule1['end']!;
      final start2 = schedule2['start']!;
      final end2 = schedule2['end']!;

      return start1.isBefore(end2) && start2.isBefore(end1);
    } catch (_) {
      return false;
    }
  }

  String _format24Hour(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  double? _resolveGuideRate(NDISItem? item) {
    if (item == null) return null;
    return positivePricingValue(item.regionalPrices[PriceRegion.national]) ??
        positivePricingValue(item.regionalPrices[PriceRegion.remote]) ??
        positivePricingValue(item.regionalPrices[PriceRegion.veryRemote]);
  }

  Future<void> _openNdisPicker({int? scheduleIndex}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EnhancedNdisItemSelectionView(
          organizationId: _effectiveOrganizationId,
          clientId: _effectiveClientId,
          highIntensity: scheduleIndex != null
              ? highIntensityList[scheduleIndex]
              : _isHighIntensity,
          userState: _resolvedUserState,
        ),
      ),
    );

    if (result == null || !mounted) return;
    setState(() {
      _clearValidationErrors();
      final scopeTag = result.customPricing is Map
          ? (result.customPricing['clientSpecific'] == true ? 'CLIENT' : 'ORG')
          : null;

      if (scheduleIndex != null) {
        ndisItemList[scheduleIndex] = result.ndisItem;
        if (result.isCustomPriceSet && result.customPrice != null) {
          customPricingSetList[scheduleIndex] = true;
          customPriceList[scheduleIndex] = result.customPrice;
          pricingTypeList[scheduleIndex] = result.pricingType;
          if (pricingScopeList.length > scheduleIndex) {
            pricingScopeList[scheduleIndex] = scopeTag;
          }
        } else {
          customPricingSetList[scheduleIndex] = false;
          customPriceList[scheduleIndex] = null;
          pricingTypeList[scheduleIndex] = null;
          if (pricingScopeList.length > scheduleIndex) {
            pricingScopeList[scheduleIndex] = null;
          }
        }
      } else {
        _selectedNdisItem = result.ndisItem;
        _searchController.text =
            '${result.ndisItem.itemNumber} - ${result.ndisItem.itemName}';
        if (result.isCustomPriceSet && result.customPrice != null) {
          _isCustomPriceSet = true;
          _customPrice = result.customPrice;
          _pricingType = result.pricingType;
          _customPriceScope = scopeTag;
        } else {
          _isCustomPriceSet = false;
          _customPrice = null;
          _pricingType = null;
          _customPriceScope = null;
        }
      }
    });
  }

  /// Opens the scoped `$ PRICE OVERRIDE` editor preserving BOTH
  /// organisation-level and client-level override options.
  Future<void> _openPriceOverrideDialog(
    BuildContext context, {
    required NDISItem? item,
    int? scheduleIndex,
  }) async {
    final orgId = _effectiveOrganizationId;
    if (item == null || orgId == null) {
      await _openNdisPicker(scheduleIndex: scheduleIndex);
      return;
    }

    final ambient = TerminalTheme.ambient(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Theme(
          data: ambient,
          child: Builder(
            builder: (innerContext) {
              final t = TerminalTheme.forContext(innerContext);
              return BauhausDialog(
                tone: BauhausDialogTone.primary,
                icon: Icons.attach_money,
                title: const Text('PRICE OVERRIDE // CLIENT & ORG'),
                contentPadding: EdgeInsets.zero,
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      decoration: BoxDecoration(
                        color: t.card,
                        border: Border(
                          bottom: BorderSide(color: t.line, width: 1),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.itemNumber,
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w800,
                              color: t.lime,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.itemName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 14,
                              weight: FontWeight.w700,
                              color: t.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                    RegionalPriceEditor(
                      item: item,
                      organizationId: orgId,
                      clientId: _effectiveClientId,
                      onSaved: (saved) {
                        final savedPrice = positivePricingValue(saved['price']);
                        final scopeLabel = saved['clientSpecific'] == true
                            ? 'CLIENT'
                            : 'ORG';
                        if (mounted) {
                          setState(() {
                            if (scheduleIndex != null) {
                              customPricingSetList[scheduleIndex] =
                                  savedPrice != null;
                              customPriceList[scheduleIndex] = savedPrice;
                              pricingTypeList[scheduleIndex] = 'custom';
                              if (pricingScopeList.length > scheduleIndex) {
                                pricingScopeList[scheduleIndex] = scopeLabel;
                              }
                            } else {
                              _isCustomPriceSet = savedPrice != null;
                              _customPrice = savedPrice;
                              _pricingType = 'custom';
                              _customPriceScope = scopeLabel;
                            }
                          });
                        }
                        Navigator.of(dialogContext).pop();
                      },
                    ),
                  ],
                ),
                actions: [
                  TerminalActionButton(
                    label: 'CLOSE',
                    outlined: true,
                    expand: false,
                    height: 38,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  void _showDatePicker() {
    _clearValidationErrors();
    showBauhausDatePicker(
      context: context,
      initialDate: _focusedDay,
      firstDate: DateTime(2010),
      lastDate: DateTime(2030),
    ).then((value) {
      if (value != null && mounted) {
        final dateFormat = DateFormat('yyyy-MM-dd');
        final formattedDate = dateFormat.format(value);
        setState(() {
          _isVisibleDate = false;
          _focusedDay = dateFormat.parse(formattedDate);
        });
      }
    });
  }

  void _showTimePicker(bool isStartTime) {
    _clearValidationErrors();
    showBauhausTimePicker(
      context: context,
      initialTime: isStartTime ? _focusedTime : _focusedTime1,
    ).then((value) {
      if (value != null && mounted) {
        setState(() {
          if (isStartTime) {
            _isVisibleTime = false;
            _focusedTime = value;
          } else {
            _isVisibleTime1 = false;
            _focusedTime1 = value;
          }
        });
      }
    });
  }

  Widget _buildContextTags(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final workerName = _safePersonName(widget.userFullName, 'Employee');
    final clientName = _safePersonName(widget.clientFullName, 'Participant');

    Widget pill(String label, String name, Color color) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: t.panel,
          border: Border.all(color: t.line, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 7, height: 7, color: color),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                '$label: ${name.toUpperCase()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        pill('WORKER', workerName, t.lime),
        pill('CLIENT', clientName, t.cobalt),
        if (dateList.isNotEmpty)
          TerminalStatusChip(
            label: '${dateList.length} QUEUED',
            color: t.orange,
            fontSize: 10,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          ),
      ],
    );
  }

  Widget _buildParticipantWorkerSection(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final workerName = _safePersonName(widget.userFullName, 'Employee');
    final clientName = _safePersonName(widget.clientFullName, 'Participant');
    final isSil = widget.silContext != null;

    Widget rowTile({
      required String name,
      required String badge,
      required Color badgeColor,
      required IconData icon,
      required String meta,
    }) {
      return TerminalPanel(
        color: t.panel,
        borderColor: t.line,
        borderWidth: 1,
        stripeColor: badgeColor,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 16,
                          weight: FontWeight.w800,
                          color: t.text,
                        ),
                      ),
                      TerminalStatusChip(
                        label: badge,
                        color: badgeColor,
                        filled: true,
                        fontSize: 9,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(icon, size: 13, color: t.muted),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          meta,
                          maxLines: 1,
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
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: '01 // PARTICIPANT & WORKER',
          trailing: 'REQUIRED',
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        rowTile(
          name: clientName,
          badge: isSil ? 'SIL PARTICIPANT' : 'NDIS PARTICIPANT',
          badgeColor: t.cobalt,
          icon: Icons.location_on_outlined,
          meta: 'REGION: $_resolvedUserState',
        ),
        const SizedBox(height: 8),
        rowTile(
          name: workerName,
          badge: 'ASSIGNED',
          badgeColor: t.lime,
          icon: Icons.verified_user_outlined,
          meta: isSil ? 'ROSTER OF CARE LINKED' : 'SHIFT ASSIGNMENT',
        ),
      ],
    );
  }

  Widget _buildShiftWindowSection(BuildContext context, AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    final startDt = DateTime(
      _focusedDay.year,
      _focusedDay.month,
      _focusedDay.day,
      _focusedTime.hour,
      _focusedTime.minute,
    );
    final rawEndDt = DateTime(
      _focusedDay.year,
      _focusedDay.month,
      _focusedDay.day,
      _focusedTime1.hour,
      _focusedTime1.minute,
    );
    final endDt = _normalizeEndDateTime(startDt, rawEndDt);
    final isOvernight = endDt.day != startDt.day;
    final durationMinutes = endDt.difference(startDt).inMinutes;
    final durationHours = durationMinutes / 60.0;
    final timeError = _currentTimeRangeError();
    final formattedDate = DateFormat(
      'EEE dd MMM yyyy',
      l10n.localeName,
    ).format(_focusedDay).toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: '02 // SHIFT WINDOW',
          trailing: _resolvedUserState,
          accent: t.cobalt,
        ),
        const SizedBox(height: 10),
        // Date selector
        InkWell(
          onTap: _showDatePicker,
          child: TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            borderWidth: 1,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DATE',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isVisibleDate
                            ? '$formattedDate (${l10n.selectDate.toUpperCase()})'
                            : formattedDate,
                        style: t
                            .mono(
                              size: 14,
                              weight: FontWeight.w800,
                              color: t.text,
                              letterSpacing: 0.5,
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
                Icon(Icons.calendar_today_outlined, color: t.muted, size: 20),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Start / End time selectors
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () => _showTimePicker(true),
                child: TerminalPanel(
                  color: t.panel,
                  borderColor: timeError != null ? t.error : t.line,
                  borderWidth: 1,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.startLabel.toUpperCase(),
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isVisibleTime
                                  ? _format24Hour(_focusedTime)
                                  : _focusedTime.format(context),
                              style: t
                                  .mono(
                                    size: 20,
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
                      Icon(
                        Icons.access_time_outlined,
                        color: t.muted,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: InkWell(
                onTap: () => _showTimePicker(false),
                child: TerminalPanel(
                  color: t.panel,
                  borderColor: timeError != null ? t.error : t.line,
                  borderWidth: 1,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.endLabel.toUpperCase(),
                              style: t.mono(
                                size: 9.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _isVisibleTime1
                                  ? _format24Hour(_focusedTime1)
                                  : _focusedTime1.format(context),
                              style: t
                                  .mono(
                                    size: 20,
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
                      Icon(
                        Icons.access_time_outlined,
                        color: t.muted,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (timeError != null) ...[
          const SizedBox(height: 8),
          TerminalNoticeBanner(
            message: timeError,
            isError: true,
            label: 'TIME ERR',
          ),
        ],
        const SizedBox(height: 8),
        // Break dropdown (preserves "Yes" / "No" API contract)
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          child: Row(
            children: [
              Expanded(
                child: BauhausDropdownField<String>(
                  label: l10n.breakAllowed.toUpperCase(),
                  initialValue: _selectedBreak,
                  items: breakOptionItems.map((item) {
                    return DropdownMenuItem<String>(
                      value: item,
                      child: Text(
                        (item == 'Yes' ? l10n.yes : l10n.no).toUpperCase(),
                        style: t.mono(
                          size: 13,
                          weight: FontWeight.w700,
                          color: t.text,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedBreak = value);
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.free_breakfast_outlined, color: t.muted, size: 22),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Live computed shift window strip (lime-bordered telemetry bar)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: t.primaryContainer,
            border: Border.all(color: t.lime, width: 1.5),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'WINDOW: ${durationHours > 0 ? durationHours.toStringAsFixed(1) : '0.0'} HRS',
                  style: t
                      .mono(
                        size: 11.5,
                        weight: FontWeight.w800,
                        color: t.onPrimaryContainer,
                        letterSpacing: 0.7,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              Text(
                '${_format24Hour(_focusedTime)}-${_format24Hour(_focusedTime1)}${isOvernight ? ' (+1D)' : ''}',
                style: t
                    .mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: t.onPrimaryContainer,
                      letterSpacing: 0.5,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // High-intensity toggle strip
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Icon(Icons.fitness_center_outlined, color: t.muted, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.highIntensityCare.toUpperCase(),
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              BauhausSwitch(
                value: _isHighIntensity,
                variant: BauhausSwitchVariant.primary,
                onChanged: (value) => setState(() {
                  _clearValidationErrors();
                  _isHighIntensity = value;
                }),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNdisSupportSection(BuildContext context, AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    final item = _selectedNdisItem;
    final guideRate = _resolveGuideRate(item);
    final displayedRate = _isCustomPriceSet && _customPrice != null
        ? _customPrice
        : guideRate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: '03 // NDIS SUPPORT ITEM',
          trailing: 'PRICE GUIDE',
          accent: t.lime,
        ),
        const SizedBox(height: 10),
        if (item == null)
          TerminalPanel(
            color: t.panel,
            borderColor: _ndisError != null ? t.error : t.line,
            borderWidth: 1.5,
            stripeColor: t.orange,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.selectNdisServiceItem.toUpperCase(),
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.selectNdisItemTitleNormal,
                        icon: Icons.search,
                        background: t.lime,
                        foreground: terminalInkOn(t.lime),
                        onPressed: () => _openNdisPicker(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          TerminalPanel(
            color: t.panel,
            borderColor: _ndisError != null ? t.error : t.line,
            borderWidth: 1,
            stripeColor: _isCustomPriceSet ? t.orange : t.lime,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.itemNumber,
                            style: t
                                .mono(
                                  size: 12,
                                  weight: FontWeight.w800,
                                  color: t.lime,
                                  letterSpacing: 0.7,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.itemName,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 14,
                              weight: FontWeight.w800,
                              color: t.text,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: Icon(Icons.edit_outlined, color: t.muted, size: 20),
                      tooltip: l10n.changeNdisItem,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _openNdisPicker(),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: t.muted, size: 20),
                      tooltip: l10n.clearSearch,
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        setState(() {
                          _selectedNdisItem = null;
                          _searchController.clear();
                          _isCustomPriceSet = false;
                          _customPrice = null;
                          _pricingType = null;
                          _customPriceScope = null;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(color: t.line, height: 1, thickness: 1),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'UNIT RATE',
                                style: t.mono(
                                  size: 9.5,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                  letterSpacing: 0.7,
                                ),
                              ),
                              if (_isCustomPriceSet) ...[
                                const SizedBox(width: 6),
                                TerminalStatusChip(
                                  label: _customPriceScope != null
                                      ? '$_customPriceScope OVERRIDE'
                                      : 'CUSTOM',
                                  color: t.orange,
                                  fontSize: 8.5,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            displayedRate != null
                                ? '\$${displayedRate.toStringAsFixed(2)} / ${item.unit}'
                                : 'GUIDE RATE',
                            style: t
                                .mono(
                                  size: 14,
                                  weight: FontWeight.w800,
                                  color: _isCustomPriceSet ? t.orange : t.text,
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
                    const SizedBox(width: 8),
                    // Explicit `$ PRICE OVERRIDE` trigger (client & org scopes)
                    TerminalActionButton(
                      label: '\$ PRICE OVERRIDE',
                      outlined: true,
                      expand: false,
                      height: 36,
                      borderColor: t.orange,
                      foreground: t.orange,
                      onPressed: () =>
                          _openPriceOverrideDialog(context, item: item),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (_ndisError != null) ...[
          const SizedBox(height: 8),
          TerminalNoticeBanner(message: _ndisError!, isError: true),
        ],
      ],
    );
  }

  Widget _buildQueuedScheduleCard(
    BuildContext context,
    AppLocalizations l10n,
    int index,
  ) {
    final t = TerminalTheme.forContext(context);
    final item = index < ndisItemList.length ? ndisItemList[index] : null;
    final hasCustomPrice =
        customPricingSetList.length > index &&
        customPricingSetList[index] &&
        customPriceList[index] != null;
    final scopeTag = pricingScopeList.length > index
        ? pricingScopeList[index]
        : null;

    final formattedDate = DateFormat(
      'EEE, MMM d, yyyy',
      l10n.localeName,
    ).format(DateFormat('yyyy-MM-dd').parse(dateList[index])).toUpperCase();

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: highIntensityList[index] ? t.orange : t.lime,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TerminalStatusChip(
                label: 'SHIFT ${index + 1}',
                color: t.cobalt,
                filled: true,
                fontSize: 9,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  formattedDate,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(size: 11.5, weight: FontWeight.w800, color: t.text)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    if (dateList.length > index) dateList.removeAt(index);
                    if (startTimeList.length > index) {
                      startTimeList.removeAt(index);
                    }
                    if (endTimeList.length > index) endTimeList.removeAt(index);
                    if (breakList.length > index) breakList.removeAt(index);
                    if (ndisItemList.length > index) {
                      ndisItemList.removeAt(index);
                    }
                    if (highIntensityList.length > index) {
                      highIntensityList.removeAt(index);
                    }
                    if (customPricingSetList.length > index) {
                      customPricingSetList.removeAt(index);
                    }
                    if (customPriceList.length > index) {
                      customPriceList.removeAt(index);
                    }
                    if (pricingTypeList.length > index) {
                      pricingTypeList.removeAt(index);
                    }
                    if (pricingScopeList.length > index) {
                      pricingScopeList.removeAt(index);
                    }
                  });
                },
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: t.error, width: 1),
                  ),
                  child: Icon(Icons.delete_outline, size: 17, color: t.error),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _miniCell(t, l10n.startLabel, startTimeList[index]),
              ),
              const SizedBox(width: 6),
              Expanded(child: _miniCell(t, l10n.endLabel, endTimeList[index])),
              const SizedBox(width: 6),
              Expanded(
                child: _miniCell(
                  t,
                  l10n.breakDurationLabel,
                  breakList[index] == 'Yes' ? l10n.yes : l10n.no,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(
                color: _ndisError != null && item == null ? t.error : t.line,
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item != null
                      ? item.itemNumber
                      : l10n.ndisServiceItemLabel.toUpperCase(),
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: item != null ? t.lime : t.error,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item != null ? item.itemName : l10n.selectNdisServiceItem,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(size: 13, weight: FontWeight.w700),
                ),
                if (hasCustomPrice) ...[
                  const SizedBox(height: 6),
                  TerminalStatusChip(
                    label:
                        '${scopeTag != null ? '$scopeTag: ' : ''}${l10n.customPrice('\$${customPriceList[index]!.toStringAsFixed(2)}')}',
                    color: t.orange,
                    fontSize: 9.5,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: item != null
                      ? l10n.changeNdisItem
                      : l10n.selectNdisItemTitleNormal,
                  icon: item != null ? Icons.edit_outlined : Icons.add,
                  outlined: true,
                  height: 36,
                  borderColor: t.line,
                  foreground: t.text,
                  onPressed: () => _openNdisPicker(scheduleIndex: index),
                ),
              ),
              if (item != null) ...[
                const SizedBox(width: 8),
                TerminalActionButton(
                  label: '\$',
                  outlined: true,
                  expand: false,
                  height: 36,
                  borderColor: t.orange,
                  foreground: t.orange,
                  onPressed: () => _openPriceOverrideDialog(
                    context,
                    item: item,
                    scheduleIndex: index,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.fitness_center_outlined, size: 16, color: t.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.highIntensityCare.toUpperCase(),
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ),
              BauhausSwitch(
                value: highIntensityList[index],
                variant: BauhausSwitchVariant.primary,
                onChanged: (value) {
                  setState(() {
                    highIntensityList[index] = value;
                  });
                },
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.06, end: 0);
  }

  Widget _miniCell(TerminalThemeContext t, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(size: 8.5, weight: FontWeight.w700, color: t.muted),
          ),
          const SizedBox(height: 2),
          Text(
            value.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t
                .mono(size: 11.5, weight: FontWeight.w800, color: t.text)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _buildQueuedSchedulesSection(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final t = TerminalTheme.forContext(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: '04 // ${l10n.addedSchedules.toUpperCase()}',
          trailing:
              '${dateList.length} ${dateList.length == 1 ? 'SHIFT' : 'SHIFTS'}',
          accent: t.orange,
        ),
        const SizedBox(height: 10),
        if (_scheduleError != null || _validationErrors.isNotEmpty) ...[
          TerminalNoticeBanner(
            isError: true,
            label: 'VALIDATION',
            message: [
              ?_scheduleError,
              ..._validationErrors.where((e) => e != _scheduleError),
            ].join('\n• '),
          ),
          const SizedBox(height: 10),
        ],
        TerminalActionButton(
          label: l10n.addSchedule,
          icon: Icons.add,
          outlined: true,
          borderColor: t.lime,
          foreground: t.lime,
          height: 44,
          onPressed: _addCardWidget,
        ),
        const SizedBox(height: 12),
        if (dateList.isEmpty)
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            borderWidth: 1,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
            child: Column(
              children: [
                Icon(Icons.schedule_outlined, color: t.muted, size: 28),
                const SizedBox(height: 8),
                Text(
                  l10n.noSchedulesAdded.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.noSchedulesMessage,
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: dateList.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) =>
                _buildQueuedScheduleCard(context, l10n, index),
          ),
      ],
    );
  }

  void _handleSubmit() async {
    if (_isSubmitting) return;

    setState(() {
      _ndisError = null;
      _scheduleError = null;
      _validationErrors.clear();
    });

    final validationErrors = _validateAllSchedules();
    if (validationErrors.isNotEmpty) {
      setState(() {
        _validationErrors = validationErrors;
        _scheduleError = validationErrors.first;
      });

      FlushBarWidget().flushBar(
        context: context,
        title: AppLocalizations.of(context)!.validationError,
        message: validationErrors.first,
        backgroundColor: TerminalTheme.errorFor(context),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final response = await _submitAssignedAppointment();
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      final fbw = FlushBarWidget();
      final Map<String, dynamic> responseData = response is Map<String, dynamic>
          ? response
          : <String, dynamic>{
              'success': false,
              'statusCode': 0,
              'message': AppLocalizations.of(context)!.requestFailed,
            };
      final statusCode = responseData['statusCode'] as int?;
      final message =
          (responseData['message']?.toString().trim().isNotEmpty ?? false)
          ? responseData['message'].toString()
          : AppLocalizations.of(context)!.requestFailed;

      if (responseData['success'] == true) {
        final shiftData = <String, dynamic>{
          'dateList': dateList,
          'startTimeList': startTimeList,
          'endTimeList': endTimeList,
          'breakList': breakList,
          'ndisItem': _selectedNdisItem?.toJson() ?? {},
          'isHighIntensity': highIntensityList,
        };

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ShiftAssignmentSuccessView(
              userEmail: widget.userEmail,
              clientEmail: widget.clientEmail,
              userFullName: widget.userFullName,
              clientFullName: widget.clientFullName,
              shiftData: shiftData,
              assignmentId: responseData['assignmentId']?.toString(),
            ),
          ),
        );

        fbw.flushBar(
          context: context,
          title: AppLocalizations.of(context)!.successTitle,
          message: message,
          backgroundColor: TerminalTheme.successFor(context),
        );
      } else {
        final errorMessage = statusCode == 403
            ? AppLocalizations.of(context)!.adminAccessRequiredMessage
            : message;
        fbw.flushBar(
          context: context,
          title: AppLocalizations.of(context)!.errorTitle,
          message: errorMessage,
          backgroundColor: TerminalTheme.errorFor(context),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
      FlushBarWidget().flushBar(
        context: context,
        title: AppLocalizations.of(context)!.errorTitle,
        message: AppLocalizations.of(context)!.requestFailed,
        backgroundColor: TerminalTheme.errorFor(context),
      );
    }
  }

  Future<dynamic> _submitAssignedAppointment() async {
    Map<String, dynamic>? ndisItemWithPricing = _selectedNdisItem?.toJson();
    if (ndisItemWithPricing != null &&
        _isCustomPriceSet &&
        _customPrice != null) {
      ndisItemWithPricing['customPricing'] = {
        'price': _customPrice,
        'pricingType': _pricingType,
        'isCustom': true,
      };
    }

    final scheduleWithNdisItems = <Map<String, dynamic>>[];

    for (var i = 0; i < dateList.length; i++) {
      final scheduleEntry = <String, dynamic>{
        'date': dateList[i],
        'startTime': startTimeList[i],
        'endTime': endTimeList[i],
        'break': breakList[i],
        'highIntensity': highIntensityList[i],
      };

      final scheduleNdisItem =
          (i < ndisItemList.length && ndisItemList[i] != null)
          ? ndisItemList[i]
          : _selectedNdisItem;

      if (scheduleNdisItem != null) {
        scheduleEntry['ndisItem'] = scheduleNdisItem.toJson();

        if (i < customPricingSetList.length &&
            customPricingSetList[i] &&
            customPriceList[i] != null) {
          scheduleEntry['customPricing'] = {
            'price': customPriceList[i],
            'pricingType': pricingTypeList[i],
            'isCustom': true,
          };
        } else if (scheduleNdisItem == _selectedNdisItem &&
            _isCustomPriceSet &&
            _customPrice != null) {
          scheduleEntry['customPricing'] = {
            'price': _customPrice,
            'pricingType': _pricingType,
            'isCustom': true,
          };
        }
      }

      scheduleWithNdisItems.add(scheduleEntry);
    }

    return apiMethod.assignClientToUserWithScheduleItems(
      widget.userEmail,
      widget.clientEmail,
      dateList,
      startTimeList,
      endTimeList,
      breakList,
      ndisItemWithPricing ?? {},
      highIntensityList,
      scheduleWithNdisItems,
      widget.silContext,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final canSubmit = !_isSubmitting && dateList.isNotEmpty;

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) async {
              if (didPop) return;
              await _returnToAdminDashboard();
            },
            child: Scaffold(
              key: _scaffoldKey,
              backgroundColor: t.bg,
              appBar: TerminalAppBar(
                title: l10n.scheduleAssignmentTitle,
                subtitle: widget.silContext != null
                    ? 'SIL ROSTER SHIFT'
                    : 'SHIFT ASSIGNMENT',
                onBack: _returnToAdminDashboard,
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildContextTags(context),
                    const SizedBox(height: 16),
                    _buildParticipantWorkerSection(context),
                    const SizedBox(height: 18),
                    _buildShiftWindowSection(context, l10n),
                    const SizedBox(height: 18),
                    _buildNdisSupportSection(context, l10n),
                    const SizedBox(height: 18),
                    _buildQueuedSchedulesSection(context, l10n),
                  ],
                ),
              ).animate().fadeIn(duration: 240.ms).slideY(begin: 0.04, end: 0),
              bottomNavigationBar: TerminalBottomActionBar(
                child: TerminalActionButton(
                  label: _isSubmitting
                      ? l10n.submitting
                      : '${l10n.submitAssignment} →',
                  icon: Icons.send_rounded,
                  isLoading: _isSubmitting,
                  height: 48,
                  background: canSubmit ? t.lime : t.card,
                  foreground: canSubmit ? terminalInkOn(t.lime) : t.muted,
                  borderColor: canSubmit ? t.lime : t.line,
                  onPressed: canSubmit ? _handleSubmit : null,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
