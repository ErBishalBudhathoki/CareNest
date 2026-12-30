import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/holiday/models/holiday_model.dart';
import 'package:carenest/app/features/holiday/services/holiday_service.dart';
import 'package:carenest/app/features/holiday/views/add_holiday_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

class HolidayListView extends ConsumerStatefulWidget {
  final List<dynamic> holidays;
  final bool readonly;

  const HolidayListView({
    super.key,
    this.holidays = const [],
    this.readonly = false,
  });

  @override
  ConsumerState<HolidayListView> createState() => _HolidayListViewState();
}

class _HolidayListViewState extends ConsumerState<HolidayListView> {
  static const List<String> _stateFilters = <String>[
    'ALL',
    'NATIONAL',
    'ACT',
    'NSW',
    'NT',
    'QLD',
    'SA',
    'TAS',
    'VIC',
    'WA',
    'CUSTOM',
  ];

  List<Holiday> _allHolidays = [];
  String _selectedState = 'NSW';
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _primeFromInitialPayload(widget.holidays);
    _loadHolidays();
  }

  @override
  void didUpdateWidget(covariant HolidayListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.holidays, widget.holidays) &&
        widget.holidays.isNotEmpty) {
      _primeFromInitialPayload(widget.holidays);
    }
  }

  void _primeFromInitialPayload(List<dynamic> source) {
    final seeded = source.map(_toHoliday).whereType<Holiday>().toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (seeded.isEmpty) return;
    setState(() {
      _allHolidays = seeded;
    });
  }

  Holiday? _toHoliday(dynamic raw) {
    if (raw is Holiday) return raw;
    if (raw is! Map) return null;

    final map = Map<String, dynamic>.from(raw);
    final title = (map['Holiday'] ?? map['name'] ?? map['title'])?.toString();
    final date = _parseDateFlexible(map['Date'] ?? map['date']);
    if (title == null || title.trim().isEmpty || date == null) {
      return null;
    }

    final itemOrgId = map['organizationId'] ?? map['OrganizationId'];
    final isCustom =
        map['isCustom'] == true ||
        (itemOrgId != null && itemOrgId.toString().isNotEmpty);

    String jurisdiction = 'national';
    if (isCustom) {
      jurisdiction = 'custom';
    } else {
      final state = map['state']?.toString();
      if (state != null && state.trim().isNotEmpty) {
        jurisdiction = state.toLowerCase();
      }
    }

    return Holiday(
      id:
          (map['_id'] ??
                  map['id'] ??
                  'local_${date.millisecondsSinceEpoch}_${title.hashCode}')
              .toString(),
      title: title,
      date: date,
      jurisdiction: jurisdiction,
      isPublic: !isCustom,
      isCustom: isCustom,
    );
  }

  DateTime? _parseDateFlexible(dynamic rawDate) {
    if (rawDate == null) return null;
    final value = rawDate.toString().trim();
    if (value.isEmpty) return null;

    try {
      return DateTime.parse(value);
    } catch (_) {}

    try {
      return DateFormat('dd/MM/yyyy').parseStrict(value);
    } catch (_) {}

    try {
      return DateFormat('dd-MM-yyyy').parseStrict(value);
    } catch (_) {}

    try {
      return DateFormat('yyyy-MM-dd').parseStrict(value);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadHolidays() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final holidays = await ref.read(holidayServiceProvider).getAllHolidays();
      if (!mounted) return;
      setState(() {
        _allHolidays = holidays;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<Holiday> get _filteredHolidays {
    if (_selectedState == 'ALL') {
      return _allHolidays;
    }

    if (_selectedState == 'CUSTOM') {
      return _allHolidays.where((h) => h.isCustom).toList();
    }

    if (_selectedState == 'NATIONAL') {
      return _allHolidays
          .where((h) => h.isCustom || h.jurisdiction == 'national')
          .toList();
    }

    return _allHolidays.where((h) {
      if (h.isCustom) return true;
      if (h.jurisdiction == 'national') return true;
      return h.jurisdiction.toUpperCase() == _selectedState;
    }).toList();
  }

  void _addHoliday(Map<String, String> holiday) {
    _loadHolidays();
  }

  void _openAddHoliday() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AddHolidayScreen(addHoliday: _addHoliday, holidays: const []),
      ),
    );
  }

  Future<void> _confirmDeleteHoliday(Holiday holiday) async {
    if (!holiday.isCustom) return;
    final t = TerminalTheme.forContext(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.danger,
        icon: Icons.delete_outline,
        title: Text(
          'DELETE HOLIDAY',
          style: t.display(
            size: 16,
            weight: FontWeight.w800,
            color: terminalInkOn(t.error),
            letterSpacing: 0.7,
          ),
        ),
        content: Text(
          'Remove "${holiday.title.toUpperCase()}" (${DateFormat('dd/MM/yyyy').format(holiday.date)}) from your organisation holiday schedule?',
          style: t.mono(
            size: 12,
            weight: FontWeight.w600,
            color: t.text,
            height: 1.45,
          ),
        ),
        actions: [
          TerminalActionButton(
            label: 'CANCEL',
            outlined: true,
            expand: false,
            height: 40,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          TerminalActionButton(
            label: 'DELETE',
            background: t.error,
            expand: false,
            height: 40,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteHoliday(holiday);
    }
  }

  Future<void> _deleteHoliday(Holiday holiday) async {
    if (!holiday.isCustom) return;

    final backup = List<Holiday>.from(_allHolidays);
    setState(() {
      _allHolidays.removeWhere((h) => h.id == holiday.id);
    });

    try {
      await _deleteHolidayItem(holiday.id);
    } catch (e) {
      if (!mounted) return;
      final t = TerminalTheme.forContext(context);
      setState(() {
        _allHolidays = backup;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'FAILED TO DELETE HOLIDAY: $e',
            style: t.mono(size: 11, weight: FontWeight.w700, color: t.text),
          ),
          backgroundColor: t.panel,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.error, width: 1.5),
          ),
        ),
      );
    }
  }

  Future<dynamic> _deleteHolidayItem(String id) async {
    final apiMethod = ref.read(apiMethodProvider);
    return await apiMethod.deleteHolidayItem(id);
  }

  String _getDaysUntil(DateTime date, AppLocalizations l10n) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final difference = target.difference(today).inDays;

    if (difference == 0) {
      return l10n.today;
    }
    if (difference == 1) {
      return 'Tomorrow';
    }
    if (difference > 1) {
      return 'In $difference days';
    }
    return l10n.past;
  }

  String _filterLabel(String state) {
    switch (state) {
      case 'NATIONAL':
        return 'NATIONAL';
      case 'CUSTOM':
        return 'CUSTOM';
      default:
        return state;
    }
  }

  int _countUpcomingWithin90Days(List<Holiday> holidays) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final cutoff = today.add(const Duration(days: 90));
    return holidays.where((h) {
      final d = DateTime(h.date.year, h.date.month, h.date.day);
      return !d.isBefore(today) && !d.isAfter(cutoff);
    }).length;
  }

  int _scheduleYear(List<Holiday> holidays) {
    if (holidays.isEmpty) return DateTime.now().year;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (final h in holidays) {
      final d = DateTime(h.date.year, h.date.month, h.date.day);
      if (!d.isBefore(today)) return d.year;
    }
    return holidays.first.date.year;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final visibleHolidays = _filteredHolidays;
    final upcoming90 = _countUpcomingWithin90Days(visibleHolidays);
    final customCount = visibleHolidays.where((h) => h.isCustom).length;
    final yearLabel = _scheduleYear(visibleHolidays);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.holidays,
        centerTitle: false,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: t.onPrimary, size: 20),
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _loadHolidays,
          ),
          if (!widget.readonly)
            Padding(
              padding: const EdgeInsets.only(right: 14, left: 2),
              child: Center(
                heightFactor: 1,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _openAddHoliday,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: t.onPrimary, width: 1.5),
                      ),
                      child: Text(
                        '+ ADD',
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w800,
                          color: t.onPrimary,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // State filter chip strip
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: _buildFilterChipBar(t),
          ),

          // 2-column KPI telemetry strip
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              decoration: BoxDecoration(
                color: t.panel,
                border: Border.all(color: t.line, width: 1),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _KpiCell(
                        label: 'UPCOMING',
                        value: upcoming90.toString().padLeft(2, '0'),
                        detail: 'NEXT 90 DAYS',
                        valueColor: t.lime,
                        t: t,
                      ),
                    ),
                    Container(width: 1, color: t.line),
                    Expanded(
                      child: _KpiCell(
                        label: 'CUSTOM RULES',
                        value: customCount.toString().padLeft(2, '0'),
                        detail: 'ORG OVERRIDES',
                        valueColor: t.orange,
                        t: t,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Schedule section header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Container(
              padding: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: t.line, width: 1)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'HOLIDAY SCHEDULE // $yearLabel',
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
                  const SizedBox(width: 8),
                  Text(
                    '${visibleHolidays.length.toString().padLeft(2, '0')} ENTRIES',
                    style: t
                        .mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.6,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
          ),

          // List body
          Expanded(child: _buildBody(visibleHolidays, l10n, t)),
        ],
      ),
    );
  }

  Widget _buildFilterChipBar(TerminalThemeContext t) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < _stateFilters.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _buildStateChip(_stateFilters[i], t),
          ],
        ],
      ),
    );
  }

  Widget _buildStateChip(String state, TerminalThemeContext t) {
    final isSelected = _selectedState == state;
    final bg = isSelected ? t.lime : t.panel;
    final fg = isSelected ? terminalInkOn(bg) : t.muted;
    final border = isSelected ? t.lime : t.line;

    return Material(
      color: bg,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedState = state;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: border, width: isSelected ? 1.5 : 1),
          ),
          child: Text(
            _filterLabel(state),
            style: t.mono(
              size: 11,
              weight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.7,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    List<Holiday> holidays,
    AppLocalizations l10n,
    TerminalThemeContext t,
  ) {
    if (_isLoading && _allHolidays.isEmpty) {
      return Center(
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: t.lime,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'LOADING HOLIDAY SCHEDULE...',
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

    if (_errorMessage != null && _allHolidays.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TerminalNoticeBanner(
                message: _errorMessage!,
                isError: true,
                label: 'SYNC ERR',
              ),
              const SizedBox(height: 12),
              TerminalActionButton(
                label: 'RETRY SYNC',
                icon: Icons.refresh,
                onPressed: _loadHolidays,
              ),
            ],
          ),
        ),
      );
    }

    if (holidays.isEmpty) {
      return _buildEmptyState(l10n, t);
    }

    return RefreshIndicator(
      onRefresh: _loadHolidays,
      color: t.lime,
      backgroundColor: t.panel,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
        itemCount: holidays.length,
        itemBuilder: (context, index) =>
            _buildHolidayCard(holidays[index], l10n, t),
      ),
    );
  }

  Widget _buildHolidayCard(
    Holiday holiday,
    AppLocalizations l10n,
    TerminalThemeContext t,
  ) {
    final holidayDate = holiday.date;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDate = DateTime(
      holidayDate.year,
      holidayDate.month,
      holidayDate.day,
    );

    final isToday = itemDate == today;
    final isUpcoming = !itemDate.isBefore(today);
    final daysAway = itemDate.difference(today).inDays;
    final isUrgent = isToday || (isUpcoming && holiday.isCustom);
    final isSoon = isUpcoming && daysAway <= 30;

    final Color dateBg = isUrgent ? t.orange : (isUpcoming ? t.lime : t.panel);
    final Color dateFg = (isUrgent || isUpcoming)
        ? terminalInkOn(dateBg)
        : t.muted;

    final Color footerColor = isUrgent ? t.orange : (isSoon ? t.lime : t.muted);
    final IconData footerIcon = isToday
        ? Icons.warning_amber_rounded
        : (isUpcoming && holiday.isCustom
              ? Icons.bolt
              : (isSoon ? Icons.event_available : Icons.check_box_outlined));

    final isNational =
        !holiday.isCustom && holiday.jurisdiction.toLowerCase() == 'national';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: t.card,
          border: Border.all(color: t.line, width: 1),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left tabular date block
              Container(
                width: 68,
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: dateBg,
                  border: Border(right: BorderSide(color: t.line, width: 1)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      DateFormat('dd').format(holidayDate),
                      style: t
                          .mono(
                            size: 24,
                            weight: FontWeight.w800,
                            color: dateFg,
                          )
                          .copyWith(
                            height: 1.0,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('MMM').format(holidayDate).toUpperCase(),
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: dateFg,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),

              // Right content block
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              holiday.title.toUpperCase(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: t.display(
                                size: 15.5,
                                weight: FontWeight.w800,
                                color: t.text,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                          if (!widget.readonly && holiday.isCustom) ...[
                            const SizedBox(width: 8),
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _confirmDeleteHoliday(holiday),
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: t.panel,
                                    border: Border.all(
                                      color: t.error,
                                      width: 1,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.delete_outline,
                                    size: 16,
                                    color: t.error,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _TagChip(
                            label: holiday.isCustom
                                ? 'CUSTOM'
                                : (isNational
                                      ? 'NATIONAL'
                                      : holiday.jurisdiction.toUpperCase()),
                            textColor: t.text,
                            t: t,
                          ),
                          if (isNational)
                            _TagChip(
                              label: 'ALL STATES',
                              textColor: t.muted,
                              t: t,
                            ),
                          if (holiday.isCustom)
                            _TagChip(
                              label: 'ORG ENTRY',
                              textColor: t.muted,
                              t: t,
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.only(top: 8),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: t.line, width: 1),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(footerIcon, size: 15, color: footerColor),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${DateFormat('dd/MM/yyyy').format(holidayDate)} · ${_getDaysUntil(holidayDate, l10n).toUpperCase()}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t
                                    .mono(
                                      size: 10.5,
                                      weight: FontWeight.w700,
                                      color: footerColor,
                                      letterSpacing: 0.4,
                                    )
                                    .copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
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
      ),
    );
  }

  Widget _buildEmptyState(AppLocalizations l10n, TerminalThemeContext t) {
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
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1),
                ),
                child: Icon(Icons.calendar_today, size: 22, color: t.lime),
              ),
              const SizedBox(height: 12),
              Text(
                'NO HOLIDAYS FOUND',
                style: t.display(
                  size: 15,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Try another state filter or add a custom holiday.',
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              if (!widget.readonly) ...[
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: l10n.addHoliday,
                  icon: Icons.add,
                  onPressed: _openAddHoliday,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiCell extends StatelessWidget {
  final String label;
  final String value;
  final String detail;
  final Color valueColor;
  final TerminalThemeContext t;

  const _KpiCell({
    required this.label,
    required this.value,
    required this.detail,
    required this.valueColor,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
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
          const SizedBox(height: 4),
          Text(
            value,
            style: t
                .mono(size: 24, weight: FontWeight.w800, color: valueColor)
                .copyWith(
                  height: 1.05,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 10,
              weight: FontWeight.w600,
              color: t.muted,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final Color textColor;
  final TerminalThemeContext t;

  const _TagChip({
    required this.label,
    required this.textColor,
    required this.t,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Text(
        label,
        style: t.mono(
          size: 10,
          weight: FontWeight.w700,
          color: textColor,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
