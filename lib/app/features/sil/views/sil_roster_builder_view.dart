import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/utils/org_time_zone.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/repositories/sil_repository.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Weekly SIL roster builder (Phase 4). Builds a roster from shifts and shows
/// ratio compliance; supports publishing and inline staff assignment.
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

  /// Format an ISO-8601 instant (stored in UTC) as the organisation's state
  /// wall-clock `HH:MM` (a 09:00 NSW shift reads 09:00, not 22:00 UTC).
  String _localHm(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return '';
    final local = toOrgTime(parsed, _orgTimeZoneName);
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  void initState() {
    super.initState();
    _weekStarting = _mondayOf(widget.weekStarting ?? DateTime.now());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // When arriving straight from "Plan week & assign staff" the shifts were
      // just materialised, so build the roster immediately instead of showing
      // an empty "No roster for this week" state.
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

  String _employeeLabel(Map<String, dynamic> e) {
    final name = [e['firstName'], e['lastName']]
        .where((v) => v != null && v.toString().trim().isNotEmpty)
        .join(' ')
        .trim();
    return name.isEmpty ? (e['email']?.toString() ?? '') : name;
  }

  Future<void> _assign(SILRosterEntry entry) async {
    if (entry.shiftId == null) return;
    final l10n = AppLocalizations.of(context)!;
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
                padding: const EdgeInsets.only(bottom: BauhausDesign.space2),
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(dialogContext).colorScheme.surface,
                    border: Border.all(
                      color: Theme.of(dialogContext).colorScheme.outline,
                      width: 2,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Navigator.of(dialogContext).pop(e),
                      borderRadius: BorderRadius.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(BauhausDesign.space3),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _employeeLabel(e),
                                style: Theme.of(dialogContext)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: Theme.of(
                                dialogContext,
                              ).colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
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
      // Render counts from the server-recomputed roster instead of racing a
      // separate rebuild request.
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

  // Milestone 6.2: Ratio Breach Guard & Enforcement handling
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
    final roster = _roster;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.silRosterTitle(widget.propertyName),
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
        actions: [
          if (roster != null && roster.status == 'draft')
            TextButton(
              onPressed: _publish,
              child: Text(
                l10n.silRosterPublish,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.silRosterWeek(_weekIso)}'
                    '${roster != null ? ' · ${roster.status}' : ''}',
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () {
                    setState(
                      () => _weekStarting = _weekStarting.subtract(
                        const Duration(days: 7),
                      ),
                    );
                    _load();
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () {
                    setState(
                      () => _weekStarting = _weekStarting.add(
                        const Duration(days: 7),
                      ),
                    );
                    _load();
                  },
                ),
                IconButton(
                  tooltip: l10n.silRosterBuildFromShifts,
                  icon: const Icon(Icons.autorenew),
                  onPressed: _build,
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : roster == null || roster.entries.isEmpty
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        l10n.silRosterEmpty,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      if (roster.ratioWarnings.isNotEmpty)
                        BauhausCard(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.errorContainer,
                          borderColor: Theme.of(context).colorScheme.error,
                          padding: const EdgeInsets.all(BauhausDesign.space3),
                          margin: const EdgeInsets.only(
                            bottom: BauhausDesign.space3,
                          ),
                          child: Builder(
                            builder: (context) {
                              // Text inside must pair with errorContainer
                              // (onErrorContainer), not the surrounding
                              // onSurface — the default would render
                              // near-white text on the pale error background
                              // in dark mode and become unreadable.
                              final warnColor = Theme.of(
                                context,
                              ).colorScheme.onErrorContainer;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.silRosterWarnings,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: warnColor,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  ...roster.ratioWarnings.map(
                                    (w) => Text(
                                      '• ${w.message}',
                                      style: TextStyle(color: warnColor),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: 8),
                      ...roster.entries.map(_buildEntry),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntry(SILRosterEntry entry) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final color = entry.compliance == 'ok'
        ? theme.colorScheme.primary
        : entry.compliance == 'understaffed'
        ? theme.colorScheme.error
        : theme.colorScheme.tertiary;
    final unassigned = entry.assignedStaff == 0 && entry.shiftId != null;
    final start = _localHm(entry.startTime);
    final end = _localHm(entry.endTime);
    final timeRange = start.isEmpty
        ? ''
        : end.isEmpty
        ? start
        : '$start–$end';

    return BauhausCard(
      margin: const EdgeInsets.only(bottom: BauhausDesign.space3),
      padding: const EdgeInsets.all(BauhausDesign.space3),
      onTap: unassigned ? () => _assign(entry) : null,
      child: Row(
        children: [
          Icon(Icons.event, color: color),
          const SizedBox(width: BauhausDesign.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.shiftType,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$timeRange · ${l10n.silRosterStaffCount(entry.assignedStaff, entry.requiredStaff)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: BauhausDesign.space2),
          if (unassigned)
            BauhausActionButton(
              text: l10n.silRosterAssign,
              icon: Icons.person_add_alt,
              isSmall: true,
              onPressed: () => _assign(entry),
            )
          else
            BauhausChip(
              label: entry.compliance,
              isSmall: true,
              isSelected: entry.compliance == 'ok',
              color: color,
            ),
        ],
      ),
    );
  }
}
