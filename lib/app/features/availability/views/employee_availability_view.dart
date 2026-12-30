import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_time_picker.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _dayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const _uiDayOrder = [1, 2, 3, 4, 5, 6, 0];

class _AvailabilityWindow {
  int day;
  String startTime;
  String endTime;
  _AvailabilityWindow({
    required this.day,
    required this.startTime,
    required this.endTime,
  });
}

class _AvailabilityException {
  String date;
  bool available;
  String startTime;
  String endTime;
  String note;
  _AvailabilityException({
    required this.date,
    required this.available,
    this.startTime = '',
    this.endTime = '',
    this.note = '',
  });
}

String _fmtTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay _parseTime(String value) {
  final parts = value.split(':');
  final h = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 9;
  final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
  return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
}

/// Weekly availability + exceptions + max weekly hours.
/// With [userId] null the signed-in employee edits their own availability
/// (`/availability/me`); admins pass a userId to view/override an employee.
class _EmployeeAvailabilityViewBody extends ConsumerStatefulWidget {
  final String? userId;
  final String? employeeName;

  const _EmployeeAvailabilityViewBody({this.userId, this.employeeName});

  @override
  ConsumerState<_EmployeeAvailabilityViewBody> createState() =>
      _EmployeeAvailabilityViewState();
}

class _EmployeeAvailabilityViewState
    extends ConsumerState<_EmployeeAvailabilityViewBody> {
  bool _loading = true;
  bool _saving = false;
  String? _error;
  final TextEditingController _maxHoursController = TextEditingController(
    text: '38',
  );
  final List<_AvailabilityWindow> _windows = [];
  final List<_AvailabilityException> _exceptions = [];

  bool get _isSelf => widget.userId == null || widget.userId!.isEmpty;

  int get _activeDaysCount => _windows.map((w) => w.day).toSet().length;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _maxHoursController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = ref.read(app_providers.apiMethodProvider);
    final response = _isSelf
        ? await api.getMyAvailability()
        : await api.getEmployeeAvailability(widget.userId!);
    if (!mounted) return;
    if (response['success'] != true) {
      setState(() {
        _loading = false;
        _error =
            response['message']?.toString() ?? 'Could not load availability';
      });
      return;
    }
    final data = response['data'] is Map
        ? Map<String, dynamic>.from(response['data'] as Map)
        : const <String, dynamic>{};
    _windows
      ..clear()
      ..addAll(
        (data['weeklyWindows'] as List? ?? []).whereType<Map>().map(
          (w) => _AvailabilityWindow(
            day: (w['day'] as num?)?.toInt() ?? 1,
            startTime: w['startTime']?.toString() ?? '09:00',
            endTime: w['endTime']?.toString() ?? '17:00',
          ),
        ),
      );
    _exceptions
      ..clear()
      ..addAll(
        (data['exceptions'] as List? ?? []).whereType<Map>().map(
          (e) => _AvailabilityException(
            date: e['date']?.toString() ?? '',
            available: e['available'] == true,
            startTime: e['startTime']?.toString() ?? '',
            endTime: e['endTime']?.toString() ?? '',
            note: e['note']?.toString() ?? '',
          ),
        ),
      );
    _maxHoursController.text =
        ((data['maxWeeklyHours'] as num?)?.toDouble() ?? 38).toStringAsFixed(0);
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = {
      'weeklyWindows': _windows
          .map(
            (w) => {
              'day': w.day,
              'startTime': w.startTime,
              'endTime': w.endTime,
            },
          )
          .toList(),
      'exceptions': _exceptions
          .map(
            (e) => {
              'date': e.date,
              'available': e.available,
              'startTime': e.available ? e.startTime : '',
              'endTime': e.available ? e.endTime : '',
              'note': e.note,
            },
          )
          .toList(),
      'maxWeeklyHours': double.tryParse(_maxHoursController.text.trim()) ?? 38,
    };
    final api = ref.read(app_providers.apiMethodProvider);
    final response = _isSelf
        ? await api.updateMyAvailability(payload)
        : await api.updateEmployeeAvailability(widget.userId!, payload);
    if (!mounted) return;
    final ok = response['success'] == true;
    final t = TerminalTheme.forContext(context);
    final snackBg = ok ? t.lime : t.error;
    setState(() {
      _saving = false;
      _error = ok
          ? null
          : response['message']?.toString() ?? 'Could not save availability';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Availability saved' : (_error ?? 'Could not save availability'),
          style: t.mono(
            size: 12,
            weight: FontWeight.w700,
            color: terminalInkOn(snackBg),
          ),
        ),
        backgroundColor: snackBg,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
    );
  }

  Future<void> _addWindow([int? day]) async {
    final selectedDay = day ?? 1;
    final start = await showBauhausTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (start == null || !mounted) return;
    final end = await showBauhausTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 17, minute: 0),
    );
    if (end == null) return;
    setState(() {
      _windows.add(
        _AvailabilityWindow(
          day: selectedDay,
          startTime: _fmtTime(start),
          endTime: _fmtTime(end),
        ),
      );
    });
  }

  Future<void> _editWindow(_AvailabilityWindow window) async {
    final start = await showBauhausTimePicker(
      context: context,
      initialTime: _parseTime(window.startTime),
    );
    if (start == null || !mounted) return;
    final end = await showBauhausTimePicker(
      context: context,
      initialTime: _parseTime(window.endTime),
    );
    if (end == null) return;
    setState(() {
      window.startTime = _fmtTime(start);
      window.endTime = _fmtTime(end);
    });
  }

  Future<void> _addException() async {
    final now = DateTime.now();
    final picked = await showBauhausDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked == null) return;
    final date =
        '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
    setState(() {
      _exceptions.add(_AvailabilityException(date: date, available: false));
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final activeDays = _activeDaysCount;
    final bannerTitle = _isSelf
        ? 'My Availability'
        : (widget.employeeName?.trim().isNotEmpty == true
              ? widget.employeeName!.trim()
              : 'Employee Availability');
    final title = _isSelf ? 'MY AVAILABILITY' : 'AVAILABILITY';
    final subtitle = _isSelf
        ? 'SUPPORT WORKER // WEEKLY ROSTER'
        : 'ADMIN OVERRIDE // WEEKLY ROSTER';

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: title,
        subtitle: subtitle,
        centerTitle: false,
        onBack: () => Navigator.pop(context),
      ),
      body: _loading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: t.lime, strokeWidth: 2.5),
                  const SizedBox(height: 12),
                  Text(
                    'LOADING ROSTER...',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.9,
                    ),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              children: [
                TerminalContextBanner(
                  label: subtitle,
                  title: bannerTitle,
                  subtitle:
                      'Tell Smart Scheduling when you can work. Add weekly windows for your available days, or use date exceptions for one-off changes.',
                  accent: t.lime,
                  trailing: TerminalStatusChip(
                    label: '$activeDays DAYS ACTIVE',
                    color: activeDays > 0 ? t.lime : t.muted,
                    showLed: activeDays > 0,
                  ),
                ),
                const SizedBox(height: 12),
                if (_error != null) ...[
                  TerminalNoticeBanner(
                    label: 'ERROR',
                    message: _error!,
                    isError: true,
                  ),
                  const SizedBox(height: 12),
                ],
                TerminalPanel(
                  stripeColor: t.cobalt,
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'MAX WEEKLY HOURS',
                              style: t.mono(
                                size: 10.5,
                                weight: FontWeight.w800,
                                color: t.muted,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          TerminalStatusChip(
                            label: 'ROSTER CAP',
                            color: t.cobalt,
                            fontSize: 9,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _maxHoursController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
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
                        decoration: InputDecoration(
                          hintText: 'e.g. 38',
                          filled: true,
                          fillColor: t.bg,
                          suffixText: 'HRS / WK',
                          suffixStyle: t.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                TerminalSectionBar(
                  title: 'Weekly windows',
                  trailing: '${_windows.length} SLOTS',
                  subtitle:
                      'With no windows set you can be scheduled any time (leave, existing shifts and weekly hours still apply).',
                  accent: t.lime,
                ),
                const SizedBox(height: 10),
                for (final day in _uiDayOrder) ...[
                  _buildDaySection(context, day),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 10),
                TerminalSectionBar(
                  title: 'Date exceptions',
                  trailing: '${_exceptions.length} DATES',
                  accent: t.orange,
                ),
                const SizedBox(height: 10),
                if (_exceptions.isEmpty)
                  TerminalPanel(
                    color: t.card,
                    borderColor: t.line,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.event_available, size: 18, color: t.muted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'No exceptions. Add a date to block it or set special hours.',
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w500,
                              color: t.muted,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                for (final ex in _exceptions)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildExceptionRow(context, ex),
                  ),
                const SizedBox(height: 10),
                TerminalActionButton(
                  label: 'ADD EXCEPTION DATE',
                  icon: Icons.event_busy_rounded,
                  outlined: true,
                  borderColor: t.orange,
                  foreground: t.orange,
                  onPressed: _addException,
                ),
              ],
            ),
      bottomNavigationBar: _loading
          ? null
          : TerminalBottomActionBar(
              child: TerminalActionButton(
                label: 'SAVE AVAILABILITY',
                icon: Icons.save_rounded,
                isLoading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ),
    );
  }

  Widget _buildDaySection(BuildContext context, int day) {
    final t = TerminalTheme.forContext(context);
    final dayWindows = _windows.where((w) => w.day == day).toList();
    final hasWindows = dayWindows.isNotEmpty;

    return TerminalPanel(
      color: t.card,
      borderColor: hasWindows ? t.line : t.line.withValues(alpha: 0.7),
      stripeColor: hasWindows ? t.lime : null,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                _dayLabels[day].toUpperCase(),
                style: t.display(
                  size: 15,
                  weight: FontWeight.w800,
                  color: hasWindows ? t.text : t.muted,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 7,
                height: 7,
                color: hasWindows ? t.lime : t.muted.withValues(alpha: 0.45),
              ),
              const Spacer(),
              if (hasWindows)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: TerminalStatusChip(
                    label: '${dayWindows.length} SET',
                    color: t.lime,
                    fontSize: 9,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                  ),
                ),
              Tooltip(
                message: 'Add window',
                child: Material(
                  color: t.bg,
                  child: InkWell(
                    onTap: () => _addWindow(day),
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: hasWindows ? t.lime : t.line,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        Icons.add,
                        size: 18,
                        color: hasWindows ? t.lime : t.text,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!hasWindows) ...[
            const SizedBox(height: 8),
            Text(
              'No windows — any time (unless you add windows for other days)',
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.35,
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            for (var i = 0; i < dayWindows.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _buildWindowRow(context, dayWindows[i]),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildWindowRow(BuildContext context, _AvailabilityWindow w) {
    final t = TerminalTheme.forContext(context);
    return Row(
      children: [
        Expanded(
          child: Material(
            color: t.bg,
            child: InkWell(
              onTap: () => _editWindow(w),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: t.line, width: 1.2),
                ),
                child: Row(
                  children: [
                    Text(
                      'START',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      w.startTime,
                      style: t
                          .mono(
                            size: 12.5,
                            weight: FontWeight.w800,
                            color: t.text,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const Spacer(),
                    Text(
                      '->',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.lime,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'END',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      w.endTime,
                      style: t
                          .mono(
                            size: 12.5,
                            weight: FontWeight.w800,
                            color: t.text,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Remove window',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _windows.remove(w)),
              child: Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.bg,
                  border: Border.all(color: t.line, width: 1.2),
                ),
                child: Icon(Icons.close, size: 16, color: t.error),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExceptionRow(BuildContext context, _AvailabilityException ex) {
    final t = TerminalTheme.forContext(context);
    final accent = ex.available ? t.lime : t.error;
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ex.date,
                      style: t
                          .mono(
                            size: 13,
                            weight: FontWeight.w800,
                            color: t.text,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const SizedBox(height: 4),
                    TerminalStatusChip(
                      label: ex.available ? 'AVAILABLE' : 'UNAVAILABLE',
                      color: accent,
                      showLed: true,
                      fontSize: 9,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                    ),
                  ],
                ),
              ),
              BauhausSwitch(
                value: ex.available,
                onChanged: (v) => setState(() => ex.available = v),
                semanticLabel: 'Available on ${ex.date}',
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Remove exception',
                child: Material(
                  color: t.bg,
                  child: InkWell(
                    onTap: () => setState(() => _exceptions.remove(ex)),
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(color: t.line, width: 1.2),
                      ),
                      child: Icon(Icons.close, size: 16, color: t.error),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (ex.available) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TerminalActionButton(
                    label: ex.startTime.isEmpty ? 'START' : ex.startTime,
                    icon: Icons.schedule_outlined,
                    outlined: true,
                    height: 38,
                    onPressed: () async {
                      final picked = await showBauhausTimePicker(
                        context: context,
                        initialTime: _parseTime(
                          ex.startTime.isEmpty ? '09:00' : ex.startTime,
                        ),
                      );
                      if (picked != null) {
                        setState(() => ex.startTime = _fmtTime(picked));
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalActionButton(
                    label: ex.endTime.isEmpty ? 'END' : ex.endTime,
                    icon: Icons.schedule_outlined,
                    outlined: true,
                    height: 38,
                    onPressed: () async {
                      final picked = await showBauhausTimePicker(
                        context: context,
                        initialTime: _parseTime(
                          ex.endTime.isEmpty ? '17:00' : ex.endTime,
                        ),
                      );
                      if (picked != null) {
                        setState(() => ex.endTime = _fmtTime(picked));
                      }
                    },
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Admin: pick an employee to view/override their availability.
class _AdminAvailabilityListViewBody extends ConsumerStatefulWidget {
  final String organizationId;

  const _AdminAvailabilityListViewBody({required this.organizationId});

  @override
  ConsumerState<_AdminAvailabilityListViewBody> createState() =>
      _AdminAvailabilityListViewState();
}

class _AdminAvailabilityListViewState
    extends ConsumerState<_AdminAvailabilityListViewBody> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _employees = const [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = ref.read(app_providers.apiMethodProvider);
    final response = await api.getOrganizationEmployees(widget.organizationId);
    if (!mounted) return;
    if (response['success'] != true && response['employees'] == null) {
      setState(() {
        _loading = false;
        _error = response['message']?.toString() ?? 'Could not load employees';
      });
      return;
    }
    final raw = response['employees'];
    final list = (raw is List)
        ? raw.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
        : <Map<String, dynamic>>[];
    setState(() {
      _employees = list;
      _loading = false;
    });
  }

  String _name(Map<String, dynamic> e) {
    final name = '${e['firstName'] ?? ''} ${e['lastName'] ?? ''}'.trim();
    return name.isNotEmpty ? name : 'Employee';
  }

  String _subtitle(Map<String, dynamic> e) {
    final role = (e['role'] ?? e['position'] ?? '').toString().trim();
    if (role.isNotEmpty) return role.toUpperCase();
    return 'TEAM MEMBER';
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final filtered = _query.trim().isEmpty
        ? _employees
        : _employees.where((e) {
            final hay = '${_name(e)} ${e['email'] ?? ''}'.toLowerCase();
            return hay.contains(_query.trim().toLowerCase());
          }).toList();

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'EMPLOYEE AVAILABILITY',
        subtitle: 'ADMIN // ROSTER OVERRIDE',
        centerTitle: false,
        onBack: () => Navigator.pop(context),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: t.lime))
          : _error != null
          ? ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TerminalNoticeBanner(
                  label: 'ERROR',
                  message: _error!,
                  isError: true,
                ),
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: 'RETRY',
                  icon: Icons.refresh_rounded,
                  onPressed: _load,
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              children: [
                TerminalContextBanner(
                  label: 'TEAM ROSTER // AVAILABILITY',
                  title: 'Employee Availability',
                  subtitle: 'View or override an employee\'s availability.',
                  accent: t.lime,
                  trailing: TerminalStatusChip(
                    label: '${_employees.length} STAFF',
                    color: t.lime,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  style: t.mono(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search by name or email',
                    prefixIcon: Icon(Icons.search_rounded, color: t.muted),
                    filled: true,
                    fillColor: t.card,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TerminalSectionBar(
                  title: 'Team Directory',
                  trailing: '${filtered.length} SHOWN',
                  accent: t.cobalt,
                ),
                const SizedBox(height: 10),
                if (filtered.isEmpty)
                  TerminalPanel(
                    color: t.card,
                    borderColor: t.line,
                    child: Text(
                      'No employees match this search.',
                      style: t.mono(
                        size: 11.5,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  )
                else
                  for (final e in filtered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EmployeeAvailabilityView(
                                userId: (e['_id'] ?? e['id'] ?? '').toString(),
                                employeeName: _name(e),
                              ),
                            ),
                          ),
                          child: TerminalPanel(
                            color: t.card,
                            borderColor: t.line,
                            stripeColor: t.lime,
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                TerminalMonogramTile(
                                  name: _name(e),
                                  accent: t.cobalt,
                                  size: 40,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _name(e),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.display(
                                          size: 14,
                                          weight: FontWeight.w800,
                                          color: t.text,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _subtitle(e),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.mono(
                                          size: 10,
                                          weight: FontWeight.w700,
                                          color: t.muted,
                                          letterSpacing: 0.7,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: t.lime,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [EmployeeAvailabilityView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class EmployeeAvailabilityView extends StatelessWidget {
  final String? userId;
  final String? employeeName;

  const EmployeeAvailabilityView({super.key, this.userId, this.employeeName});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _EmployeeAvailabilityViewBody(
        userId: userId,
        employeeName: employeeName,
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [AdminAvailabilityListView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class AdminAvailabilityListView extends StatelessWidget {
  final String organizationId;

  const AdminAvailabilityListView({super.key, required this.organizationId});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _AdminAvailabilityListViewBody(organizationId: organizationId),
    );
  }
}
