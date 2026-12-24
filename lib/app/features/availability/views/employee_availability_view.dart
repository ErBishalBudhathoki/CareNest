import 'package:carenest/app/core/providers/app_providers.dart' as app_providers;
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_time_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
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
  final TextEditingController _maxHoursController = TextEditingController(text: '38');
  final List<_AvailabilityWindow> _windows = [];
  final List<_AvailabilityException> _exceptions = [];

  bool get _isSelf => widget.userId == null || widget.userId!.isEmpty;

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
        _error = response['message']?.toString() ?? 'Could not load availability';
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
    setState(() {
      _saving = false;
      _error = ok
          ? null
          : response['message']?.toString() ?? 'Could not save availability';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Availability saved'
              : (_error ?? 'Could not save availability'),
        ),
        backgroundColor: ok ? TerminalTheme.success : TerminalTheme.error,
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
    final colorScheme = Theme.of(context).colorScheme;
    final title = _isSelf
        ? 'MY AVAILABILITY'
        : 'AVAILABILITY${widget.employeeName != null ? ' · ${widget.employeeName!.toUpperCase()}' : ''}';
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          title,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: colorScheme.onSurface, width: 2)),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(BauhausDesign.space5),
              children: [
                Text(
                  'Tell Smart Scheduling when you can work.',
                  style: TerminalTheme.textTheme(context).headlineMedium,
                ),
                const SizedBox(height: BauhausDesign.space2),
                Text(
                  'Add weekly windows for the days you can work. With no windows '
                  'set you can be scheduled any time (leave, existing shifts and '
                  'weekly hours still apply). Use date exceptions for one-off '
                  'changes.',
                  style: TerminalTheme.textTheme(context).bodyMedium,
                ),
                const SizedBox(height: BauhausDesign.space4),
                if (_error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(BauhausDesign.space3),
                    decoration: BoxDecoration(
                      color: TerminalTheme.error.withValues(alpha: 0.15),
                      border: Border.all(color: colorScheme.outline, width: 1.5),
                    ),
                    child: Text(
                      _error!,
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: BauhausDesign.space3),
                ],
                BauhausCard(
                  padding: const EdgeInsets.all(BauhausDesign.space4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MAX WEEKLY HOURS',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: BauhausDesign.space2),
                      BauhausTextField(
                        controller: _maxHoursController,
                        hintText: 'e.g. 38',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: BauhausDesign.space5),
                BauhausSectionHeader(title: 'Weekly windows'),
                const SizedBox(height: BauhausDesign.space3),
                for (final day in _uiDayOrder) ...[
                  _buildDaySection(context, day),
                  const SizedBox(height: BauhausDesign.space3),
                ],
                const SizedBox(height: BauhausDesign.space3),
                BauhausSectionHeader(title: 'Date exceptions'),
                const SizedBox(height: BauhausDesign.space2),
                if (_exceptions.isEmpty)
                  Text(
                    'No exceptions. Add a date to block it or set special hours.',
                    style: TerminalTheme.textTheme(context).bodyMedium,
                  ),
                for (final ex in _exceptions)
                  Padding(
                    padding: const EdgeInsets.only(top: BauhausDesign.space2),
                    child: _buildExceptionRow(context, ex),
                  ),
                const SizedBox(height: BauhausDesign.space3),
                BauhausActionButton(
                  text: 'ADD EXCEPTION DATE',
                  icon: Icons.event_busy_rounded,
                  variant: BauhausActionVariant.ghost,
                  isOutlined: true,
                  onPressed: _addException,
                ),
                const SizedBox(height: BauhausDesign.space6),
                BauhausActionButton(
                  text: 'SAVE AVAILABILITY',
                  icon: Icons.save_rounded,
                  isLoading: _saving,
                  onPressed: _saving ? null : _save,
                ),
                const SizedBox(height: BauhausDesign.space8),
              ],
            ),
    );
  }

  Widget _buildDaySection(BuildContext context, int day) {
    final colorScheme = Theme.of(context).colorScheme;
    final dayWindows = _windows.where((w) => w.day == day).toList();
    return BauhausCard(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _dayLabels[day],
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Add window',
                icon: Icon(Icons.add_circle_outline, color: colorScheme.onSurface),
                onPressed: () => _addWindow(day),
              ),
            ],
          ),
          if (dayWindows.isEmpty)
            Text(
              'No windows — any time (unless you add windows for other days)',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            )
          else
            for (final w in dayWindows)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _editWindow(w),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            border: Border.all(
                              color: colorScheme.outline,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            '${w.startTime} – ${w.endTime}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove window',
                      icon: Icon(Icons.close, size: 18, color: colorScheme.onSurface),
                      onPressed: () => setState(() => _windows.remove(w)),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildExceptionRow(BuildContext context, _AvailabilityException ex) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ex.date,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              Text(
                ex.available ? 'AVAILABLE' : 'UNAVAILABLE',
                style: GoogleFonts.inter(
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: ex.available ? TerminalTheme.success : TerminalTheme.error,
                ),
              ),
              BauhausSwitch(
                value: ex.available,
                onChanged: (v) => setState(() => ex.available = v),
                semanticLabel: 'Available on ${ex.date}',
              ),
              IconButton(
                tooltip: 'Remove exception',
                icon: Icon(Icons.close, size: 18, color: colorScheme.onSurface),
                onPressed: () => setState(() => _exceptions.remove(ex)),
              ),
            ],
          ),
          if (ex.available)
            Row(
              children: [
                Expanded(
                  child: BauhausActionButton(
                    text: ex.startTime.isEmpty ? 'START' : ex.startTime,
                    icon: Icons.schedule_outlined,
                    isSmall: true,
                    isOutlined: true,
                    onPressed: () async {
                      final t = await showBauhausTimePicker(
                        context: context,
                        initialTime: _parseTime(
                          ex.startTime.isEmpty ? '09:00' : ex.startTime,
                        ),
                      );
                      if (t != null) setState(() => ex.startTime = _fmtTime(t));
                    },
                  ),
                ),
                const SizedBox(width: BauhausDesign.space2),
                Expanded(
                  child: BauhausActionButton(
                    text: ex.endTime.isEmpty ? 'END' : ex.endTime,
                    icon: Icons.schedule_outlined,
                    isSmall: true,
                    isOutlined: true,
                    onPressed: () async {
                      final t = await showBauhausTimePicker(
                        context: context,
                        initialTime: _parseTime(
                          ex.endTime.isEmpty ? '17:00' : ex.endTime,
                        ),
                      );
                      if (t != null) setState(() => ex.endTime = _fmtTime(t));
                    },
                  ),
                ),
              ],
            ),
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
    return name.isNotEmpty ? name : (e['email']?.toString() ?? 'Employee');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final filtered = _query.trim().isEmpty
        ? _employees
        : _employees.where((e) {
            final hay = '${_name(e)} ${e['email'] ?? ''}'.toLowerCase();
            return hay.contains(_query.trim().toLowerCase());
          }).toList();

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'EMPLOYEE AVAILABILITY',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: colorScheme.onSurface, width: 2)),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? ListView(
              padding: const EdgeInsets.all(BauhausDesign.space6),
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: BauhausDesign.space4),
                BauhausActionButton(
                  text: 'RETRY',
                  icon: Icons.refresh_rounded,
                  onPressed: _load,
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(BauhausDesign.space5),
              children: [
                Text(
                  'View or override an employee\'s availability',
                  style: TerminalTheme.textTheme(context).headlineMedium,
                ),
                const SizedBox(height: BauhausDesign.space3),
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Search by name or email',
                    prefixIcon: Icon(Icons.search_rounded),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: BauhausDesign.space4),
                if (filtered.isEmpty)
                  Text(
                    'No employees match this search.',
                    style: TerminalTheme.textTheme(context).bodyMedium,
                  )
                else
                  for (final e in filtered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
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
                        child: Container(
                          padding: const EdgeInsets.all(BauhausDesign.space3),
                          decoration: BoxDecoration(
                            color: colorScheme.surface,
                            border: Border.all(color: colorScheme.outline, width: 2),
                            boxShadow: const [BauhausDesign.shadowHardSm],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _name(e),
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    Text(
                                      e['email']?.toString() ?? '',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: colorScheme.onSurface),
                            ],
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
      child: _EmployeeAvailabilityViewBody(userId: userId, employeeName: employeeName),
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
