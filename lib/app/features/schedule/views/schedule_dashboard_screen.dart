// Schedule Dashboard Screen
// Main scheduling interface with Dark Kinetic Terminal design system
//
// @file lib/app/features/schedule/views/schedule_dashboard_screen.dart

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/mileage/models/trip_model.dart';
import 'package:carenest/app/features/mileage/repositories/mileage_repository.dart';
import 'package:carenest/app/features/schedule/models/shift_model.dart';
import 'package:carenest/app/features/schedule/widgets/smart_assign_dialog.dart';
import 'package:carenest/app/shared/utils/org_time_zone.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Schedule Dashboard Screen with Dark Kinetic Terminal styling.
class ScheduleDashboardScreen extends ConsumerStatefulWidget {
  final String organizationId;
  final String? userEmail;
  final bool isAdmin;

  const ScheduleDashboardScreen({
    super.key,
    required this.organizationId,
    this.userEmail,
    this.isAdmin = false,
  });

  @override
  ConsumerState<ScheduleDashboardScreen> createState() =>
      _ScheduleDashboardScreenState();
}

class _ScheduleDashboardScreenState
    extends ConsumerState<ScheduleDashboardScreen> {
  static const List<String> _filters = <String>[
    'all',
    'pending',
    'approved',
    'completed',
  ];
  static const List<String> _filterLabels = <String>[
    'ALL',
    'PENDING',
    'APPROVED',
    'DONE',
  ];
  static const List<String> _weekdays = <String>[
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
    'SUN',
  ];

  late final ApiMethod _api;

  List<ShiftModel> _shifts = [];
  bool _isLoading = true;
  String? _error;
  DateTime _selectedDate = DateTime.now();
  bool _filterSingleDay = false;
  String _selectedFilter = 'all';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  String _orgTimeZone = kDefaultAustralianTimeZone;

  DateTime _orgTime(DateTime instant) => toOrgTime(instant, _orgTimeZone);

  @override
  void initState() {
    super.initState();
    _api = ref.read(app_providers.apiMethodProvider);
    _loadShifts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _isoWeekNumber(DateTime date) {
    final thursday = date.add(Duration(days: 4 - date.weekday));
    final firstJan = DateTime(thursday.year, 1, 1);
    return ((thursday.difference(firstJan).inDays) / 7).floor() + 1;
  }

  String _safeName(String? name, String fallback) {
    final trimmed = name?.trim() ?? '';
    if (trimmed.isNotEmpty && !trimmed.contains('@')) return trimmed;
    return fallback;
  }

  Future<void> _loadShifts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      try {
        final zoneName = await ref.read(
          orgTimeZoneProvider(widget.organizationId).future,
        );
        if (zoneName.isNotEmpty) _orgTimeZone = zoneName;
      } catch (_) {
        // Keep the default zone if the organisation state cannot be loaded.
      }

      final startOfWeek = _selectedDate.subtract(
        Duration(days: _selectedDate.weekday - 1),
      );
      final weekStartUtc = orgWallClockToUtc(
        DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day),
        _orgTimeZone,
      );
      final weekEndUtc = orgWallClockToUtc(
        DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day + 7),
        _orgTimeZone,
      );
      final response = await _api.getScheduleShifts(
        organizationId: widget.organizationId,
        startDate: weekStartUtc,
        endDate: weekEndUtc,
        status: _selectedFilter == 'all' ? null : _selectedFilter,
      );

      if (response['success'] == true) {
        final shiftsData = response['data'] as List<dynamic>? ?? [];
        setState(() {
          _shifts = shiftsData
              .map((e) => ShiftModel.fromJson(e as Map<String, dynamic>))
              .toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error =
              response['error']?.toString() ??
              AppLocalizations.of(context)!.failedToLoadShifts;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading shifts: $e';
        _isLoading = false;
      });
    }
  }

  void _showCreateShiftDialog() {
    showDialog(
      context: context,
      builder: (context) => _CreateShiftDialog(
        organizationId: widget.organizationId,
        timeZoneName: _orgTimeZone,
        onCreated: () {
          Navigator.of(context).pop();
          _loadShifts();
        },
      ),
    );
  }

  void _showSmartAssignDialog(ShiftModel shift) {
    showDialog(
      context: context,
      builder: (context) => SmartAssignDialog(
        organizationId: widget.organizationId,
        shift: shift,
        onAssigned: (employeeEmail) async {
          final result = await _api.updateShift(shift.id, {
            'employeeEmail': employeeEmail,
            'status': 'approved',
          });

          if (context.mounted) {
            if (result['success'] == true) {
              Navigator.of(context).pop();
              _loadShifts();
              _showSuccessSnackbar(
                AppLocalizations.of(context)!.shiftAssignedSuccessfully,
              );
            } else {
              _showErrorSnackbar(
                result['error']?.toString() ??
                    AppLocalizations.of(context)!.failedToAssignShift,
              );
            }
          }
        },
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    final t = TerminalTheme.forContext(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: t.onPrimary, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: t.mono(
                  size: 12,
                  weight: FontWeight.w700,
                  color: t.onPrimary,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: t.lime,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: t.line, width: 1.5),
        ),
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    final t = TerminalTheme.forContext(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: terminalInkOn(t.error), size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: t.mono(
                  size: 12,
                  weight: FontWeight.w700,
                  color: terminalInkOn(t.error),
                ),
              ),
            ),
          ],
        ),
        backgroundColor: t.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: t.line, width: 1.5),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.scheduleTitle.toUpperCase(),
        actions: [
          if (widget.isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Center(
                child: InkWell(
                  onTap: _showCreateShiftDialog,
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.onPrimary,
                      border: Border.all(color: t.onPrimary, width: 1.5),
                    ),
                    child: Icon(Icons.add, color: t.lime, size: 22),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: t.lime))
          : _error != null
          ? _buildErrorState()
          : _buildContent(),
    );
  }

  Widget _buildErrorState() {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TerminalPanel(
          borderColor: t.error,
          stripeColor: t.error,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TerminalStatusChip(label: 'ERROR', color: t.error, filled: true),
              const SizedBox(height: 10),
              Text(
                l10n.failedToLoadShifts.toUpperCase(),
                style: t.display(size: 16, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                _error ?? l10n.unknownError,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
              const SizedBox(height: 14),
              TerminalActionButton(
                label: l10n.retryButton,
                icon: Icons.refresh,
                onPressed: _loadShifts,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<ShiftModel> _visibleShiftsForList() {
    final query = _searchQuery.toLowerCase();
    return _shifts.where((shift) {
      if (_filterSingleDay) {
        final orgStart = _orgTime(shift.startTime);
        if (orgStart.year != _selectedDate.year ||
            orgStart.month != _selectedDate.month ||
            orgStart.day != _selectedDate.day) {
          return false;
        }
      }
      if (query.isEmpty) return true;
      return (shift.employeeName ?? '').toLowerCase().contains(query) ||
          (shift.employeeEmail ?? '').toLowerCase().contains(query) ||
          (shift.clientName ?? '').toLowerCase().contains(query) ||
          (shift.clientEmail ?? '').toLowerCase().contains(query);
    }).toList();
  }

  Widget _buildContent() {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final visibleShifts = _visibleShiftsForList();
    final totalCount = visibleShifts.length;
    final coveredCount = visibleShifts
        .where(
          (s) =>
              s.status != ShiftStatus.cancelled &&
              s.employeeEmail != null &&
              s.employeeEmail!.trim().isNotEmpty,
        )
        .length;
    final openCount = visibleShifts
        .where(
          (s) =>
              s.status != ShiftStatus.cancelled &&
              (s.employeeEmail == null || s.employeeEmail!.trim().isEmpty),
        )
        .length;
    final startOfWeek = _selectedDate.subtract(
      Duration(days: _selectedDate.weekday - 1),
    );
    final weekLabel =
        '${DateFormat('MMM yyyy').format(_selectedDate).toUpperCase()} // WK ${_isoWeekNumber(_selectedDate)}';
    final rosterTitle = _filterSingleDay
        ? '${_weekdays[_selectedDate.weekday - 1]} ${_selectedDate.day} // ROSTER'
        : 'WK ${_isoWeekNumber(_selectedDate)} // ROSTER';

    return Column(
      children: [
        // Top Week Strip + Telemetry Strip
        Container(
          color: t.panel,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Week meta header
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedDate = _selectedDate.subtract(
                          const Duration(days: 7),
                        );
                      });
                      _loadShifts();
                    },
                    child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: t.card,
                        border: Border.all(color: t.line, width: 1),
                      ),
                      child: Icon(Icons.chevron_left, size: 18, color: t.text),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      weekLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 7, height: 7, color: t.lime),
                      const SizedBox(width: 5),
                      Text(
                        'LIVE SYNC',
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w800,
                          color: t.lime,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedDate = _selectedDate.add(
                          const Duration(days: 7),
                        );
                      });
                      _loadShifts();
                    },
                    child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: t.card,
                        border: Border.all(color: t.line, width: 1),
                      ),
                      child: Icon(Icons.chevron_right, size: 18, color: t.text),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // 7-day selector strip
              _buildWeekStrip(startOfWeek, t),
              const SizedBox(height: 10),
              // 3-tile KPI strip
              Row(
                children: [
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'SHIFTS',
                      value: '$totalCount',
                      accent: t.line,
                      valueColor: t.text,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: t.primaryContainer,
                        border: Border.all(color: t.lime, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            height: 3,
                            width: double.infinity,
                            color: t.lime,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'COVERED',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.mono(
                                    size: 9,
                                    weight: FontWeight.w800,
                                    color: t.onPrimaryContainer,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '$coveredCount',
                                  style: t
                                      .mono(
                                        size: 19,
                                        weight: FontWeight.w800,
                                        color: t.onPrimaryContainer,
                                      )
                                      .copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                        height: 1.05,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalKpiTile(
                      label: 'OPEN',
                      value: '$openCount',
                      accent: t.orange,
                      valueColor: t.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Status filter tabs
              TerminalFilterBar(
                labels: _filterLabels,
                selectedIndex: _filters.indexOf(_selectedFilter).clamp(0, 3),
                onSelected: (index) {
                  final next = _filters[index];
                  if (next == _selectedFilter) return;
                  setState(() => _selectedFilter = next);
                  _loadShifts();
                },
              ),
              const SizedBox(height: 8),
              // Search input
              TextField(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _searchQuery = value.trim()),
                style: t.mono(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: t.text,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: t.bg,
                  hintText: l10n.searchShiftsHint.toUpperCase(),
                  hintStyle: t.mono(
                    size: 10.5,
                    weight: FontWeight.w600,
                    color: t.muted,
                  ),
                  prefixIcon: Icon(Icons.search, color: t.muted, size: 18),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          onPressed: () => setState(() {
                            _searchQuery = '';
                            _searchController.clear();
                          }),
                          icon: Icon(Icons.close, color: t.muted, size: 18),
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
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
                ),
              ),
            ],
          ),
        ),
        Divider(color: t.line, height: 2, thickness: 2),
        // Roster header bar
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  rosterTitle,
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              if (_filterSingleDay) ...[
                InkWell(
                  onTap: () => setState(() => _filterSingleDay = false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(color: t.lime, width: 1),
                    ),
                    child: Text(
                      'ALL WEEK',
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w800,
                        color: t.lime,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Text(
                '$totalCount ACTIVE BLOCK${totalCount == 1 ? '' : 'S'}',
                style: t
                    .mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.5,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _shifts.isEmpty
              ? _buildEmptyState()
              : _buildShiftsList(visibleShifts),
        ),
      ],
    );
  }

  Widget _buildWeekStrip(DateTime startOfWeek, TerminalThemeContext t) {
    final shiftDays = <String>{
      for (final s in _shifts)
        DateFormat('yyyy-MM-dd').format(_orgTime(s.startTime)),
    };

    return Row(
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          Builder(
            builder: (context) {
              final day = startOfWeek.add(Duration(days: i));
              final dayKey = DateFormat('yyyy-MM-dd').format(day);
              final isSelected =
                  day.year == _selectedDate.year &&
                  day.month == _selectedDate.month &&
                  day.day == _selectedDate.day;
              final hasShifts = shiftDays.contains(dayKey);
              final bg = isSelected && _filterSingleDay
                  ? t.lime
                  : (isSelected ? t.primaryContainer : t.card);
              final border = isSelected ? t.lime : t.line;
              final fg = isSelected && _filterSingleDay
                  ? t.onPrimary
                  : (isSelected ? t.onPrimaryContainer : t.text);
              final subFg = isSelected && _filterSingleDay
                  ? t.onPrimary
                  : (isSelected ? t.onPrimaryContainer : t.muted);

              return Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      if (isSelected && _filterSingleDay) {
                        _filterSingleDay = false;
                      } else {
                        _selectedDate = day;
                        _filterSingleDay = true;
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: bg,
                      border: Border.all(
                        color: border,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _weekdays[i],
                          style: t.mono(
                            size: 9,
                            weight: FontWeight.w700,
                            color: subFg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${day.day}',
                          style: t
                              .mono(
                                size: 13.5,
                                weight: FontWeight.w800,
                                color: fg,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                        const SizedBox(height: 3),
                        Container(
                          width: 12,
                          height: 2,
                          color: hasShifts
                              ? (isSelected && _filterSingleDay
                                    ? t.onPrimary
                                    : t.lime)
                              : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyState() {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TerminalPanel(
          borderColor: t.line,
          stripeColor: t.cobalt,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_today, color: t.cobalt, size: 30),
              const SizedBox(height: 10),
              Text(
                l10n.noShiftsScheduled.toUpperCase(),
                style: t.display(size: 16, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.createShiftToStart,
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
              if (widget.isAdmin) ...[
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: l10n.createShift,
                  icon: Icons.add,
                  onPressed: _showCreateShiftDialog,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShiftsList(List<ShiftModel> visibleShifts) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    final groupedShifts = <String, List<ShiftModel>>{};
    for (final shift in visibleShifts) {
      final dateKey = DateFormat(
        'yyyy-MM-dd',
      ).format(_orgTime(shift.startTime));
      groupedShifts.putIfAbsent(dateKey, () => []).add(shift);
    }

    final sortedDates = groupedShifts.keys.toList()..sort();

    if (sortedDates.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TerminalPanel(
            borderColor: t.line,
            stripeColor: t.orange,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.search_off, color: t.orange, size: 28),
                const SizedBox(height: 8),
                Text(
                  l10n.noMatchingShifts.toUpperCase(),
                  style: t.display(size: 15, weight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.noMatchingShiftsMessage,
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
                if (_filterSingleDay) ...[
                  const SizedBox(height: 12),
                  TerminalActionButton(
                    label: 'SHOW ALL WEEK',
                    outlined: true,
                    onPressed: () => setState(() => _filterSingleDay = false),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadShifts,
      color: t.lime,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
        itemCount: sortedDates.length,
        itemBuilder: (context, index) {
          final dateKey = sortedDates[index];
          final dayShifts = groupedShifts[dateKey]!;
          final date = DateTime.parse(dateKey);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!_filterSingleDay) ...[
                _buildDateHeader(date, t),
                const SizedBox(height: 8),
              ],
              ...dayShifts.map((shift) => _buildShiftCard(shift)),
              const SizedBox(height: 10),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDateHeader(DateTime date, TerminalThemeContext t) {
    final isToday =
        DateFormat('yyyy-MM-dd').format(date) ==
        DateFormat(
          'yyyy-MM-dd',
        ).format(toOrgTime(DateTime.now(), _orgTimeZone));

    return Row(
      children: [
        Container(width: 4, height: 16, color: isToday ? t.lime : t.cobalt),
        const SizedBox(width: 8),
        Text(
          DateFormat(
            'EEE, MMM d',
            AppLocalizations.of(context)!.localeName,
          ).format(date).toUpperCase(),
          style: t.mono(
            size: 11,
            weight: FontWeight.w800,
            color: isToday ? t.lime : t.text,
            letterSpacing: 0.7,
          ),
        ),
        if (isToday) ...[
          const SizedBox(width: 8),
          TerminalStatusChip(
            label: 'TODAY',
            color: t.lime,
            filled: true,
            fontSize: 9,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          ),
        ],
      ],
    );
  }

  Widget _buildShiftCard(ShiftModel shift) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final timeFormat = DateFormat('HH:mm', l10n.localeName);
    final isUnassigned =
        shift.employeeEmail == null || shift.employeeEmail!.trim().isEmpty;
    final statusColor = isUnassigned && shift.status != ShiftStatus.cancelled
        ? t.orange
        : _getStatusColor(shift.status);
    final statusBadgeLabel =
        isUnassigned && shift.status != ShiftStatus.cancelled
        ? 'UNASSIGNED'
        : switch (shift.status) {
            ShiftStatus.pending => 'PENDING',
            ShiftStatus.approved => 'CONFIRMED',
            ShiftStatus.completed => 'COMPLETED',
            ShiftStatus.cancelled => 'CANCELLED',
          };

    final clientDisplay = _safeName(shift.clientName, l10n.participantFallback);
    final employeeDisplay = isUnassigned
        ? l10n.unassigned.toUpperCase()
        : _safeName(shift.employeeName, 'Employee');
    final supportSubtitle = shift.supportItems.isNotEmpty
        ? shift.supportItems.first.itemName
        : (shift.notes != null && shift.notes!.trim().isNotEmpty
              ? shift.notes!.trim()
              : 'Scheduled Support');

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () {
          if (widget.isAdmin && isUnassigned) {
            _showSmartAssignDialog(shift);
          }
        },
        child: TerminalPanel(
          color: t.card,
          borderColor: t.line,
          borderWidth: 1,
          stripeColor: statusColor,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${timeFormat.format(_orgTime(shift.startTime))} - ${timeFormat.format(_orgTime(shift.endTime))}',
                      style: t
                          .mono(
                            size: 12,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.4,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ),
                  TerminalStatusChip(
                    label: statusBadgeLabel,
                    color: statusColor,
                    filled: true,
                    fontSize: 9.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                  ),
                  if (widget.isAdmin && isUnassigned) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.auto_awesome, color: t.orange, size: 17),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              Text(
                clientDisplay,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.display(
                  size: 16,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                supportSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
              if (shift.isIrregularSil) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: t.primaryContainer,
                    border: Border.all(color: t.lime, width: 1.5),
                    borderRadius: BorderRadius.zero,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            size: 15,
                            color: t.onPrimaryContainer,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'IRREGULAR SIL (CRISIS)${shift.irregularSilReason != null && shift.irregularSilReason!.isNotEmpty ? " • ${shift.irregularSilReason!.toUpperCase()}" : ""}',
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w800,
                                color: t.onPrimaryContainer,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (shift.crisisJustificationNotes != null &&
                          shift.crisisJustificationNotes!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Justification: ${shift.crisisJustificationNotes}',
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w500,
                            color: t.onPrimaryContainer,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (shift.incidentReportReference != null &&
                          shift.incidentReportReference!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Incident Ref: ${shift.incidentReportReference}',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: t.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    'WORKER',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      employeeDisplay,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 11.5,
                        weight: FontWeight.w800,
                        color: isUnassigned ? t.orange : t.text,
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.isAdmin &&
                  shift.status != ShiftStatus.completed &&
                  shift.status != ShiftStatus.cancelled) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.cancelAndBill,
                        icon: Icons.cancel_outlined,
                        outlined: true,
                        borderColor: t.orange,
                        foreground: t.orange,
                        height: 36,
                        onPressed: () => _showCancellationDialog(shift),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.providerTravel,
                        icon: Icons.route_outlined,
                        outlined: true,
                        borderColor: t.cobalt,
                        foreground: t.cobalt,
                        height: 36,
                        onPressed: () => _showProviderTravelDialog(shift),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _disposeAfterDialog(List<VoidCallback> disposers) {
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      for (final dispose in disposers) {
        dispose();
      }
    });
  }

  Future<void> _showCancellationDialog(ShiftModel shift) async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final now = DateTime.now();
    final noticeHours = shift.startTime.difference(now).inMinutes / 60.0;
    final noticeController = TextEditingController(
      text: (noticeHours < 0 ? 0 : noticeHours).toStringAsFixed(1),
    );
    String reason = 'NSCC';
    bool isSaving = false;
    String? error;
    final api = ref.read(app_providers.apiMethodProvider);
    final clientLabel = _safeName(shift.clientName, l10n.participantFallback);

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: t.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.orange, width: 1.5),
          ),
          title: Text(
            l10n.cancelAndBill.toUpperCase(),
            style: t.display(size: 17, weight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '$clientLabel · ${DateFormat('d MMM, h:mm a').format(_orgTime(shift.startTime))}',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w600,
                  color: t.muted,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: reason,
                dropdownColor: t.card,
                style: t.mono(size: 12, weight: FontWeight.w700, color: t.text),
                decoration: InputDecoration(
                  labelText: l10n.cancellationReason,
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                  ),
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
                style: t.mono(size: 12, weight: FontWeight.w700, color: t.text),
                decoration: InputDecoration(
                  labelText: l10n.noticeHours,
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.zero,
                  ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: t.error,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving
                  ? null
                  : () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel.toUpperCase()),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() {
                        isSaving = true;
                        error = null;
                      });
                      final response = await api.createCancellationCharge(
                        shiftId: shift.id,
                        reason: reason,
                        noticeHours: double.tryParse(
                          noticeController.text.trim(),
                        ),
                      );
                      if (!dialogContext.mounted) return;
                      if (response['success'] == true) {
                        Navigator.of(dialogContext).pop(true);
                        final data = response['data'];
                        final billable = data is Map ? data['billable'] : null;
                        final amount = data is Map
                            ? (data['amount'] as num?)?.toDouble()
                            : null;
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                billable == true
                                    ? (amount != null
                                          ? l10n.cancellationInvoicedAmount(
                                              '\$${amount.toStringAsFixed(2)}',
                                            )
                                          : l10n.cancellationInvoiced)
                                    : response['message']?.toString() ??
                                          l10n.shiftCancelledNoFee,
                              ),
                            ),
                          );
                        }
                      } else {
                        setDialogState(() {
                          isSaving = false;
                          error =
                              response['message']?.toString() ??
                              l10n.cancellationBillingFailed;
                        });
                      }
                    },
              child: Text(l10n.billCancellation.toUpperCase()),
            ),
          ],
        ),
      ),
    );

    _disposeAfterDialog([noticeController.dispose]);
    if (result == true) await _loadShifts();
  }

  Future<Map<String, String>?> _findTravelSupportItem(ShiftModel shift) async {
    if (shift.supportItems.isEmpty) return null;
    final supportNumber = shift.supportItems.first.itemNumber;
    final parts = supportNumber.split('_');
    final category = parts.isNotEmpty ? parts[0] : '';
    final registrationGroup = parts.length > 2 ? parts[2] : '';
    final api = ref.read(app_providers.apiMethodProvider);
    final items = await api.getAllSupportItems();

    for (final item in items) {
      final name = (item['supportItemName'] ?? item['Support Item Name'] ?? '')
          .toString()
          .toLowerCase();
      if (!name.contains('provider travel') || !name.contains('non-labour')) {
        continue;
      }
      final number =
          (item['supportItemNumber'] ?? item['Support Item Number'] ?? '')
              .toString();
      final itemParts = number.split('_');
      if (category.isNotEmpty &&
          itemParts.isNotEmpty &&
          itemParts[0] != category) {
        continue;
      }
      if (registrationGroup.isNotEmpty &&
          itemParts.length > 2 &&
          itemParts[2] != registrationGroup) {
        continue;
      }
      return {
        'number': number,
        'name': (item['supportItemName'] ?? item['Support Item Name'] ?? '')
            .toString(),
      };
    }
    if (category.isNotEmpty && registrationGroup.isNotEmpty) {
      return {
        'number': '${category}_799_${registrationGroup}_1_1',
        'name': 'Provider travel - non-labour costs',
      };
    }
    return null;
  }

  Future<void> _showProviderTravelDialog(ShiftModel shift) async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    if (shift.employeeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.assignWorkerBeforeBillingTravel)),
      );
      return;
    }

    final repo = ref.read(mileageRepositoryProvider);
    List<Trip> trips = const [];
    try {
      final start = _orgTime(shift.startTime).subtract(const Duration(days: 1));
      final end = _orgTime(shift.endTime).add(const Duration(days: 1));
      trips = await repo.getTrips(
        shift.employeeId!,
        startDate: DateFormat('yyyy-MM-dd').format(start),
        endDate: DateFormat('yyyy-MM-dd').format(end),
      );
    } catch (e) {
      debugPrint('Provider travel: failed to load trips: $e');
    }

    final matched = trips.where((trip) {
      if (trip.status.toUpperCase() != 'APPROVED') return false;
      if (!trip.isReimbursable) return false;
      if (shift.clientId != null &&
          trip.clientId != null &&
          trip.clientId != shift.clientId) {
        return false;
      }
      return true;
    }).toList();

    Map<String, String>? travelItem;
    try {
      travelItem = await _findTravelSupportItem(shift);
    } catch (e) {
      debugPrint('Provider travel: support item lookup failed: $e');
    }
    if (!mounted) return;

    final selected = matched.map((trip) => trip.id).toSet();
    final selectedKm = matched
        .where((trip) => selected.contains(trip.id))
        .fold<double>(0, (sum, trip) => sum + trip.distance);
    final kmController = TextEditingController(
      text: selectedKm.toStringAsFixed(2),
    );
    final minutesController = TextEditingController(text: '0');
    final nonLabourController = TextEditingController(
      text: travelItem?['number'] ?? '',
    );
    final labourController = TextEditingController();
    bool isSaving = false;
    String? error;
    final api = ref.read(app_providers.apiMethodProvider);

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          void recalculateKm() {
            final total = matched
                .where((trip) => selected.contains(trip.id))
                .fold<double>(0, (sum, trip) => sum + trip.distance);
            kmController.text = total.toStringAsFixed(2);
          }

          return AlertDialog(
            backgroundColor: t.panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: t.cobalt, width: 1.5),
            ),
            title: Text(
              l10n.providerTravel.toUpperCase(),
              style: t.display(size: 17, weight: FontWeight.w800),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${matched.length} approved trip(s) found for this worker.',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w600,
                        color: t.muted,
                      ),
                    ),
                    if (matched.isNotEmpty)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 180),
                        child: ListView(
                          shrinkWrap: true,
                          children: matched
                              .map(
                                (trip) => CheckboxListTile(
                                  dense: true,
                                  value: selected.contains(trip.id),
                                  title: Text(
                                    '${trip.startLocation} → ${trip.endLocation}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    '${DateFormat('d MMM').format(trip.date)} · '
                                    '${trip.distance.toStringAsFixed(2)} km',
                                  ),
                                  onChanged: isSaving
                                      ? null
                                      : (value) {
                                          setDialogState(() {
                                            if (value == true) {
                                              selected.add(trip.id);
                                            } else {
                                              selected.remove(trip.id);
                                            }
                                            recalculateKm();
                                          });
                                        },
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: kmController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Km',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.zero,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: minutesController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Travel minutes (optional)',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.zero,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nonLabourController,
                      decoration: const InputDecoration(
                        labelText: 'Non-labour travel support item',
                        hintText: '01_799_...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: labourController,
                      decoration: const InputDecoration(
                        labelText: 'Labour travel support item (optional)',
                        hintText: 'Required only when billing minutes',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                    ),
                    if (travelItem == null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'No matching provider-travel item was found for this '
                        'support category. Enter the NDIS item number manually.',
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w600,
                          color: t.error,
                        ),
                      ),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        error!,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: t.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        setDialogState(() {
                          isSaving = true;
                          error = null;
                        });
                        final response = await api
                            .createProviderTravelFromTrips(
                              shiftId: shift.id,
                              minutes:
                                  double.tryParse(
                                    minutesController.text.trim(),
                                  ) ??
                                  0,
                              labourSupportNumber: labourController.text.trim(),
                              nonLabourSupportNumber: nonLabourController.text
                                  .trim(),
                              nonLabourSupportName: travelItem?['name'],
                            );
                        if (!dialogContext.mounted) return;
                        if (response['success'] == true) {
                          Navigator.of(dialogContext).pop(true);
                          if (mounted) {
                            final data = response['data'];
                            final amount = data is Map
                                ? (data['amount'] as num?)?.toDouble()
                                : null;
                            final km = data is Map
                                ? (data['km'] as num?)?.toDouble()
                                : null;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Provider travel invoiced from approved trips'
                                  '${km != null ? ' · ${km.toStringAsFixed(2)} km' : ''}'
                                  '${amount != null ? ' · \$${amount.toStringAsFixed(2)}' : ''}.',
                                ),
                              ),
                            );
                          }
                        } else {
                          setDialogState(() {
                            isSaving = false;
                            error =
                                response['message']?.toString() ??
                                'Automatic travel billing failed.';
                          });
                        }
                      },
                child: Text(l10n.autoBillTrips.toUpperCase()),
              ),
              TextButton(
                onPressed: isSaving
                    ? null
                    : () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel.toUpperCase()),
              ),
              FilledButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        setDialogState(() {
                          isSaving = true;
                          error = null;
                        });
                        final response = await api.createProviderTravelCharge(
                          shiftId: shift.id,
                          km: double.tryParse(kmController.text.trim()) ?? 0,
                          minutes:
                              double.tryParse(minutesController.text.trim()) ??
                              0,
                          nonLabourSupportNumber: nonLabourController.text
                              .trim(),
                          nonLabourSupportName: travelItem?['name'],
                          labourSupportNumber: labourController.text.trim(),
                        );
                        if (!dialogContext.mounted) return;
                        if (response['success'] == true) {
                          Navigator.of(dialogContext).pop(true);
                          if (mounted) {
                            final data = response['data'];
                            final amount = data is Map
                                ? (data['amount'] as num?)?.toDouble()
                                : null;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Provider travel invoiced'
                                  '${amount != null ? ' · \$${amount.toStringAsFixed(2)}' : ''}.',
                                ),
                              ),
                            );
                          }
                        } else {
                          setDialogState(() {
                            isSaving = false;
                            error =
                                response['message']?.toString() ??
                                'Provider travel billing failed.';
                          });
                        }
                      },
                child: Text(l10n.billTravel.toUpperCase()),
              ),
            ],
          );
        },
      ),
    );

    _disposeAfterDialog([
      kmController.dispose,
      minutesController.dispose,
      nonLabourController.dispose,
      labourController.dispose,
    ]);
    if (result == true) await _loadShifts();
  }

  Color _getStatusColor(ShiftStatus status) {
    final t = TerminalTheme.forContext(context);
    switch (status) {
      case ShiftStatus.pending:
        return t.orange;
      case ShiftStatus.approved:
        return t.cobalt;
      case ShiftStatus.completed:
        return t.lime;
      case ShiftStatus.cancelled:
        return t.error;
    }
  }
}

/// Create Shift Dialog with Dark Kinetic Terminal styling.
class _CreateShiftDialog extends ConsumerStatefulWidget {
  final String organizationId;
  final String timeZoneName;
  final VoidCallback onCreated;

  const _CreateShiftDialog({
    required this.organizationId,
    this.timeZoneName = kDefaultAustralianTimeZone,
    required this.onCreated,
  });

  @override
  ConsumerState<_CreateShiftDialog> createState() => _CreateShiftDialogState();
}

class _CreateShiftDialogState extends ConsumerState<_CreateShiftDialog> {
  final _formKey = GlobalKey<FormState>();
  final _notesController = TextEditingController();
  bool _isIrregularSil = false;
  String _irregularSilReason = 'crisis';
  final _crisisJustificationController = TextEditingController();
  final _incidentReportRefController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 17, minute: 0);
  bool _isLoading = false;

  List<Map<String, dynamic>> _clients = [];
  List<dynamic> _employees = [];
  bool _isFetchingData = true;
  String? _selectedClientEmail;
  String? _selectedEmployeeEmail;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final api = ref.read(app_providers.apiMethodProvider);
      final clientsFuture = api.getClientsByOrganizationId(
        widget.organizationId,
      );
      final employeesFuture = api.getOrganizationEmployees(
        widget.organizationId,
      );

      final results = await Future.wait([clientsFuture, employeesFuture]);

      if (mounted) {
        setState(() {
          _clients = (results[0] as List<Map<String, dynamic>>).map((c) {
            return {
              'firstName': c['firstName'] ?? c['clientFirstName'],
              'lastName': c['lastName'] ?? c['clientLastName'],
              'email': c['email'] ?? c['clientEmail'],
              '_id': c['_id'] ?? c['id'],
            };
          }).toList();

          final empResult = results[1] as Map<String, dynamic>;
          if (empResult['success'] == true) {
            _employees = empResult['employees'] as List<dynamic>;
          }

          _isFetchingData = false;
        });
      }
    } catch (e) {
      try {
        final api = ref.read(app_providers.apiMethodProvider);
        final allClients = await api.fetchClientData();
        if (mounted) {
          setState(() {
            _clients = allClients
                .map(
                  (c) => {
                    'firstName': c.clientFirstName,
                    'lastName': c.clientLastName,
                    'email': c.clientEmail,
                    'phone': c.clientPhone,
                    '_id': c.id,
                  },
                )
                .toList();
            _isFetchingData = false;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() => _isFetchingData = false);
        }
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _crisisJustificationController.dispose();
    _incidentReportRefController.dispose();
    super.dispose();
  }

  String _fullName(dynamic first, dynamic last, String fallback) {
    final full = ('${first ?? ''} ${last ?? ''}').trim();
    if (full.isNotEmpty && !full.contains('@')) return full;
    return fallback;
  }

  Future<void> _createShift() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClientEmail == null) return;

    final startDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _startTime.hour,
      _startTime.minute,
    );

    final endDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _endTime.hour,
      _endTime.minute,
    );

    final normalizedEndDateTime = endDateTime.isBefore(startDateTime)
        ? endDateTime.add(const Duration(days: 1))
        : endDateTime;

    if (!normalizedEndDateTime.isAfter(startDateTime)) {
      final t = TerminalTheme.forContext(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.startBeforeEnd),
          backgroundColor: t.error,
        ),
      );
      return;
    }

    final startUtc = orgWallClockToUtc(startDateTime, widget.timeZoneName);
    final endUtc = orgWallClockToUtc(
      normalizedEndDateTime,
      widget.timeZoneName,
    );

    setState(() => _isLoading = true);

    final Map<String, dynamic> shiftData = {
      'organizationId': widget.organizationId,
      'clientEmail': _selectedClientEmail,
      'startTime': startUtc.toIso8601String(),
      'endTime': endUtc.toIso8601String(),
      'notes': _notesController.text.trim(),
      'status': _selectedEmployeeEmail != null ? 'approved' : 'pending',
      if (_isIrregularSil) ...{
        'isIrregularSil': true,
        'irregularSilReason': _irregularSilReason,
        'crisisJustificationNotes': _crisisJustificationController.text.trim(),
        if (_incidentReportRefController.text.trim().isNotEmpty)
          'incidentReportReference': _incidentReportRefController.text.trim(),
      },
    };

    if (_selectedEmployeeEmail != null) {
      shiftData['employeeEmail'] = _selectedEmployeeEmail;
    }

    final api = ref.read(app_providers.apiMethodProvider);
    final result = await api.createShift(shiftData);

    if (mounted) {
      setState(() => _isLoading = false);

      if (result['success'] == true) {
        widget.onCreated();
      } else {
        final t = TerminalTheme.forContext(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['error']?.toString() ??
                  AppLocalizations.of(context)!.failedToCreateShift,
            ),
            backgroundColor: t.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return Dialog(
      backgroundColor: t.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: t.lime, width: 1.5),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(
          color: t.panel,
          borderRadius: BorderRadius.zero,
          boxShadow: const [],
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(width: 4, height: 18, color: t.lime),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.createNewShift.toUpperCase(),
                        style: t.display(size: 17, weight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close, color: t.muted, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_isFetchingData)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(color: t.lime),
                    ),
                  )
                else if (_clients.isEmpty)
                  TerminalNoticeBanner(
                    isError: true,
                    message: 'No participants found for this organization.',
                  )
                else
                  DropdownButtonFormField<String>(
                    initialValue: _selectedClientEmail,
                    dropdownColor: t.card,
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.participantFallback.toUpperCase(),
                      filled: true,
                      fillColor: t.card,
                      prefixIcon: Icon(Icons.person, color: t.lime, size: 18),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                    items: _clients
                        .map((client) {
                          final email = client['email'] as String?;
                          if (email == null) return null;
                          final name = _fullName(
                            client['firstName'],
                            client['lastName'],
                            l10n.participantFallback,
                          );
                          return DropdownMenuItem<String>(
                            value: email,
                            child: Text(
                              name,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 12,
                                weight: FontWeight.w700,
                                color: t.text,
                              ),
                            ),
                          );
                        })
                        .whereType<DropdownMenuItem<String>>()
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedClientEmail = value),
                    validator: (value) =>
                        value == null ? l10n.requiredField : null,
                    isExpanded: true,
                    icon: Icon(Icons.arrow_drop_down, color: t.text),
                  ),
                const SizedBox(height: 12),
                if (!_isFetchingData) ...[
                  DropdownButtonFormField<String>(
                    initialValue: _selectedEmployeeEmail,
                    dropdownColor: t.card,
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                    decoration: InputDecoration(
                      labelText: 'ASSIGN EMPLOYEE (OPTIONAL)',
                      filled: true,
                      fillColor: t.card,
                      prefixIcon: Icon(Icons.badge, color: t.muted, size: 18),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                      ),
                    ),
                    items: [
                      DropdownMenuItem<String>(
                        value: null,
                        child: Text(l10n.unassigned),
                      ),
                      ..._employees.map((emp) {
                        final email = emp['email'] as String?;
                        if (email == null) return null;
                        final name = _fullName(
                          emp['firstName'],
                          emp['lastName'],
                          'Employee',
                        );
                        return DropdownMenuItem<String>(
                          value: email,
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 12,
                              weight: FontWeight.w700,
                              color: t.text,
                            ),
                          ),
                        );
                      }).whereType<DropdownMenuItem<String>>(),
                    ],
                    onChanged: (value) =>
                        setState(() => _selectedEmployeeEmail = value),
                    isExpanded: true,
                    icon: Icon(Icons.arrow_drop_down, color: t.text),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  l10n.dateTimeLabel.toUpperCase(),
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final date = await showBauhausDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setState(() => _selectedDate = date);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(color: t.line, width: 1.5),
                      borderRadius: BorderRadius.zero,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today, size: 16, color: t.lime),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat(
                            'EEE dd MMM yyyy',
                            l10n.localeName,
                          ).format(_selectedDate).toUpperCase(),
                          style: t
                              .mono(
                                size: 12,
                                weight: FontWeight.w700,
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
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildTimePicker(
                        l10n.startLabel,
                        _startTime,
                        (time) => setState(() => _startTime = time),
                        t,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildTimePicker(
                        l10n.endLabel,
                        _endTime,
                        (time) => setState(() => _endTime = time),
                        t,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.notesLabel.toUpperCase(),
                    hintText: l10n.additionalDetailsHint,
                    filled: true,
                    fillColor: t.card,
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: _isIrregularSil ? t.primaryContainer : t.card,
                    border: Border.all(
                      color: _isIrregularSil ? t.lime : t.line,
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.zero,
                  ),
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: () =>
                            setState(() => _isIrregularSil = !_isIrregularSil),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.irregularSilToggle.toUpperCase(),
                                      style: t.mono(
                                        size: 11,
                                        weight: FontWeight.w800,
                                        color: _isIrregularSil
                                            ? t.onPrimaryContainer
                                            : t.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      l10n.irregularSilToggleSubtitle,
                                      style: t.mono(
                                        size: 9.5,
                                        weight: FontWeight.w500,
                                        color: _isIrregularSil
                                            ? t.onPrimaryContainer
                                            : t.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              IgnorePointer(
                                child: BauhausSwitch(
                                  value: _isIrregularSil,
                                  onChanged: (val) =>
                                      setState(() => _isIrregularSil = val),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_isIrregularSil) ...[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _irregularSilReason,
                          dropdownColor: t.card,
                          decoration: InputDecoration(
                            labelText: l10n.irregularSilReasonLabel,
                            filled: true,
                            fillColor: t.bg,
                            border: const OutlineInputBorder(
                              borderRadius: BorderRadius.zero,
                            ),
                            isDense: true,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: 'crisis',
                              child: Text(l10n.irregularSilCrisisEvent),
                            ),
                            DropdownMenuItem(
                              value: 'hospital_discharge',
                              child: Text(l10n.irregularSilHospitalDischarge),
                            ),
                            DropdownMenuItem(
                              value: 'prn_behavioral',
                              child: Text(l10n.irregularSilPrnBehavioral),
                            ),
                            DropdownMenuItem(
                              value: 'unplanned_absence_cover',
                              child: Text(
                                l10n.irregularSilUnplannedAbsenceCover,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'other',
                              child: Text(l10n.other),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _irregularSilReason = val);
                            }
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _crisisJustificationController,
                          decoration: InputDecoration(
                            labelText: l10n.paceCrisisJustificationLabel,
                            hintText: l10n.paceCrisisJustificationHint,
                            filled: true,
                            fillColor: t.bg,
                            border: const OutlineInputBorder(
                              borderRadius: BorderRadius.zero,
                            ),
                            isDense: true,
                          ),
                          maxLines: 2,
                          validator: (value) {
                            if (_isIrregularSil &&
                                (value == null || value.trim().isEmpty)) {
                              return l10n.paceCrisisJustificationRequired;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _incidentReportRefController,
                          decoration: InputDecoration(
                            labelText: l10n.incidentReportRefLabel,
                            hintText: l10n.incidentReportRefHint,
                            filled: true,
                            fillColor: t.bg,
                            border: const OutlineInputBorder(
                              borderRadius: BorderRadius.zero,
                            ),
                            isDense: true,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: l10n.cancelButton,
                        outlined: true,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TerminalActionButton(
                        label: l10n.createShift,
                        isLoading: _isLoading,
                        onPressed: _isLoading ? null : _createShift,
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

  Widget _buildTimePicker(
    String label,
    TimeOfDay time,
    ValueChanged<TimeOfDay> onChanged,
    TerminalThemeContext t,
  ) {
    return InkWell(
      onTap: () async {
        final newTime = await showTimePicker(
          context: context,
          initialTime: time,
          builder: (context, child) =>
              Theme(data: Theme.of(context), child: child!),
        );
        if (newTime != null) {
          onChanged(newTime);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: t.card,
          border: Border.all(color: t.line, width: 1.5),
          borderRadius: BorderRadius.zero,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: t.mono(size: 9, weight: FontWeight.w700, color: t.muted),
            ),
            const SizedBox(height: 3),
            Row(
              children: [
                Icon(Icons.access_time, size: 15, color: t.muted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    time.format(context),
                    style: t
                        .mono(size: 12, weight: FontWeight.w700, color: t.text)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
