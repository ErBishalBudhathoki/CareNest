import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/assignment/views/enhanced_ndis_item_selection_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/domain/models/ndis_item.dart';
import 'package:carenest/app/features/invoice/models/ndis_matcher.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../viewmodels/assignment_list_viewmodel.dart';

class EditAssignmentView extends ConsumerStatefulWidget {
  final Map<String, dynamic> assignment;
  final String organizationId;

  const EditAssignmentView({
    super.key,
    required this.assignment,
    required this.organizationId,
  });

  @override
  ConsumerState<EditAssignmentView> createState() => _EditAssignmentViewState();
}

class _EditAssignmentViewState extends ConsumerState<EditAssignmentView> {
  late final ApiMethod _apiMethod;
  late Map<String, dynamic> editedAssignment;
  bool isLoading = false;
  NDISItem? _selectedNdisItem;
  String? _selectedNdisItemNumber;
  Map<String, dynamic>? _selectedCustomPricing;
  double? _selectedCustomPrice;
  late final NDISMatcher _ndisMatcher;

  String? _resolvedEmployeeName;
  String? _resolvedClientName;

  late List<dynamic> dateList;
  late List<dynamic> startTimeList;
  late List<dynamic> endTimeList;
  late List<dynamic> breakList;
  late List<bool> highIntensityList;

  late List<NDISItem?> scheduleNdisItems;
  late List<Map<String, dynamic>?> scheduleCustomPricing;

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(app_providers.apiMethodProvider);
    _ndisMatcher = NDISMatcher(apiMethod: _apiMethod);
    editedAssignment = Map<String, dynamic>.from(widget.assignment);
    _selectedNdisItemNumber = editedAssignment['assignedNdisItemNumber'];
    _loadInitialNdisItem();
    _resolvePeopleNames();

    final List<dynamic> scheduleArray = editedAssignment['schedule'] ?? [];
    dateList = scheduleArray.map((item) => item['date'] ?? '').toList();
    startTimeList = scheduleArray
        .map((item) => item['startTime'] ?? '')
        .toList();
    endTimeList = scheduleArray.map((item) => item['endTime'] ?? '').toList();
    breakList = scheduleArray.map((item) => item['break'] ?? '').toList();
    highIntensityList = scheduleArray
        .map((item) => item['highIntensity'] as bool? ?? false)
        .toList();

    scheduleNdisItems = List<NDISItem?>.filled(scheduleArray.length, null);
    scheduleCustomPricing = List<Map<String, dynamic>?>.filled(
      scheduleArray.length,
      null,
    );
  }

  Future<void> _resolvePeopleNames() async {
    final userEmail = (editedAssignment['userEmail'] ?? '').toString().trim();
    final clientEmail = (editedAssignment['clientEmail'] ?? '')
        .toString()
        .trim();

    try {
      if (clientEmail.isNotEmpty) {
        final clients = await _apiMethod.fetchMultiplePatientData(clientEmail);
        if (mounted && clients.isNotEmpty) {
          final full =
              ('${clients.first.clientFirstName} ${clients.first.clientLastName}')
                  .trim();
          if (full.isNotEmpty) {
            setState(() => _resolvedClientName = full);
          }
        }
      }
      if (userEmail.isNotEmpty) {
        final user = await _apiMethod.checkEmail(userEmail);
        if (mounted && user != null && user['statusCode'] == 200) {
          final full = ('${user['firstName'] ?? ''} ${user['lastName'] ?? ''}')
              .trim();
          if (full.isNotEmpty) {
            setState(() => _resolvedEmployeeName = full);
          }
        }
      }
    } catch (e) {
      debugPrint('Error resolving assignment names: $e');
    }
  }

  String get _employeeDisplayName {
    if (_resolvedEmployeeName != null && _resolvedEmployeeName!.isNotEmpty) {
      return _resolvedEmployeeName!;
    }
    final inline =
        (editedAssignment['employeeName'] ?? editedAssignment['userName'] ?? '')
            .toString()
            .trim();
    if (inline.isNotEmpty && !inline.contains('@')) return inline;
    final firstLast =
        ('${editedAssignment['employeeFirstName'] ?? ''} ${editedAssignment['employeeLastName'] ?? ''}')
            .trim();
    if (firstLast.isNotEmpty) return firstLast;
    return 'Employee';
  }

  String get _clientDisplayName {
    if (_resolvedClientName != null && _resolvedClientName!.isNotEmpty) {
      return _resolvedClientName!;
    }
    final inline = (editedAssignment['clientName'] ?? '').toString().trim();
    if (inline.isNotEmpty && !inline.contains('@')) return inline;
    final firstLast =
        ('${editedAssignment['clientFirstName'] ?? ''} ${editedAssignment['clientLastName'] ?? ''}')
            .trim();
    if (firstLast.isNotEmpty) return firstLast;
    return 'Participant';
  }

  Future<void> _loadInitialNdisItem() async {
    await _ndisMatcher.loadItems();
    if (_selectedNdisItemNumber != null && mounted) {
      setState(() {
        _selectedNdisItem = _ndisMatcher.getItemByNumber(
          _selectedNdisItemNumber!,
        );
      });
    }

    final List<dynamic> scheduleArray = editedAssignment['schedule'] ?? [];
    for (int i = 0; i < scheduleArray.length; i++) {
      final scheduleItem = scheduleArray[i];
      if (scheduleItem['ndisItem'] is Map<String, dynamic>) {
        _loadScheduleNdisItem(
          i,
          scheduleItem['ndisItem'] as Map<String, dynamic>,
        );
      } else if (scheduleItem['ndisItem'] is String && mounted) {
        final itemNumber = scheduleItem['ndisItem'] as String;
        setState(() {
          scheduleNdisItems[i] = _ndisMatcher.getItemByNumber(itemNumber);
        });
      }
      if (scheduleItem['customPricing'] is Map) {
        scheduleCustomPricing[i] = Map<String, dynamic>.from(
          scheduleItem['customPricing'] as Map,
        );
      }
    }
  }

  Future<void> _loadScheduleNdisItem(
    int index,
    Map<String, dynamic> ndisItemData,
  ) async {
    await _ndisMatcher.loadItems();
    if (mounted) {
      setState(() {
        final itemNumber = ndisItemData['itemNumber'];
        if (itemNumber != null) {
          scheduleNdisItems[index] = _ndisMatcher.getItemByNumber(itemNumber);
        }
      });
    }
  }

  Future<void> _selectScheduleNdisItem(int index) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EnhancedNdisItemSelectionView(
          organizationId: widget.organizationId,
          clientId: editedAssignment['clientId'],
          highIntensity:
              highIntensityList.isNotEmpty && index < highIntensityList.length
              ? highIntensityList[index]
              : false,
          userState: 'NSW',
        ),
      ),
    );

    if (result != null && result is EnhancedNdisItemSelectionResult) {
      setState(() {
        if (index < scheduleNdisItems.length) {
          scheduleNdisItems[index] = result.ndisItem;
        }
        if (index < scheduleCustomPricing.length) {
          scheduleCustomPricing[index] = result.customPricing;
        }
      });
    }
  }

  Future<void> _selectNdisItem() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EnhancedNdisItemSelectionView(
          organizationId: widget.organizationId,
          clientId: editedAssignment['clientId'],
          highIntensity: highIntensityList.isNotEmpty
              ? highIntensityList.first
              : false,
          userState: 'NSW',
        ),
      ),
    );

    if (result != null && result is EnhancedNdisItemSelectionResult) {
      setState(() {
        _selectedNdisItem = result.ndisItem;
        _selectedNdisItemNumber = result.ndisItem.itemNumber;
        _selectedCustomPricing = result.customPricing;
        _selectedCustomPrice = result.isCustomPriceSet
            ? result.customPrice
            : null;
      });
    }
  }

  double _calculateHours(String startTime, String endTime, String breakStr) {
    DateTime? parse(String raw) {
      final clean = raw.trim();
      if (clean.isEmpty) return null;
      final now = DateTime.now();
      try {
        if (clean.toUpperCase().contains('AM') ||
            clean.toUpperCase().contains('PM')) {
          final dt = DateFormat('h:mm a').parse(clean);
          return DateTime(now.year, now.month, now.day, dt.hour, dt.minute);
        }
        if (clean.contains(':')) {
          final parts = clean.split(':');
          return DateTime(
            now.year,
            now.month,
            now.day,
            int.parse(parts[0]),
            int.parse(parts[1]),
          );
        }
      } catch (_) {}
      return null;
    }

    final s = parse(startTime);
    final e = parse(endTime);
    if (s == null || e == null) return 0;
    var duration = e.difference(s).inMinutes / 60.0;
    if (duration < 0) duration += 24;
    final bLower = breakStr.trim().toLowerCase();
    final breakHrs = (bLower == 'no' || bLower == 'none' || bLower.isEmpty)
        ? 0.0
        : (bLower == 'yes' ? 0.5 : (double.tryParse(bLower) ?? 0.0));
    return (duration - breakHrs).clamp(0.0, 24.0);
  }

  Future<void> _saveChanges() async {
    setState(() {
      isLoading = true;
    });

    try {
      final List<Map<String, dynamic>> updatedSchedule = [];
      for (int i = 0; i < dateList.length; i++) {
        final Map<String, dynamic> scheduleItem = {
          'date': dateList[i],
          'startTime': startTimeList[i],
          'endTime': endTimeList[i],
          'break': breakList[i],
          'highIntensity': highIntensityList[i],
        };

        if (i < scheduleNdisItems.length && scheduleNdisItems[i] != null) {
          scheduleItem['ndisItem'] = scheduleNdisItems[i]!.itemNumber;
        }

        if (i < scheduleCustomPricing.length &&
            scheduleCustomPricing[i] != null) {
          scheduleItem['customPricing'] = scheduleCustomPricing[i];
        }

        updatedSchedule.add(scheduleItem);
      }

      editedAssignment['schedule'] = updatedSchedule;
      editedAssignment['assignedNdisItem'] = _selectedNdisItem;

      final response = await _apiMethod.assignClientToUser(
        editedAssignment['userEmail'] ?? '',
        editedAssignment['clientEmail'] ?? '',
        dateList.map((date) => date.toString()).toList(),
        startTimeList.map((time) => time.toString()).toList(),
        endTimeList.map((time) => time.toString()).toList(),
        breakList.map((breakTime) => breakTime.toString()).toList(),
        _selectedNdisItem?.toJson(),
        highIntensityList,
      );

      if (response['success'] == true) {
        ref
            .read(assignmentListViewModelProvider.notifier)
            .loadOrganizationAssignments(widget.organizationId);

        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.assignmentUpdatedSuccessfully,
              ),
            ),
          );
        }
      } else {
        throw Exception(response['message'] ?? 'Failed to update assignment');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating assignment: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final hasSil = editedAssignment['silContext'] != null;
    final hasOverride =
        _selectedCustomPrice != null || _selectedCustomPricing != null;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'EDIT ASSIGNMENT',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: t.bg,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      color: isLoading ? t.orange : t.lime,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isLoading ? 'SAVING' : 'SYNCED',
                      style: t.mono(
                        size: 9.5,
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
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildPairBanner(t, hasSil),
                  const SizedBox(height: 12),
                  _buildNdisItemPanel(t, hasOverride),
                  const SizedBox(height: 12),
                  _buildShiftsHeaderPanel(t),
                  const SizedBox(height: 10),
                  if (dateList.isEmpty)
                    TerminalPanel(
                      borderColor: t.line,
                      stripeColor: t.orange,
                      child: Text(
                        'No shifts scheduled in this assignment yet. Tap ADD SHIFT above.',
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
                      ),
                    )
                  else
                    for (var i = 0; i < dateList.length; i++)
                      _buildEditableShiftCard(i, t),
                ],
              ),
            ),
          ),
          TerminalBottomActionBar(
            child: Row(
              children: [
                Expanded(
                  child: TerminalActionButton(
                    label: 'CANCEL',
                    outlined: true,
                    borderColor: t.error,
                    foreground: t.error,
                    onPressed: isLoading
                        ? null
                        : () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TerminalActionButton(
                    label: 'SAVE CHANGES',
                    isLoading: isLoading,
                    background: t.lime,
                    foreground: t.onPrimary,
                    onPressed: isLoading ? null : _saveChanges,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPairBanner(TerminalThemeContext t, bool hasSil) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.primaryContainer,
        border: Border.all(color: t.lime, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'ASSIGNMENT PAIR // ACTIVE',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: t.onPrimaryContainer,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Text(
                hasSil ? 'SIL ROSTER' : 'NDIS CORE',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.onPrimaryContainer.withValues(alpha: 0.75),
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            color: t.onPrimaryContainer.withValues(alpha: 0.25),
            height: 1,
            thickness: 1,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SUPPORT WORKER',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.onPrimaryContainer.withValues(alpha: 0.75),
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _employeeDisplayName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: t.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 34,
                height: 34,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Icon(Icons.swap_horiz, color: t.lime, size: 18),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'PARTICIPANT',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.onPrimaryContainer.withValues(alpha: 0.75),
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _clientDisplayName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: t.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNdisItemPanel(TerminalThemeContext t, bool hasOverride) {
    final capPrice = _selectedNdisItem?.getPriceForRegion(PriceRegion.national);
    final overridePrice =
        _selectedCustomPrice ??
        (_selectedCustomPricing?['price'] is num
            ? (_selectedCustomPricing!['price'] as num).toDouble()
            : null);

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '01 // NDIS ITEM & OVERRIDE',
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              if (hasOverride)
                Text(
                  'RATE OVERRIDE',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.orange,
                    letterSpacing: 0.7,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: _selectNdisItem,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.card,
                border: Border.all(color: t.line, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (_selectedNdisItem != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: t.primaryContainer,
                            border: Border.all(color: t.lime, width: 1),
                          ),
                          child: Text(
                            _selectedNdisItem!.itemNumber,
                            style: t.mono(
                              size: 10.5,
                              weight: FontWeight.w800,
                              color: t.onPrimaryContainer,
                            ),
                          ),
                        )
                      else
                        Text(
                          'UNSELECTED',
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: t.muted,
                          ),
                        ),
                      const Spacer(),
                      if (_selectedNdisItem != null) ...[
                        InkWell(
                          onTap: () {
                            setState(() {
                              _selectedNdisItem = null;
                              _selectedNdisItemNumber = null;
                              _selectedCustomPricing = null;
                              _selectedCustomPrice = null;
                            });
                          },
                          child: Text(
                            'CLEAR',
                            style: t.mono(
                              size: 10,
                              weight: FontWeight.w800,
                              color: t.error,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Text(
                        _selectedNdisItem != null ? 'CHANGE' : 'SELECT →',
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w800,
                          color: t.lime,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _selectedNdisItem?.itemName ??
                        'Tap to select NDIS support item and configure overrides',
                    style: t.display(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: _selectedNdisItem != null ? t.text : t.muted,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_selectedNdisItem != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(color: t.line, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'STANDARD CAP',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          capPrice != null && capPrice > 0
                              ? '\$${capPrice.toStringAsFixed(2)} / HR'
                              : 'QUOTABLE',
                          style: t
                              .mono(
                                size: 12.5,
                                weight: FontWeight.w700,
                                color: overridePrice != null ? t.muted : t.text,
                                decoration: overridePrice != null
                                    ? TextDecoration.lineThrough
                                    : null,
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
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: overridePrice != null
                          ? t.orange.withValues(alpha: t.isLight ? 0.12 : 0.14)
                          : t.card,
                      border: Border.all(
                        color: overridePrice != null ? t.orange : t.line,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          overridePrice != null
                              ? '\$ ACTIVE OVERRIDE'
                              : 'RATE MODE',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w800,
                            color: overridePrice != null ? t.orange : t.muted,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          overridePrice != null
                              ? '\$${overridePrice.toStringAsFixed(2)} / HR'
                              : 'STANDARD CAP',
                          style: t
                              .mono(
                                size: 12.5,
                                weight: FontWeight.w800,
                                color: overridePrice != null ? t.lime : t.text,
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
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShiftsHeaderPanel(TerminalThemeContext t) {
    return Row(
      children: [
        Expanded(
          child: TerminalSectionBar(
            title: '02 // SCHEDULE WINDOWS',
            trailing:
                '${dateList.length} SHIFT${dateList.length == 1 ? '' : 'S'}',
            accent: t.lime,
          ),
        ),
        const SizedBox(width: 8),
        TerminalActionButton(
          label: 'ADD SHIFT',
          icon: Icons.add,
          expand: false,
          height: 36,
          outlined: true,
          borderColor: t.lime,
          foreground: t.lime,
          onPressed: () {
            setState(() {
              dateList.add('');
              startTimeList.add('');
              endTimeList.add('');
              breakList.add('');
              highIntensityList.add(false);
              scheduleNdisItems.add(null);
              scheduleCustomPricing.add(null);
            });
          },
        ),
      ],
    );
  }

  Widget _buildEditableShiftCard(int index, TerminalThemeContext t) {
    final dateVal = dateList.length > index ? dateList[index].toString() : '';
    final startVal = startTimeList.length > index
        ? startTimeList[index].toString()
        : '';
    final endVal = endTimeList.length > index
        ? endTimeList[index].toString()
        : '';
    final breakVal = breakList.length > index
        ? breakList[index].toString()
        : '';
    final hours = _calculateHours(startVal, endVal, breakVal);
    final shiftNdis = scheduleNdisItems.length > index
        ? scheduleNdisItems[index]
        : null;
    final isHighIntensity = highIntensityList.length > index
        ? highIntensityList[index]
        : false;

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${(index + 1).toString().padLeft(2, '0')} // SHIFT WINDOW',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              Text(
                '${hours.toStringAsFixed(1)} HRS',
                style: t
                    .mono(size: 10.5, weight: FontWeight.w700, color: t.muted)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  setState(() {
                    if (dateList.length > index) dateList.removeAt(index);
                    if (startTimeList.length > index) {
                      startTimeList.removeAt(index);
                    }
                    if (endTimeList.length > index) endTimeList.removeAt(index);
                    if (breakList.length > index) breakList.removeAt(index);
                    if (highIntensityList.length > index) {
                      highIntensityList.removeAt(index);
                    }
                    if (scheduleNdisItems.length > index) {
                      scheduleNdisItems.removeAt(index);
                    }
                    if (scheduleCustomPricing.length > index) {
                      scheduleCustomPricing.removeAt(index);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: t.bg,
                    border: Border.all(color: t.error, width: 1.5),
                  ),
                  child: Icon(Icons.delete_outline, color: t.error, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: ValueKey('shift-date-$index-$dateVal'),
            initialValue: dateVal,
            style: t
                .mono(size: 12.5, weight: FontWeight.w700, color: t.text)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            decoration: _inputDecoration(
              t,
              label: 'SHIFT DATE',
              prefixIcon: Icons.calendar_today,
              onSuffixTap: () async {
                final initial = DateTime.tryParse(dateVal) ?? DateTime.now();
                final picked = await showBauhausDatePicker(
                  context: context,
                  initialDate: initial,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 730)),
                );
                if (picked != null && dateList.length > index) {
                  setState(() {
                    dateList[index] = DateFormat('yyyy-MM-dd').format(picked);
                  });
                }
              },
              suffixIcon: Icons.date_range,
            ),
            onChanged: (value) {
              if (dateList.length > index) {
                dateList[index] = value;
              }
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  key: ValueKey('shift-start-$index-$startVal'),
                  initialValue: startVal,
                  style: t
                      .mono(size: 12.5, weight: FontWeight.w700, color: t.text)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                  decoration: _inputDecoration(
                    t,
                    label: 'START TIME',
                    suffixIcon: Icons.access_time,
                    onSuffixTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: const TimeOfDay(hour: 9, minute: 0),
                      );
                      if (picked != null && startTimeList.length > index) {
                        setState(() {
                          startTimeList[index] = picked.format(context);
                        });
                      }
                    },
                  ),
                  onChanged: (value) {
                    if (startTimeList.length > index) {
                      startTimeList[index] = value;
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  key: ValueKey('shift-end-$index-$endVal'),
                  initialValue: endVal,
                  style: t
                      .mono(size: 12.5, weight: FontWeight.w700, color: t.text)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                  decoration: _inputDecoration(
                    t,
                    label: 'END TIME',
                    suffixIcon: Icons.access_time,
                    onSuffixTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: const TimeOfDay(hour: 13, minute: 0),
                      );
                      if (picked != null && endTimeList.length > index) {
                        setState(() {
                          endTimeList[index] = picked.format(context);
                        });
                      }
                    },
                  ),
                  onChanged: (value) {
                    if (endTimeList.length > index) {
                      endTimeList[index] = value;
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            initialValue: breakVal,
            style: t
                .mono(size: 12.5, weight: FontWeight.w700, color: t.text)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            decoration: _inputDecoration(
              t,
              label: 'BREAK DURATION',
              prefixIcon: Icons.pause,
            ),
            onChanged: (value) {
              if (breakList.length > index) {
                breakList[index] = value;
              }
            },
          ),
          const SizedBox(height: 10),
          // High intensity square switch row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: t.card,
              border: Border.all(
                color: isHighIntensity ? t.orange : t.line,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.flash_on,
                  color: isHighIntensity ? t.orange : t.muted,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HIGH INTENSITY SUPPORT',
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w800,
                          color: t.text,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        isHighIntensity
                            ? 'ENABLED // HI-INTENSITY RATE FILTER'
                            : 'STANDARD SUPPORT TIER',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                BauhausSwitch(
                  value: isHighIntensity,
                  onChanged: (value) {
                    setState(() {
                      if (highIntensityList.length > index) {
                        highIntensityList[index] = value;
                      }
                    });
                  },
                  variant: BauhausSwitchVariant.primary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => _selectScheduleNdisItem(index),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: t.bg,
                border: Border.all(color: t.line, width: 1.5),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.description_outlined,
                    color: shiftNdis != null ? t.lime : t.muted,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      shiftNdis != null
                          ? '${shiftNdis.itemNumber} — ${shiftNdis.itemName}'
                          : 'SELECT NDIS ITEM FOR THIS SHIFT',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: shiftNdis != null ? t.text : t.muted,
                      ),
                    ),
                  ),
                  if (shiftNdis != null)
                    IconButton(
                      onPressed: () {
                        setState(() {
                          scheduleNdisItems[index] = null;
                          if (scheduleCustomPricing.length > index) {
                            scheduleCustomPricing[index] = null;
                          }
                        });
                      },
                      icon: Icon(Icons.close, size: 16, color: t.error),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    )
                  else
                    Icon(Icons.chevron_right, color: t.muted, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(
    TerminalThemeContext t, {
    required String label,
    IconData? prefixIcon,
    IconData? suffixIcon,
    VoidCallback? onSuffixTap,
  }) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: t.card,
      labelStyle: t.mono(size: 10, weight: FontWeight.w700, color: t.muted),
      floatingLabelStyle: t.mono(
        size: 10,
        weight: FontWeight.w800,
        color: t.lime,
      ),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: t.lime, size: 17)
          : null,
      suffixIcon: suffixIcon != null
          ? IconButton(
              onPressed: onSuffixTap,
              icon: Icon(suffixIcon, color: t.muted, size: 17),
            )
          : null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: t.line, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: t.line, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: BorderSide(color: t.lime, width: 2),
      ),
    );
  }
}
