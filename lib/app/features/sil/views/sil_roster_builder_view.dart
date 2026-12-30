import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/repositories/sil_repository.dart';
import 'package:carenest/app/shared/utils/org_time_zone.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

/// Weekly SIL roster builder: builds a roster from shifts, groups entries by
/// day with ratio color-coding (1:1 lime, 1:2 cobalt, 1:3+ / sleepover orange,
/// vacant / understaffed red), supports publishing with ratio breach guard and
/// inline staff assignment.
class SILRosterBuilderView extends ConsumerStatefulWidget {
  const SILRosterBuilderView({
    super.key,
    required this.propertyId,
    required this.propertyName,
    this.weekStarting,
    this.autoBuild = false,
  });

  final String propertyId;
  final String propertyName;
  final DateTime? weekStarting;

  /// When true the roster is rebuilt from shifts on open, so the caller can
  /// land straight on the assign list after planning a week.
  final bool autoBuild;

  @override
  ConsumerState<SILRosterBuilderView> createState() =>
      _SILRosterBuilderViewState();
}

class _SILRosterBuilderViewState extends ConsumerState<SILRosterBuilderView> {
  SILRoster? _roster;
  late DateTime _weekStarting;
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _employees = const [];

  static DateTime _mondayOf(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.subtract(Duration(days: (d.weekday + 6) % 7));
  }

  SILRepository get _repo => ref.read(silRepositoryProvider);

  String get _weekIso => _weekStarting.toIso8601String().split('T').first;

  String _orgTimeZoneName = kDefaultAustralianTimeZone;

  int _isoWeekNumber(DateTime date) {
    final thursday = date.add(Duration(days: 4 - date.weekday));
    final firstJan = DateTime(thursday.year, 1, 1);
    return ((thursday.difference(firstJan).inDays) / 7).floor() + 1;
  }

  String _weekRangeLabel() {
    final end = _weekStarting.add(const Duration(days: 6));
    final wk = _isoWeekNumber(_weekStarting).toString().padLeft(2, '0');
    final startFmt = _weekStarting.month == end.month
        ? DateFormat('d').format(_weekStarting)
        : DateFormat('d MMM').format(_weekStarting).toUpperCase();
    final endFmt = DateFormat('d MMM yyyy').format(end).toUpperCase();
    return 'WK $wk • $startFmt-$endFmt';
  }

  /// Format an ISO-8601 instant (stored in UTC) as the organisation's state
  /// wall-clock `HH:MM`.
  String _localHm(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return '';
    final local = toOrgTime(parsed, _orgTimeZoneName);
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  DateTime? _localDate(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return null;
    final local = toOrgTime(parsed, _orgTimeZoneName);
    return DateTime(local.year, local.month, local.day);
  }

  double _entryDurationHours(SILRosterEntry entry) {
    if (entry.startTime == null || entry.endTime == null) return 0;
    final start = DateTime.tryParse(entry.startTime!);
    final end = DateTime.tryParse(entry.endTime!);
    if (start == null || end == null) return 0;
    final minutes = end.difference(start).inMinutes;
    return minutes > 0 ? minutes / 60.0 : 0;
  }

  String _ratioText(SILRosterEntry entry) {
    final staff = entry.requiredStaff > 0 ? entry.requiredStaff : 1;
    final participants = entry.clientIds.isNotEmpty
        ? entry.clientIds.length
        : staff;
    return '$staff:$participants';
  }

  Color _entryAccent(TerminalThemeContext t, SILRosterEntry entry) {
    final unassigned = entry.assignedStaff == 0 && entry.shiftId != null;
    if (unassigned || entry.compliance == 'understaffed') return t.error;
    if (entry.shiftType == 'sleepover') return t.orange;
    final ratio =
        entry.clientIds.length /
        (entry.requiredStaff > 0 ? entry.requiredStaff : 1);
    if (ratio >= 2.5) return t.orange;
    if (ratio >= 1.5) return t.cobalt;
    return t.lime;
  }

  @override
  void initState() {
    super.initState();
    _weekStarting = _mondayOf(widget.weekStarting ?? DateTime.now());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.autoBuild) {
        _build();
      } else {
        _load();
      }
      _loadEmployees();
      _loadOrgTimeZone();
    });
  }

  Future<void> _loadOrgTimeZone() async {
    final orgId = ref.read(app_providers.organizationIdProvider) ?? '';
    if (orgId.isEmpty) return;
    try {
      final zone = await ref.read(orgTimeZoneProvider(orgId).future);
      if (!mounted || zone.isEmpty) return;
      setState(() => _orgTimeZoneName = zone);
    } catch (_) {
      // Keep the default zone.
    }
  }

  Future<void> _loadEmployees() async {
    final orgId = ref.read(app_providers.organizationIdProvider);
    if (orgId == null || orgId.isEmpty) return;
    try {
      final api = ref.read(app_providers.apiMethodProvider);
      final response = await api.getOrganizationEmployees(orgId);
      final list = (response['employees'] as List?) ?? const [];
      if (!mounted) return;
      setState(() {
        _employees = list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .where((e) => (e['email']?.toString() ?? '').isNotEmpty)
            .toList();
      });
    } catch (_) {
      // Assignment is optional; the roster still renders without the list.
    }
  }

  /// Never displays raw emails or IDs — falls back to neutral `'Employee'`.
  String _employeeLabel(Map<String, dynamic> e) {
    final name = [e['firstName'], e['lastName']]
        .where((v) => v != null && v.toString().trim().isNotEmpty)
        .join(' ')
        .trim();
    return name.isEmpty || name.contains('@') ? 'Employee' : name;
  }

  String _resolveAssignedName(SILRosterEntry entry) {
    if (entry.assignedStaff == 0) return 'UNASSIGNED';
    for (final staffRef in entry.staffUserIds) {
      for (final e in _employees) {
        final matches =
            e['_id']?.toString() == staffRef ||
            e['id']?.toString() == staffRef ||
            e['userId']?.toString() == staffRef ||
            e['email']?.toString() == staffRef;
        if (matches) return _employeeLabel(e);
      }
    }
    return 'Employee';
  }

  Future<void> _assign(SILRosterEntry entry) async {
    if (entry.shiftId == null) return;
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    if (_employees.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.silRosterNoEmployees)));
      return;
    }
    final selected = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.info,
        icon: Icons.person_add_alt,
        title: Text(l10n.silRosterAssignWorker),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in _employees)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => Navigator.of(dialogContext).pop(e),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(color: t.line, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        TerminalMonogramTile(
                          name: _employeeLabel(e),
                          accent: t.lime,
                          size: 34,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _employeeLabel(e),
                            style: t.display(
                              size: 13.5,
                              weight: FontWeight.w700,
                              color: t.text,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right, size: 18, color: t.muted),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        actions: [
          BauhausActionButton(
            text: l10n.cancel,
            variant: BauhausActionVariant.ghost,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    try {
      final rosterId = _roster?.id;
      if (rosterId == null || entry.shiftId == null) return;
      final updated = await _repo.staffRosterEntry(
        rosterId,
        shiftId: entry.shiftId!,
        employeeEmail: selected['email'] as String,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.silRosterAssignedTo(_employeeLabel(selected))),
        ),
      );
      setState(() => _roster = updated);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final roster = await _repo.getRoster(
        propertyId: widget.propertyId,
        weekStarting: _weekIso,
      );
      if (mounted) setState(() => _roster = roster);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _build() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final roster = await _repo.buildRoster(
        propertyId: widget.propertyId,
        weekStarting: _weekIso,
      );
      if (mounted) setState(() => _roster = roster);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _publish({bool? forceOverride}) async {
    final roster = _roster;
    if (roster == null) return;
    try {
      final published = await _repo.publishRoster(
        roster.id,
        blockOnRatioBreach: forceOverride == true ? false : null,
      );
      if (mounted) setState(() => _roster = published);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.silRosterPublished),
          ),
        );
      }
    } catch (e) {
      final errStr = e.toString();
      if (mounted) {
        if (errStr.contains('RATIO_BREACH') ||
            errStr.toLowerCase().contains('understaffed')) {
          showDialog<void>(
            context: context,
            builder: (ctx) => BauhausDialog(
              tone: BauhausDialogTone.danger,
              icon: Icons.warning_amber_rounded,
              title: Text(AppLocalizations.of(ctx)!.silRosterRatioBreachTitle),
              content: Text(
                AppLocalizations.of(ctx)!.silRosterRatioBreachMessage,
              ),
              actions: [
                BauhausActionButton(
                  text: AppLocalizations.of(ctx)!.silRosterBackToRoster,
                  variant: BauhausActionVariant.ghost,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
                BauhausActionButton(
                  text: AppLocalizations.of(ctx)!.silRosterOverridePublish,
                  variant: BauhausActionVariant.danger,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _publish(forceOverride: true);
                  },
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('$e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    final roster = _roster;
    final bg = t.lime;
    final fg = t.onPrimary;
    final overlay = ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    final entries = roster?.entries ?? const <SILRosterEntry>[];
    final totalHours = entries.fold<double>(
      0,
      (acc, e) => acc + _entryDurationHours(e),
    );
    final sleepoverCount = entries
        .where((e) => e.shiftType == 'sleepover')
        .length;
    final totalStaff = entries.fold<int>(0, (a, e) => a + e.requiredStaff);
    final totalParticipants = entries.fold<int>(
      0,
      (a, e) =>
          a + (e.clientIds.isNotEmpty ? e.clientIds.length : e.requiredStaff),
    );
    final avgRatio = totalStaff > 0
        ? '1:${(totalParticipants / totalStaff).toStringAsFixed(1)}'
        : '—';

    return Scaffold(
      backgroundColor: t.bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          l10n.silRosterTitle(widget.propertyName),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.display(
            size: 16,
            weight: FontWeight.w800,
            color: fg,
            letterSpacing: 0.4,
          ),
        ),
        centerTitle: false,
        backgroundColor: bg,
        foregroundColor: fg,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlay,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: t.line, width: 2)),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: fg),
        ),
        actions: [
          if (roster != null && roster.status == 'draft')
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Center(
                child: InkWell(
                  onTap: _publish,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: t.bg,
                      border: Border.all(color: t.line, width: 1.5),
                    ),
                    child: Text(
                      l10n.silRosterPublish,
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w800,
                        color: t.lime,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: fg.withValues(alpha: 0.65),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'NDIS // SIL',
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w800,
                      color: fg,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: _buildSelectorPanel(t, l10n, roster),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: TerminalKpiTile(
                    label: 'Active hrs',
                    value: totalHours.toStringAsFixed(1),
                    accent: t.lime,
                    valueColor: t.lime,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'Sleepover',
                    value: sleepoverCount.toString().padLeft(2, '0'),
                    accent: t.cobalt,
                    valueColor: t.isLight ? t.cobalt : const Color(0xFF6B8FFF),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalKpiTile(
                    label: 'Ratio',
                    value: avgRatio,
                    accent: t.line,
                    valueColor: t.text,
                  ),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: TerminalNoticeBanner(message: _error!, isError: true),
            ),
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: t.lime))
                : roster == null || roster.entries.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: TerminalPanel(
                        color: t.card,
                        borderColor: t.line,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 32,
                              color: t.muted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.silRosterEmpty,
                              textAlign: TextAlign.center,
                              style: t.mono(
                                size: 12,
                                weight: FontWeight.w600,
                                color: t.muted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                    children: [
                      if (roster.ratioWarnings.isNotEmpty) ...[
                        _buildWarningsPanel(t, l10n, roster.ratioWarnings),
                        const SizedBox(height: 12),
                      ],
                      ..._buildGroupedEntries(t, roster.entries),
                    ],
                  ),
          ),
        ],
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: l10n.silRosterBuildFromShifts,
          icon: Icons.autorenew,
          outlined: roster != null && roster.entries.isNotEmpty,
          onPressed: _build,
        ),
      ),
    );
  }

  Widget _buildSelectorPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
    SILRoster? roster,
  ) {
    final statusColor = roster == null
        ? t.muted
        : roster.status == 'published'
        ? t.lime
        : t.orange;
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1.5,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Container(width: 7, height: 7, color: t.lime),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.propertyName.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 13.5,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TerminalStatusChip(
                  label: roster?.status ?? 'EMPTY',
                  color: statusColor,
                  filled: roster != null && roster.status == 'published',
                  fontSize: 9,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.chevron_left, color: t.text, size: 20),
                onPressed: () {
                  setState(
                    () => _weekStarting = _weekStarting.subtract(
                      const Duration(days: 7),
                    ),
                  );
                  _load();
                },
              ),
              Expanded(
                child: Text(
                  _weekRangeLabel(),
                  textAlign: TextAlign.center,
                  style: t
                      .mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: t.text,
                        letterSpacing: 0.7,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.chevron_right, color: t.text, size: 20),
                onPressed: () {
                  setState(
                    () => _weekStarting = _weekStarting.add(
                      const Duration(days: 7),
                    ),
                  );
                  _load();
                },
              ),
              Tooltip(
                message: l10n.silRosterBuildFromShifts,
                child: InkWell(
                  onTap: _build,
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: t.line, width: 1)),
                    ),
                    child: Icon(Icons.autorenew, size: 18, color: t.lime),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWarningsPanel(
    TerminalThemeContext t,
    AppLocalizations l10n,
    List<SILRatioWarning> warnings,
  ) {
    return TerminalPanel(
      color: t.error.withValues(alpha: t.isLight ? 0.1 : 0.14),
      borderColor: t.error,
      borderWidth: 1.5,
      stripeColor: t.error,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, size: 17, color: t.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.silRosterWarnings,
                  style: t.display(
                    size: 13,
                    weight: FontWeight.w800,
                    color: t.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final w in warnings)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                '• ${w.message}',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w600,
                  color: t.text,
                  height: 1.35,
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildGroupedEntries(
    TerminalThemeContext t,
    List<SILRosterEntry> entries,
  ) {
    final grouped = <DateTime, List<SILRosterEntry>>{};
    final undated = <SILRosterEntry>[];
    for (final entry in entries) {
      final date = _localDate(entry.startTime);
      if (date == null) {
        undated.add(entry);
      } else {
        grouped.putIfAbsent(date, () => []).add(entry);
      }
    }

    final sortedKeys = grouped.keys.toList()..sort();
    final widgets = <Widget>[];

    for (final day in sortedKeys) {
      final dayEntries = grouped[day]!;
      final dayHours = dayEntries.fold<double>(
        0,
        (a, e) => a + _entryDurationHours(e),
      );
      final vacantCount = dayEntries
          .where((e) => e.assignedStaff == 0 && e.shiftId != null)
          .length;

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('EEE d MMM').format(day).toUpperCase(),
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Text(
                vacantCount > 0
                    ? '$vacantCount VACANT'
                    : '${dayHours.toStringAsFixed(1)} HRS // ${dayEntries.length} SHIFT${dayEntries.length == 1 ? '' : 'S'}',
                style: t
                    .mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: vacantCount > 0 ? t.error : t.muted,
                      letterSpacing: 0.6,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
        ),
      );
      for (final entry in dayEntries) {
        widgets.add(_buildEntry(t, entry));
      }
      widgets.add(const SizedBox(height: 6));
    }

    if (undated.isNotEmpty) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 8),
          child: Text(
            'UNSCHEDULED',
            style: t.mono(
              size: 11,
              weight: FontWeight.w800,
              color: t.muted,
              letterSpacing: 0.8,
            ),
          ),
        ),
      );
      for (final entry in undated) {
        widgets.add(_buildEntry(t, entry));
      }
    }

    return widgets;
  }

  Widget _buildEntry(TerminalThemeContext t, SILRosterEntry entry) {
    final l10n = AppLocalizations.of(context)!;
    final accent = _entryAccent(t, entry);
    final unassigned = entry.assignedStaff == 0 && entry.shiftId != null;
    final start = _localHm(entry.startTime);
    final end = _localHm(entry.endTime);
    final timeRange = start.isEmpty
        ? entry.shiftType.replaceAll('_', ' ').toUpperCase()
        : end.isEmpty
        ? start
        : '$start - $end';
    final assignedName = _resolveAssignedName(entry);
    final participantCount = entry.clientIds.isNotEmpty
        ? entry.clientIds.length
        : entry.requiredStaff;
    final isCobalt = accent == t.cobalt;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: unassigned ? () => _assign(entry) : null,
        child: TerminalPanel(
          color: t.card,
          borderColor: unassigned ? t.error : t.line,
          borderWidth: unassigned ? 1.5 : 1,
          stripeColor: accent,
          padding: const EdgeInsets.all(11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    timeRange,
                    style: t
                        .mono(
                          size: 11.5,
                          weight: FontWeight.w800,
                          color: t.text,
                          letterSpacing: 0.4,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(width: 8),
                  TerminalStatusChip(
                    label: unassigned ? 'VACANT' : _ratioText(entry),
                    color: accent,
                    filled: unassigned || isCobalt,
                    fontSize: 9.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                  ),
                  const Spacer(),
                  if (unassigned)
                    BauhausActionButton(
                      text: l10n.silRosterAssign,
                      icon: Icons.person_add_alt,
                      isSmall: true,
                      onPressed: () => _assign(entry),
                    )
                  else if (entry.shiftType == 'sleepover')
                    Text(
                      'SLEEPOVER',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.orange,
                        letterSpacing: 0.6,
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(
                          alpha: t.isLight ? 0.14 : 0.16,
                        ),
                        border: Border.all(color: accent, width: 1),
                      ),
                      child: Text(
                        entry.compliance,
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w800,
                          color: isCobalt && !t.isLight
                              ? const Color(0xFF6B8FFF)
                              : accent,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  TerminalMonogramTile(
                    name: unassigned ? '??' : assignedName,
                    accent: accent,
                    filled: unassigned || isCobalt,
                    size: 32,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          assignedName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.display(
                            size: 13.5,
                            weight: FontWeight.w800,
                            color: unassigned ? t.error : t.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${entry.shiftType.replaceAll('_', ' ').toUpperCase()} · ${l10n.silRosterStaffCount(entry.assignedStaff, entry.requiredStaff)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t
                              .mono(
                                size: 9.5,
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
                  const SizedBox(width: 8),
                  Text(
                    '$participantCount PARTICIPANT${participantCount == 1 ? '' : 'S'}',
                    style: t
                        .mono(
                          size: 9.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.4,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
