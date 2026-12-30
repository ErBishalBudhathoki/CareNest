import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_time_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _fmtTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay _parseTime(String value) {
  final parts = value.split(':');
  final h = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 9;
  final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
  return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
}

String _safePersonName(String? raw, {required String fallback}) {
  final cleaned = (raw ?? '').trim();
  if (cleaned.isEmpty || cleaned.contains('@')) return fallback;
  return cleaned;
}

double _patternDurationHours(Map<String, dynamic> p) {
  final s = _parseTime(p['startTime']?.toString() ?? '09:00');
  final e = _parseTime(p['endTime']?.toString() ?? '12:00');
  var mins = (e.hour * 60 + e.minute) - (s.hour * 60 + s.minute);
  if (mins < 0) mins += 24 * 60;
  final breakMins = (p['breakMinutes'] as num?)?.toInt() ?? 0;
  mins = (mins - breakMins).clamp(0, 24 * 60);
  return mins / 60.0;
}

Map<String, double> _computeDailyHours(List<Map<String, dynamic>> patterns) {
  final totals = <String, double>{for (final d in _weekdays) d: 0.0};
  for (final p in patterns) {
    final hours = _patternDurationHours(p);
    final weight = p['frequency']?.toString() == 'fortnightly' ? 0.5 : 1.0;
    final rawDays = p['days'] as List? ?? const [];
    for (final d in rawDays) {
      final token = d.toString().trim().toLowerCase();
      final match = _weekdays.firstWhere(
        (w) => w.toLowerCase() == token,
        orElse: () => '',
      );
      if (match.isNotEmpty) {
        totals[match] = (totals[match] ?? 0) + (hours * weight);
      }
    }
  }
  return totals;
}

/// Admin: recurring service expectations for one client (what the client
/// expects to be scheduled). Manual rows are editable; rows synced from a
/// signed service agreement or a SIL Roster of Care are read-only.
class ClientServicePatternsView extends ConsumerStatefulWidget {
  final String clientId;
  final String clientName;
  final String clientEmail;

  const ClientServicePatternsView({
    super.key,
    required this.clientId,
    required this.clientName,
    this.clientEmail = '',
  });

  @override
  ConsumerState<ClientServicePatternsView> createState() =>
      _ClientServicePatternsViewState();
}

class _ClientServicePatternsViewState
    extends ConsumerState<ClientServicePatternsView> {
  List<Map<String, dynamic>> _patterns = const [];
  Map<String, String> _employeeNamesByEmail = const {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = ref.read(app_providers.apiMethodProvider);
    final orgId = ref.read(app_providers.organizationIdProvider) ?? '';
    final response = await api.getClientServicePatterns(
      clientId: widget.clientId,
    );

    final names = <String, String>{};
    if (orgId.isNotEmpty) {
      try {
        final empRes = await api.getOrganizationEmployees(orgId);
        for (final raw in (empRes['employees'] as List? ?? const [])) {
          if (raw is! Map) continue;
          final email = (raw['email'] ?? '').toString().trim().toLowerCase();
          final fullName = '${raw['firstName'] ?? ''} ${raw['lastName'] ?? ''}'
              .trim();
          if (email.isNotEmpty &&
              fullName.isNotEmpty &&
              !fullName.contains('@')) {
            names[email] = fullName;
          }
        }
      } catch (_) {
        // Non-fatal: fallback label 'Employee' prevents raw email display.
      }
    }

    if (!mounted) return;
    if (response['success'] != true || response['data'] is! List) {
      setState(() {
        _loading = false;
        _employeeNamesByEmail = names;
        _error =
            response['message']?.toString() ??
            'Could not load service expectations';
      });
      return;
    }
    setState(() {
      _patterns = (response['data'] as List)
          .whereType<Map>()
          .map((p) => Map<String, dynamic>.from(p))
          .toList();
      _employeeNamesByEmail = names;
      _loading = false;
    });
  }

  Future<void> _openEditor([Map<String, dynamic>? existing]) async {
    final t = TerminalTheme.forContext(context);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (_) =>
          _PatternEditorSheet(clientId: widget.clientId, existing: existing),
    );
    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _delete(Map<String, dynamic> pattern) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final t = TerminalTheme.forContext(dialogContext);
        return BauhausDialog(
          tone: BauhausDialogTone.danger,
          icon: Icons.delete_outline,
          title: const Text('REMOVE EXPECTATION?'),
          content: Text(
            'Smart Scheduling will stop generating slots for this service.',
            style: t.mono(
              size: 12,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.4,
            ),
          ),
          actions: [
            TerminalActionButton(
              label: 'Cancel',
              outlined: true,
              expand: false,
              height: 40,
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
            TerminalActionButton(
              label: 'Remove',
              expand: false,
              height: 40,
              background: t.error,
              foreground: terminalInkOn(t.error),
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    final api = ref.read(app_providers.apiMethodProvider);
    final response = await api.deleteClientServicePattern(
      pattern['id'].toString(),
    );
    if (!mounted) return;
    if (response['success'] != true) {
      final t = TerminalTheme.forContext(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message']?.toString() ?? 'Could not remove expectation',
            style: t.mono(size: 12, color: terminalInkOn(t.error)),
          ),
          backgroundColor: t.error,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        ),
      );
      return;
    }
    await _load();
  }

  String _mostCommonLabel() {
    if (_patterns.isEmpty) return 'NONE';
    final counts = <String, int>{};
    for (final p in _patterns) {
      final item = p['ndisItem'] is Map
          ? Map<String, dynamic>.from(p['ndisItem'] as Map)
          : null;
      final label = (p['label']?.toString().trim().isNotEmpty == true)
          ? p['label'].toString().trim()
          : (item?['itemName'] ?? item?['name'] ?? 'SUPPORT').toString().trim();
      final short = label.split(RegExp(r'\s+')).take(2).join(' ').toUpperCase();
      counts[short] = (counts[short] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.key;
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final dailyHours = _computeDailyHours(_patterns);
    final avgWeeklyHours = dailyHours.values.fold<double>(
      0,
      (sum, h) => sum + h,
    );
    final participantName = _safePersonName(
      widget.clientName,
      fallback: 'Participant',
    );
    final sources = _patterns
        .map((p) => (p['source'] ?? 'manual').toString().toUpperCase())
        .toSet()
        .map((s) => s == 'SIL_ROC' ? 'SIL ROC' : s)
        .join(' • ');

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Service Patterns',
        subtitle: 'Expectations',
        centerTitle: false,
      ),
      body: _loading
          ? const Center(child: BauhausLoadingState())
          : ListView(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              children: [
                TerminalContextBanner(
                  label: 'PARTICIPANT',
                  title: participantName,
                  subtitle: sources.isNotEmpty
                      ? 'RECURRING SCHEDULE • $sources'
                      : 'RECURRING SERVICES • SMART SCHEDULING',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: t.panel,
                      border: Border.all(color: t.lime, width: 1),
                    ),
                    child: Text(
                      '${_patterns.length.toString().padLeft(2, '0')} RULES',
                      style: t.mono(
                        size: 9.5,
                        weight: FontWeight.w800,
                        color: t.lime,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  accent: t.lime,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TerminalKpiTile(
                        label: 'Avg Hrs/Wk',
                        value: avgWeeklyHours.toStringAsFixed(1),
                        accent: t.lime,
                        valueColor: t.lime,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalKpiTile(
                        label: 'Most Common',
                        value: _mostCommonLabel(),
                        accent: t.line,
                        valueColor: t.text,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TerminalKpiTile(
                        label: 'Active',
                        value: _patterns.length.toString().padLeft(2, '0'),
                        accent: t.cobalt,
                        valueColor: t.lime,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildWeeklyRhythmChart(context, dailyHours),
                const SizedBox(height: 16),
                TerminalSectionBar(
                  title: 'Detected Recurring Patterns',
                  trailing:
                      '${_patterns.length.toString().padLeft(2, '0')} ACTIVE',
                ),
                const SizedBox(height: 10),
                if (_error != null) ...[
                  TerminalNoticeBanner(message: _error!, isError: true),
                  const SizedBox(height: 12),
                ],
                if (_patterns.isEmpty && _error == null)
                  const BauhausEmptyState(
                    title: 'No Service Expectations',
                    subtitle:
                        'Add an expectation, or sign a service agreement / activate a SIL roster of care to generate them.',
                    icon: Icons.repeat_rounded,
                  ),
                for (final p in _patterns) ...[
                  _patternCard(context, p),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 12),
              ],
            ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: 'Add Service Expectation',
          icon: Icons.add_rounded,
          background: t.lime,
          foreground: terminalInkOn(t.lime),
          onPressed: () => _openEditor(),
        ),
      ),
    );
  }

  Widget _buildWeeklyRhythmChart(
    BuildContext context,
    Map<String, double> dailyHours,
  ) {
    final t = TerminalTheme.forContext(context);
    final maxHours = dailyHours.values.fold<double>(
      0,
      (max, h) => h > max ? h : max,
    );
    final scaleMax = maxHours <= 0 ? 1.0 : maxHours;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'WEEKLY RHYTHM // MON-SUN',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: t.text,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              Text(
                'HRS/DAY',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 126,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < _weekdays.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _buildRhythmBar(
                      t,
                      day: _weekdays[i],
                      hours: dailyHours[_weekdays[i]] ?? 0,
                      ratio: (dailyHours[_weekdays[i]] ?? 0) / scaleMax,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRhythmBar(
    TerminalThemeContext t, {
    required String day,
    required double hours,
    required double ratio,
  }) {
    final barHeight = hours <= 0 ? 3.0 : (ratio.clamp(0.08, 1.0) * 82.0);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          hours.toStringAsFixed(1),
          style: t
              .mono(
                size: 10,
                weight: FontWeight.w700,
                color: hours > 0 ? t.text : t.muted,
              )
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          height: barHeight,
          color: hours > 0 ? t.lime : t.line,
        ),
        const SizedBox(height: 6),
        Text(
          day.toUpperCase(),
          style: t.mono(
            size: 9.5,
            weight: FontWeight.w700,
            color: t.muted,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _patternCard(BuildContext context, Map<String, dynamic> p) {
    final t = TerminalTheme.forContext(context);
    final source = p['source']?.toString() ?? 'manual';
    final editable = source == 'manual';
    final rawDays = (p['days'] as List? ?? const [])
        .map((d) => d.toString().trim().toUpperCase())
        .where((d) => d.isNotEmpty)
        .toList();
    final item = p['ndisItem'] is Map
        ? Map<String, dynamic>.from(p['ndisItem'] as Map)
        : null;
    final itemLabel = item != null
        ? '${item['itemName'] ?? item['name'] ?? item['itemNumber'] ?? 'Support Item'}'
        : 'No support item';
    final title = p['label']?.toString().trim().isNotEmpty == true
        ? p['label'].toString().trim()
        : itemLabel;
    final preferredEmails = (p['preferredEmployeeEmails'] as List? ?? const [])
        .map((e) => e.toString().trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toList();
    final preferredNames = preferredEmails
        .map((email) => _employeeNamesByEmail[email] ?? 'Employee')
        .toSet()
        .join(', ');
    final badgeColor = switch (source) {
      'agreement' => t.cobalt,
      'sil_roc' => t.cobalt,
      _ => t.lime,
    };
    final badgeText = switch (source) {
      'sil_roc' => 'SIL ROC',
      'agreement' => 'AGREEMENT',
      _ => (p['frequency'] == 'fortnightly' ? 'FORTNIGHTLY' : 'WEEKLY'),
    };
    final breakMins = (p['breakMinutes'] as num?)?.toInt() ?? 0;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: badgeColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: badgeText,
                color: badgeColor,
                filled: true,
                fontSize: 9.5,
              ),
            ],
          ),
          if (title != itemLabel) ...[
            const SizedBox(height: 4),
            Text(
              itemLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w500,
                color: t.muted,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final d in rawDays)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Text(
                    d,
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: t.panel,
                  border: Border.all(color: t.lime, width: 1),
                ),
                child: Text(
                  '${p['startTime']}–${p['endTime']}',
                  style: t
                      .mono(size: 10, weight: FontWeight.w800, color: t.lime)
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              if (breakMins > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Text(
                    '${breakMins}M BREAK',
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w700,
                      color: t.muted,
                    ),
                  ),
                ),
              if (p['highIntensity'] == true)
                TerminalStatusChip(
                  label: 'HIGH INTENSITY',
                  color: t.orange,
                  filled: false,
                  fontSize: 9.5,
                ),
            ],
          ),
          if (preferredNames.isNotEmpty || editable) ...[
            const SizedBox(height: 12),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 9),
          ],
          if (preferredNames.isNotEmpty)
            Row(
              children: [
                Text(
                  'PRIMARY WORKER',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    preferredNames,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                ),
              ],
            ),
          if (editable) ...[
            if (preferredNames.isNotEmpty) const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TerminalActionButton(
                    label: 'Edit',
                    icon: Icons.edit_outlined,
                    outlined: true,
                    height: 36,
                    onPressed: () => _openEditor(p),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TerminalActionButton(
                    label: 'Remove',
                    icon: Icons.delete_outline,
                    outlined: true,
                    borderColor: t.error,
                    foreground: t.error,
                    height: 36,
                    onPressed: () => _delete(p),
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

class _PatternEditorSheet extends ConsumerStatefulWidget {
  final String clientId;
  final Map<String, dynamic>? existing;

  const _PatternEditorSheet({required this.clientId, this.existing});

  @override
  ConsumerState<_PatternEditorSheet> createState() =>
      _PatternEditorSheetState();
}

class _PatternEditorSheetState extends ConsumerState<_PatternEditorSheet> {
  final _labelController = TextEditingController();
  final _breakController = TextEditingController(text: '0');
  final Set<String> _selectedDays = {};
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 12, minute: 0);
  bool _highIntensity = false;
  String _frequency = 'weekly';
  Map<String, dynamic>? _ndisItem;
  final Set<String> _preferredEmails = {};
  List<Map<String, dynamic>> _supportItems = const [];
  List<Map<String, dynamic>> _employees = const [];
  bool _loadingOptions = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _labelController.text = e['label']?.toString() ?? '';
      _breakController.text = ((e['breakMinutes'] as num?)?.toInt() ?? 0)
          .toString();
      for (final d in (e['days'] as List? ?? const [])) {
        final match = _weekdays.firstWhere(
          (x) => x.toLowerCase() == d.toString().trim().toLowerCase(),
          orElse: () => '',
        );
        if (match.isNotEmpty) _selectedDays.add(match);
      }
      _start = _parseTime(e['startTime']?.toString() ?? '09:00');
      _end = _parseTime(e['endTime']?.toString() ?? '12:00');
      _highIntensity = e['highIntensity'] == true;
      _frequency = e['frequency']?.toString() == 'fortnightly'
          ? 'fortnightly'
          : 'weekly';
      if (e['ndisItem'] is Map) {
        _ndisItem = Map<String, dynamic>.from(e['ndisItem'] as Map);
      }
      for (final p in (e['preferredEmployeeEmails'] as List? ?? const [])) {
        final normalized = p.toString().trim().toLowerCase();
        if (normalized.isNotEmpty) _preferredEmails.add(normalized);
      }
    }
    _loadOptions();
  }

  @override
  void dispose() {
    _labelController.dispose();
    _breakController.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    final api = ref.read(app_providers.apiMethodProvider);
    final orgId = ref.read(app_providers.organizationIdProvider) ?? '';
    try {
      final items = await api.getAllSupportItems();
      final employees = orgId.isNotEmpty
          ? await api.getOrganizationEmployees(orgId)
          : <String, dynamic>{'success': false};
      if (!mounted) return;
      setState(() {
        _supportItems = items;
        _employees = (employees['employees'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loadingOptions = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingOptions = false);
    }
  }

  Future<void> _pickSupportItem() async {
    final t = TerminalTheme.forContext(context);
    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (_) => _SupportItemPicker(items: _supportItems),
    );
    if (picked != null) setState(() => _ndisItem = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_selectedDays.isEmpty) {
      setState(() => _error = 'Select at least one day');
      return;
    }
    if (_fmtTime(_start) == _fmtTime(_end)) {
      setState(() => _error = 'Start and end time cannot be the same');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = {
      'clientId': widget.clientId,
      'label': _labelController.text.trim(),
      'days': _selectedDays.toList(),
      'startTime': _fmtTime(_start),
      'endTime': _fmtTime(_end),
      'breakMinutes': int.tryParse(_breakController.text.trim()) ?? 0,
      'highIntensity': _highIntensity,
      'frequency': _frequency,
      'ndisItem': _ndisItem,
      'preferredEmployeeEmails': _preferredEmails.toList(),
    };
    final api = ref.read(app_providers.apiMethodProvider);
    final existingId = widget.existing?['id']?.toString();
    final response = existingId != null
        ? await api.updateClientServicePattern(existingId, payload)
        : await api.createClientServicePattern(payload);
    if (!mounted) return;
    if (response['success'] == true) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _saving = false;
      _error = response['message']?.toString() ?? 'Could not save expectation';
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: t.primaryContainer,
                  border: Border(
                    top: BorderSide(color: t.line, width: 2),
                    bottom: BorderSide(color: t.line, width: 1.5),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.existing == null
                            ? '01 // ADD EXPECTATION'
                            : '01 // EDIT EXPECTATION',
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w800,
                          color: t.onPrimaryContainer,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: t.onPrimaryContainer),
                      onPressed: () => Navigator.pop(context),
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_error != null) ...[
                      TerminalNoticeBanner(message: _error!, isError: true),
                      const SizedBox(height: 12),
                    ],
                    BauhausTextField(
                      controller: _labelController,
                      label: 'LABEL (OPTIONAL)',
                      hintText: 'e.g. Morning self-care',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'NDIS SUPPORT ITEM',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TerminalActionButton(
                      label: _ndisItem == null
                          ? 'Select NDIS Item'
                          : '${_ndisItem!['itemName'] ?? _ndisItem!['name'] ?? ''} (${_ndisItem!['itemNumber'] ?? _ndisItem!['supportItemNumber'] ?? ''})',
                      icon: Icons.search_rounded,
                      outlined: true,
                      borderColor: t.line,
                      foreground: _ndisItem == null ? t.muted : t.text,
                      uppercase: false,
                      onPressed: _loadingOptions ? null : _pickSupportItem,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'DAYS',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final d in _weekdays)
                          _buildToggleChip(
                            t,
                            label: d.toUpperCase(),
                            selected: _selectedDays.contains(d),
                            onTap: () => setState(() {
                              if (_selectedDays.contains(d)) {
                                _selectedDays.remove(d);
                              } else {
                                _selectedDays.add(d);
                              }
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TerminalActionButton(
                            label: 'START ${_fmtTime(_start)}',
                            icon: Icons.schedule_outlined,
                            outlined: true,
                            height: 40,
                            onPressed: () async {
                              final picked = await showBauhausTimePicker(
                                context: context,
                                initialTime: _start,
                              );
                              if (picked != null) {
                                setState(() => _start = picked);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TerminalActionButton(
                            label: 'END ${_fmtTime(_end)}',
                            icon: Icons.schedule_outlined,
                            outlined: true,
                            height: 40,
                            onPressed: () async {
                              final picked = await showBauhausTimePicker(
                                context: context,
                                initialTime: _end,
                              );
                              if (picked != null) {
                                setState(() => _end = picked);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    BauhausTextField(
                      controller: _breakController,
                      label: 'UNPAID BREAK (MINUTES)',
                      hintText: '0',
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TerminalPanel(
                      color: t.card,
                      borderColor: t.line,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'HIGH INTENSITY SUPPORT',
                              style: t.mono(
                                size: 11,
                                weight: FontWeight.w700,
                                color: t.text,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          BauhausSwitch(
                            value: _highIntensity,
                            onChanged: (v) =>
                                setState(() => _highIntensity = v),
                            semanticLabel: 'High intensity support',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'FREQUENCY',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TerminalFilterBar(
                      labels: const ['WEEKLY', 'FORTNIGHTLY'],
                      selectedIndex: _frequency == 'fortnightly' ? 1 : 0,
                      onSelected: (index) => setState(
                        () =>
                            _frequency = index == 1 ? 'fortnightly' : 'weekly',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'PREFERRED EMPLOYEES (OPTIONAL)',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: t.text,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (_employees.isEmpty)
                      Text(
                        'No employees loaded.',
                        style: t.mono(size: 11, color: t.muted),
                      )
                    else
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final e in _employees)
                            Builder(
                              builder: (context) {
                                final email = (e['email'] ?? '')
                                    .toString()
                                    .trim()
                                    .toLowerCase();
                                if (email.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                final rawName =
                                    '${e['firstName'] ?? ''} ${e['lastName'] ?? ''}'
                                        .trim();
                                final label = _safePersonName(
                                  rawName,
                                  fallback: 'Employee',
                                );
                                return _buildToggleChip(
                                  t,
                                  label: label,
                                  selected: _preferredEmails.contains(email),
                                  onTap: () => setState(() {
                                    if (_preferredEmails.contains(email)) {
                                      _preferredEmails.remove(email);
                                    } else {
                                      _preferredEmails.add(email);
                                    }
                                  }),
                                );
                              },
                            ),
                        ],
                      ),
                    const SizedBox(height: 16),
                    TerminalActionButton(
                      label: 'Save Expectation',
                      icon: Icons.save_outlined,
                      isLoading: _saving,
                      background: t.lime,
                      foreground: terminalInkOn(t.lime),
                      onPressed: _saving ? null : _save,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleChip(
    TerminalThemeContext t, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? t.lime : t.card,
          border: Border.all(color: selected ? t.lime : t.line, width: 1.5),
        ),
        child: Text(
          label,
          style: t.mono(
            size: 10.5,
            weight: FontWeight.w800,
            color: selected ? terminalInkOn(t.lime) : t.text,
          ),
        ),
      ),
    );
  }
}

class _SupportItemPicker extends StatefulWidget {
  final List<Map<String, dynamic>> items;

  const _SupportItemPicker({required this.items});

  @override
  State<_SupportItemPicker> createState() => _SupportItemPickerState();
}

class _SupportItemPickerState extends State<_SupportItemPicker> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final filtered = widget.items
        .where((item) {
          if (_query.trim().isEmpty) return true;
          final hay =
              '${item['supportItemNumber'] ?? ''} ${item['supportItemName'] ?? ''}'
                  .toLowerCase();
          return hay.contains(_query.trim().toLowerCase());
        })
        .take(60)
        .toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.72,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: t.primaryContainer,
                  border: Border(
                    top: BorderSide(color: t.line, width: 2),
                    bottom: BorderSide(color: t.line, width: 1.5),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'NDIS SUPPORT ITEMS',
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w800,
                          color: t.onPrimaryContainer,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: t.onPrimaryContainer),
                      onPressed: () => Navigator.pop(context),
                      constraints: const BoxConstraints(),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: BauhausSearchBar(
                  controller: _searchController,
                  hintText: 'Search NDIS support items...',
                  onChanged: (v) => setState(() => _query = v),
                  onClear: () => setState(() {
                    _query = '';
                    _searchController.clear();
                  }),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return InkWell(
                      onTap: () => Navigator.pop(context, {
                        'itemNumber': item['supportItemNumber'],
                        'itemName': item['supportItemName'],
                        'unit': item['unit'] ?? 'H',
                        'supportCategoryNumber':
                            item['supportCategoryNumberPACE'],
                        'supportCategoryName': item['supportCategoryNamePACE'],
                        'price': item['price'],
                      }),
                      child: TerminalPanel(
                        color: t.card,
                        borderColor: t.line,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item['supportItemNumber'] ?? ''} · ${item['supportItemName'] ?? ''}',
                              style: t.display(
                                size: 13,
                                weight: FontWeight.w700,
                                color: t.text,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item['supportCategoryNumberPACE'] ?? ''} ${item['supportCategoryNamePACE'] ?? ''} · \$${item['price'] ?? ''}/${item['unit'] ?? 'H'}',
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w600,
                                color: t.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }
}

/// Admin: pick a client to manage their recurring service expectations.
class ServiceExpectationsPickerView extends ConsumerStatefulWidget {
  final String organizationId;

  const ServiceExpectationsPickerView({
    super.key,
    required this.organizationId,
  });

  @override
  ConsumerState<ServiceExpectationsPickerView> createState() =>
      _ServiceExpectationsPickerViewState();
}

class _ServiceExpectationsPickerViewState
    extends ConsumerState<ServiceExpectationsPickerView> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _clients = const [];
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
    try {
      final clients = await api.getClientsByOrganizationId(
        widget.organizationId,
      );
      if (!mounted) return;
      setState(() {
        _clients = clients;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load clients: $e';
      });
    }
  }

  String _name(Map<String, dynamic> c) {
    final full = '${c['clientFirstName'] ?? ''} ${c['clientLastName'] ?? ''}'
        .trim();
    return _safePersonName(full, fallback: 'Participant');
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final filtered = _query.trim().isEmpty
        ? _clients
        : _clients.where((c) {
            final hay = '${_name(c)} ${c['ndisNumber'] ?? ''}'.toLowerCase();
            return hay.contains(_query.trim().toLowerCase());
          }).toList();

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Service Expectations',
        subtitle: 'Select Participant',
        centerTitle: false,
      ),
      body: _loading
          ? const Center(child: BauhausLoadingState())
          : _error != null
          ? Center(
              child: BauhausErrorState(
                title: 'Unable to Load Participants',
                message: _error!,
                onRetry: _load,
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              children: [
                TerminalSectionBar(
                  title: 'Choose a Participant',
                  trailing:
                      '${filtered.length.toString().padLeft(2, '0')} TOTAL',
                ),
                const SizedBox(height: 10),
                BauhausSearchBar(
                  controller: _searchController,
                  hintText: 'Search participant name or NDIS no...',
                  onChanged: (v) => setState(() => _query = v),
                  onClear: () => setState(() {
                    _query = '';
                    _searchController.clear();
                  }),
                ),
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  const BauhausEmptyState(
                    title: 'No Participants Found',
                    subtitle: 'No participants match this search.',
                    icon: Icons.people_outline,
                  )
                else
                  for (final c in filtered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: () async {
                          final id = (c['_id'] ?? c['id'] ?? '').toString();
                          if (id.isEmpty) return;
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ClientServicePatternsView(
                                clientId: id,
                                clientName: _name(c),
                                clientEmail: c['clientEmail']?.toString() ?? '',
                              ),
                            ),
                          );
                        },
                        child: TerminalPanel(
                          color: t.card,
                          borderColor: t.line,
                          stripeColor: t.lime,
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              TerminalMonogramTile(
                                name: _name(c),
                                accent: t.lime,
                                size: 42,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _name(c),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.display(
                                        size: 15,
                                        weight: FontWeight.w800,
                                        color: t.text,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      (c['ndisNumber']
                                                  ?.toString()
                                                  .trim()
                                                  .isNotEmpty ==
                                              true)
                                          ? 'NDIS ${c['ndisNumber']}'
                                          : 'NDIS PARTICIPANT',
                                      style: t.mono(
                                        size: 10.5,
                                        weight: FontWeight.w600,
                                        color: t.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right_rounded, color: t.muted),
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
