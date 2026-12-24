import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_time_picker.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _fmtTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay _parseTime(String value) {
  final parts = value.split(':');
  final h = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 9;
  final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
  return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
}

String _isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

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
    final response = await api.getClientServicePatterns(
      clientId: widget.clientId,
    );
    if (!mounted) return;
    if (response['success'] != true || response['data'] is! List) {
      setState(() {
        _loading = false;
        _error =
            response['message']?.toString() ?? 'Could not load service expectations';
      });
      return;
    }
    setState(() {
      _patterns = (response['data'] as List)
          .whereType<Map>()
          .map((p) => Map<String, dynamic>.from(p))
          .toList();
      _loading = false;
    });
  }

  Future<void> _openEditor([Map<String, dynamic>? existing]) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => _PatternEditorSheet(
        clientId: widget.clientId,
        existing: existing,
      ),
    );
    if (saved == true && mounted) {
      await _load();
    }
  }

  Future<void> _delete(Map<String, dynamic> pattern) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove expectation?'),
        content: const Text(
          'Smart Scheduling will stop generating slots for this service.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('REMOVE'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final api = ref.read(app_providers.apiMethodProvider);
    final response = await api.deleteClientServicePattern(
      pattern['id'].toString(),
    );
    if (!mounted) return;
    if (response['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message']?.toString() ?? 'Could not remove expectation',
          ),
          backgroundColor: TerminalTheme.error,
        ),
      );
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'SERVICE EXPECTATIONS',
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
                  widget.clientName,
                  style: TerminalTheme.textTheme(context).headlineMedium,
                ),
                if (widget.clientEmail.isNotEmpty)
                  Text(
                    widget.clientEmail,
                    style: TerminalTheme.textTheme(context).bodyMedium,
                  ),
                const SizedBox(height: BauhausDesign.space3),
                Text(
                  'The recurring services this client expects. Smart Scheduling '
                  'turns active expectations into draft slots.',
                  style: TerminalTheme.textTheme(context).bodyMedium,
                ),
                const SizedBox(height: BauhausDesign.space4),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(color: TerminalTheme.error),
                  ),
                  const SizedBox(height: BauhausDesign.space3),
                ],
                if (_patterns.isEmpty && _error == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: BauhausDesign.space4),
                    child: Text(
                      'No service expectations yet. Add one, or sign a service '
                      'agreement / activate a SIL roster of care to create them.',
                      style: TerminalTheme.textTheme(context).bodyMedium,
                    ),
                  ),
                for (final p in _patterns) ...[
                  _patternCard(context, p),
                  const SizedBox(height: BauhausDesign.space3),
                ],
                const SizedBox(height: BauhausDesign.space3),
                BauhausActionButton(
                  text: 'ADD SERVICE EXPECTATION',
                  icon: Icons.add_rounded,
                  onPressed: () => _openEditor(),
                ),
                const SizedBox(height: BauhausDesign.space8),
              ],
            ),
    );
  }

  Widget _patternCard(BuildContext context, Map<String, dynamic> p) {
    final colorScheme = Theme.of(context).colorScheme;
    final source = p['source']?.toString() ?? 'manual';
    final editable = source == 'manual';
    final days = (p['days'] as List? ?? []).map((d) => d.toString()).join(', ');
    final item = p['ndisItem'] is Map
        ? Map<String, dynamic>.from(p['ndisItem'] as Map)
        : null;
    final itemLabel = item != null
        ? '${item['itemName'] ?? item['name'] ?? item['itemNumber'] ?? ''}'
        : 'No support item';
    final preferred = (p['preferredEmployeeEmails'] as List? ?? [])
        .map((e) => e.toString())
        .toList();
    final sourceColor = switch (source) {
      'agreement' => TerminalTheme.info,
      'sil_roc' => TerminalTheme.secondary,
      _ => TerminalTheme.primary,
    };
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${p['label']?.toString().isNotEmpty == true ? p['label'] : itemLabel}',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: sourceColor,
                  border: Border.all(color: colorScheme.outline, width: 1),
                ),
                child: Text(
                  source == 'sil_roc'
                      ? 'SIL ROC'
                      : source.toUpperCase(),
                  style: GoogleFonts.inter(
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    color: BauhausDesign.readableOnColor(sourceColor),
                  ),
                ),
              ),
              if (editable) ...[
                IconButton(
                  tooltip: 'Edit',
                  icon: Icon(Icons.edit_outlined, size: 18, color: colorScheme.onSurface),
                  onPressed: () => _openEditor(p),
                ),
                IconButton(
                  tooltip: 'Remove',
                  icon: Icon(Icons.delete_outline, size: 18, color: TerminalTheme.error),
                  onPressed: () => _delete(p),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            itemLabel,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${p['startTime']} – ${p['endTime']} · $days · ${p['frequency'] == 'fortnightly' ? 'Fortnightly' : 'Weekly'}'
            '${(p['breakMinutes'] ?? 0) > 0 ? ' · ${p['breakMinutes']}m break' : ''}'
            '${p['highIntensity'] == true ? ' · High intensity' : ''}',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          if (preferred.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              'Preferred: ${preferred.join(', ')}',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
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
  final Set<String> _days = {};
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
      _breakController.text = ((e['breakMinutes'] as num?)?.toInt() ?? 0).toString();
      for (final d in (e['days'] as List? ?? [])) {
        if (_days.contains(d)) continue;
        final match = _days.firstWhere(
          (x) => x.toLowerCase() == d.toString().toLowerCase(),
          orElse: () => '',
        );
        if (match.isNotEmpty) _days.add(match);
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
      for (final p in (e['preferredEmployeeEmails'] as List? ?? [])) {
        _preferredEmails.add(p.toString());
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
        _employees = (employees['employees'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loadingOptions = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingOptions = false;
      });
    }
  }

  Future<void> _pickSupportItem() async {
    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => _SupportItemPicker(items: _supportItems),
    );
    if (picked != null) setState(() => _ndisItem = picked);
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_days.isEmpty) {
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
      'days': _days.toList(),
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
    final colorScheme = Theme.of(context).colorScheme;
    final employees = _employees;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: BauhausDesign.space4,
          right: BauhausDesign.space4,
          top: BauhausDesign.space4,
          bottom: MediaQuery.of(context).viewInsets.bottom + BauhausDesign.space4,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                widget.existing == null
                    ? 'Add service expectation'
                    : 'Edit service expectation',
                style: TerminalTheme.textTheme(context).headlineMedium,
              ),
              const SizedBox(height: BauhausDesign.space3),
              if (_error != null) ...[
                Text(_error!, style: TextStyle(color: TerminalTheme.error)),
                const SizedBox(height: BauhausDesign.space2),
              ],
              BauhausTextField(
                controller: _labelController,
                label: 'Label (optional)',
                hintText: 'e.g. Morning self-care',
              ),
              const SizedBox(height: BauhausDesign.space3),
              Text(
                'NDIS SUPPORT ITEM',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              OutlinedButton.icon(
                onPressed: _loadingOptions ? null : _pickSupportItem,
                icon: const Icon(Icons.search_rounded, size: 18),
                label: Text(
                  _ndisItem == null
                      ? 'Select NDIS item'
                      : '${_ndisItem!['itemName'] ?? _ndisItem!['name'] ?? ''} (${_ndisItem!['itemNumber'] ?? _ndisItem!['supportItemNumber'] ?? ''})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: BauhausDesign.space3),
              Text(
                'DAYS',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final d in _days)
                    BauhausChip(
                      label: d,
                      isSelected: _days.contains(d),
                      onTap: () => setState(() {
                        if (_days.contains(d)) {
                          _days.remove(d);
                        } else {
                          _days.add(d);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space3),
              Row(
                children: [
                  Expanded(
                    child: BauhausActionButton(
                      text: 'START ${_fmtTime(_start)}',
                      icon: Icons.schedule_outlined,
                      isOutlined: true,
                      isSmall: true,
                      onPressed: () async {
                        final t = await showBauhausTimePicker(
                          context: context,
                          initialTime: _start,
                        );
                        if (t != null) setState(() => _start = t);
                      },
                    ),
                  ),
                  const SizedBox(width: BauhausDesign.space2),
                  Expanded(
                    child: BauhausActionButton(
                      text: 'END ${_fmtTime(_end)}',
                      icon: Icons.schedule_outlined,
                      isOutlined: true,
                      isSmall: true,
                      onPressed: () async {
                        final t = await showBauhausTimePicker(
                          context: context,
                          initialTime: _end,
                        );
                        if (t != null) setState(() => _end = t);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space3),
              BauhausTextField(
                controller: _breakController,
                label: 'Unpaid break (minutes)',
                hintText: '0',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'High intensity support',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  BauhausSwitch(
                    value: _highIntensity,
                    onChanged: (v) => setState(() => _highIntensity = v),
                    semanticLabel: 'High intensity support',
                  ),
                ],
              ),
              Text(
                'FREQUENCY',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                children: [
                  BauhausChip(
                    label: 'Weekly',
                    isSelected: _frequency == 'weekly',
                    onTap: () => setState(() => _frequency = 'weekly'),
                  ),
                  BauhausChip(
                    label: 'Fortnightly',
                    isSelected: _frequency == 'fortnightly',
                    onTap: () => setState(() => _frequency = 'fortnightly'),
                  ),
                ],
              ),
              const SizedBox(height: BauhausDesign.space3),
              Text(
                'PREFERRED EMPLOYEES (OPTIONAL)',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              if (employees.isEmpty)
                Text(
                  'No employees loaded.',
                  style: TerminalTheme.textTheme(context).bodyMedium,
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final e in employees)
                      Builder(
                        builder: (context) {
                          final email =
                              (e['email'] ?? '').toString().toLowerCase();
                          final name =
                              '${e['firstName'] ?? ''} ${e['lastName'] ?? ''}'
                                  .trim();
                          if (email.isEmpty) return const SizedBox.shrink();
                          return BauhausChip(
                            label: name.isNotEmpty ? name : email,
                            isSelected: _preferredEmails.contains(email),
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
              const SizedBox(height: BauhausDesign.space4),
              BauhausActionButton(
                text: 'SAVE EXPECTATION',
                icon: Icons.save_rounded,
                isLoading: _saving,
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: BauhausDesign.space4),
            ],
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
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final filtered = widget.items.where((item) {
      if (_query.trim().isEmpty) return true;
      final hay =
          '${item['supportItemNumber'] ?? ''} ${item['supportItemName'] ?? ''}'
              .toLowerCase();
      return hay.contains(_query.trim().toLowerCase());
    }).take(60).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: BauhausDesign.space4,
          right: BauhausDesign.space4,
          top: BauhausDesign.space4,
          bottom: MediaQuery.of(context).viewInsets.bottom + BauhausDesign.space4,
        ),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            children: [
              TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Search NDIS support items',
                  prefixIcon: Icon(Icons.search_rounded),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: BauhausDesign.space3),
              Expanded(
                child: ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => Divider(
                    color: colorScheme.outline,
                    height: 1,
                  ),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return ListTile(
                      title: Text(
                        '${item['supportItemNumber'] ?? ''} · ${item['supportItemName'] ?? ''}',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      subtitle: Text(
                        '${item['supportCategoryNumberPACE'] ?? ''} ${item['supportCategoryNamePACE'] ?? ''} · \$${item['price'] ?? ''}/${item['unit'] ?? 'H'}',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () => Navigator.pop(context, {
                        'itemNumber': item['supportItemNumber'],
                        'itemName': item['supportItemName'],
                        'unit': item['unit'] ?? 'H',
                        'supportCategoryNumber':
                            item['supportCategoryNumberPACE'],
                        'supportCategoryName': item['supportCategoryNamePACE'],
                        'price': item['price'],
                      }),
                    );
                  },
                ),
              ),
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

  const ServiceExpectationsPickerView({super.key, required this.organizationId});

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
    final name =
        '${c['clientFirstName'] ?? ''} ${c['clientLastName'] ?? ''}'.trim();
    return name.isNotEmpty ? name : (c['clientEmail']?.toString() ?? 'Client');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final filtered = _query.trim().isEmpty
        ? _clients
        : _clients.where((c) {
            final hay = '${_name(c)} ${c['clientEmail'] ?? ''}'.toLowerCase();
            return hay.contains(_query.trim().toLowerCase());
          }).toList();
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'SERVICE EXPECTATIONS',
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
                  'Choose a client',
                  style: TerminalTheme.textTheme(context).headlineMedium,
                ),
                const SizedBox(height: BauhausDesign.space2),
                Text(
                  'Manage the recurring services each client expects to be scheduled.',
                  style: TerminalTheme.textTheme(context).bodyMedium,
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
                    'No clients match this search.',
                    style: TerminalTheme.textTheme(context).bodyMedium,
                  )
                else
                  for (final c in filtered)
                    Padding(
                      padding: const EdgeInsets.only(bottom: BauhausDesign.space3),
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
                                      _name(c),
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                    Text(
                                      c['clientEmail']?.toString() ?? '',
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
