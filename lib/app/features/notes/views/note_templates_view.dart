import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/notes/viewmodels/note_templates_viewmodel.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Admin UI to manage organisation progress-note templates (Phase 2).
///
/// Lets an admin define the typed sections that support workers complete in
/// the shift-notes screen, so structured notes are usable end-to-end.
class NoteTemplatesView extends StatelessWidget {
  const NoteTemplatesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _NoteTemplatesViewBody(),
    );
  }
}

class _NoteTemplatesViewBody extends ConsumerStatefulWidget {
  const _NoteTemplatesViewBody();

  @override
  ConsumerState<_NoteTemplatesViewBody> createState() =>
      _NoteTemplatesViewBodyState();
}

class _NoteTemplatesViewBodyState
    extends ConsumerState<_NoteTemplatesViewBody> {
  static const _sectionTypes = [
    'text',
    'longText',
    'select',
    'checkbox',
    'number',
    'voice',
  ];

  final TextEditingController _searchController = TextEditingController();
  int _filterIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(noteTemplatesViewModelProvider.notifier).load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filteredTemplates(
    List<Map<String, dynamic>> all,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    return all.where((template) {
      final active = template['active'] != false;
      if (_filterIndex == 1 && !active) return false;
      if (_filterIndex == 2 && active) return false;
      if (query.isEmpty) return true;
      final name = (template['name'] ?? '').toString().toLowerCase();
      final desc = (template['description'] ?? '').toString().toLowerCase();
      return name.contains(query) || desc.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(noteTemplatesViewModelProvider);
    final filtered = _filteredTemplates(state.templates);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.noteTemplates,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Tooltip(
                message: l10n.templateLabel,
                child: InkWell(
                  onTap: () => _openEditor(null),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: t.onPrimary, width: 1.5),
                    ),
                    child: Text(
                      '+ NEW',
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
      body: state.isLoading && state.templates.isEmpty
          ? Center(child: CircularProgressIndicator(color: t.lime))
          : state.templates.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: TerminalPanel(
                  stripeColor: t.lime,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.description_outlined, color: t.lime, size: 36),
                      const SizedBox(height: 12),
                      Text(
                        'No note templates yet.\nTap + to create one.',
                        textAlign: TextAlign.center,
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w600,
                          color: t.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TerminalActionButton(
                        label: l10n.templateLabel,
                        icon: Icons.add,
                        expand: false,
                        height: 40,
                        onPressed: () => _openEditor(null),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: () =>
                  ref.read(noteTemplatesViewModelProvider.notifier).load(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w600,
                      color: t.text,
                    ),
                    decoration: InputDecoration(
                      prefixIcon: Icon(Icons.search, color: t.muted, size: 18),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              icon: Icon(Icons.close, color: t.muted, size: 16),
                              onPressed: () =>
                                  setState(() => _searchController.clear()),
                            ),
                      hintText: 'SEARCH TEMPLATES...',
                      filled: true,
                      fillColor: t.panel,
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
                  const SizedBox(height: 12),
                  TerminalFilterBar(
                    labels: const ['ALL', 'ACTIVE', 'INACTIVE'],
                    selectedIndex: _filterIndex,
                    onSelected: (index) => setState(() => _filterIndex = index),
                  ),
                  const SizedBox(height: 16),
                  TerminalSectionBar(
                    title: 'AVAILABLE TEMPLATES',
                    trailing:
                        '${filtered.length.toString().padLeft(2, '0')} READY',
                    accent: t.lime,
                  ),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    TerminalPanel(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          'No matching templates.',
                          style: t.mono(
                            size: 12,
                            weight: FontWeight.w600,
                            color: t.muted,
                          ),
                        ),
                      ),
                    )
                  else
                    for (var index = 0; index < filtered.length; index++) ...[
                      if (index > 0) const SizedBox(height: 12),
                      _buildTemplateCard(t, filtered[index], index),
                    ],
                ],
              ),
            ),
    );
  }

  Widget _buildTemplateCard(
    TerminalThemeContext t,
    Map<String, dynamic> template,
    int index,
  ) {
    final sections = (template['sections'] as List?)?.length ?? 0;
    final active = template['active'] != false;
    final name = template['name']?.toString() ?? 'Template';
    final description = template['description']?.toString().trim() ?? '';
    final accent = active ? (index.isEven ? t.lime : t.cobalt) : t.muted;

    return InkWell(
      onTap: () => _openEditor(template),
      child: TerminalPanel(
        stripeColor: accent,
        borderColor: t.line,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    name.toUpperCase(),
                    style: t.display(
                      size: 15,
                      weight: FontWeight.w800,
                      color: active ? t.text : t.muted,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TerminalStatusChip(
                  label: active ? 'ACTIVE' : 'INACTIVE',
                  color: accent,
                ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Divider(color: t.line, height: 1, thickness: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${sections.toString().padLeft(2, '0')} ${sections == 1 ? 'FIELD' : 'FIELDS'}',
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                if (active) ...[
                  Tooltip(
                    message: 'Deactivate',
                    child: InkWell(
                      onTap: () =>
                          _confirmDeactivate(template['id']?.toString() ?? ''),
                      child: Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border.all(color: t.line, width: 1.5),
                        ),
                        child: Icon(
                          Icons.delete_outline,
                          size: 17,
                          color: t.muted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                TerminalActionButton(
                  label: 'EDIT',
                  icon: Icons.arrow_forward,
                  expand: false,
                  height: 34,
                  background: t.lime,
                  onPressed: () => _openEditor(template),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEditor(Map<String, dynamic>? template) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => Theme(
        data: TerminalTheme.ambient(context),
        child: _TemplateEditorDialog(
          template: template,
          sectionTypes: _sectionTypes,
        ),
      ),
    );
    if (body == null || !mounted) return;

    final notifier = ref.read(noteTemplatesViewModelProvider.notifier);
    final id = template?['id']?.toString();
    final ok = id == null || id.isEmpty
        ? await notifier.create(body)
        : await notifier.update(id, body);

    if (mounted) {
      final t = TerminalTheme.forContext(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ok ? t.lime : t.error,
          content: Text(
            ok ? 'Template saved.' : 'Failed to save template.',
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(ok ? t.lime : t.error),
            ),
          ),
        ),
      );
    }
  }

  Future<void> _confirmDeactivate(String id) async {
    if (id.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final t = TerminalTheme.forContext(dialogContext);
        return AlertDialog(
          backgroundColor: t.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.error, width: 1.5),
          ),
          title: Text(
            l10n.deactivateTemplateQuestion.toUpperCase(),
            style: t.display(size: 16, weight: FontWeight.w800, color: t.text),
          ),
          content: Text(
            'It will no longer appear in the shift-notes picker. Existing notes are kept.',
            style: t.mono(
              size: 12,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.4,
            ),
          ),
          actions: [
            TerminalActionButton(
              label: l10n.cancel,
              outlined: true,
              expand: false,
              height: 38,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            TerminalActionButton(
              label: l10n.deactivate,
              background: t.error,
              borderColor: t.error,
              expand: false,
              height: 38,
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    await ref.read(noteTemplatesViewModelProvider.notifier).deactivate(id);
  }
}

class _TemplateEditorDialog extends StatefulWidget {
  const _TemplateEditorDialog({
    required this.template,
    required this.sectionTypes,
  });

  final Map<String, dynamic>? template;
  final List<String> sectionTypes;

  @override
  State<_TemplateEditorDialog> createState() => _TemplateEditorDialogState();
}

class _TemplateEditorDialogState extends State<_TemplateEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final List<Map<String, dynamic>> _sections;

  @override
  void initState() {
    super.initState();
    final template = widget.template;
    _nameController = TextEditingController(
      text: template?['name']?.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: template?['description']?.toString() ?? '',
    );
    _sections = ((template?['sections'] as List?) ?? const [])
        .whereType<Map>()
        .map(
          (e) => <String, dynamic>{
            'key': e['key']?.toString() ?? '',
            'label': e['label']?.toString() ?? '',
            'type': e['type']?.toString() ?? 'text',
            'required': e['required'] == true,
            'options': ((e['options'] as List?) ?? const [])
                .map((o) => o.toString())
                .join(', '),
            'helpText': e['helpText']?.toString() ?? '',
          },
        )
        .toList();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _addSection() {
    setState(() {
      _sections.add(<String, dynamic>{
        'key': '',
        'label': '',
        'type': 'text',
        'required': false,
        'options': '',
        'helpText': '',
      });
    });
  }

  void _submit() {
    if (_nameController.text.trim().isEmpty) {
      final t = TerminalTheme.forContext(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: t.error,
          content: Text(
            AppLocalizations.of(context)!.templateNameRequired,
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
        ),
      );
      return;
    }
    final sections = <Map<String, dynamic>>[];
    for (var i = 0; i < _sections.length; i++) {
      final s = _sections[i];
      final key = (s['key'] as String).trim();
      final label = (s['label'] as String).trim();
      if (key.isEmpty || label.isEmpty) continue;
      sections.add({
        'key': key,
        'label': label,
        'type': s['type'],
        'required': s['required'],
        'options': (s['options'] as String)
            .split(',')
            .map((o) => o.trim())
            .where((o) => o.isNotEmpty)
            .toList(),
        'helpText': s['helpText'],
        'order': i + 1,
      });
    }
    Navigator.of(context).pop({
      'name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'sections': sections,
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      backgroundColor: t.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: t.lime, width: 1.5),
      ),
      title: Text(
        (widget.template == null ? 'New template' : 'Edit template')
            .toUpperCase(),
        style: t.display(size: 17, weight: FontWeight.w800, color: t.text),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameController,
                style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
                decoration: InputDecoration(
                  labelText: 'Name',
                  filled: true,
                  fillColor: t.bg,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descriptionController,
                style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
                decoration: InputDecoration(
                  labelText: 'Description',
                  filled: true,
                  fillColor: t.bg,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TerminalSectionBar(
                      title: 'Sections',
                      accent: t.lime,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TerminalActionButton(
                    label: l10n.addSection,
                    icon: Icons.add,
                    outlined: true,
                    expand: false,
                    height: 34,
                    onPressed: _addSection,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _sections.length; i++) _buildSection(t, i),
            ],
          ),
        ),
      ),
      actions: [
        TerminalActionButton(
          label: l10n.cancel,
          outlined: true,
          expand: false,
          height: 38,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TerminalActionButton(
          label: l10n.save,
          expand: false,
          height: 38,
          onPressed: _submit,
        ),
      ],
    );
  }

  Widget _buildSection(TerminalThemeContext t, int index) {
    final section = _sections[index];
    final type = section['type'] as String;
    return TerminalPanel(
      key: ObjectKey(section),
      color: t.card,
      borderColor: t.line,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: section['label'] as String,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Label',
                    isDense: true,
                    filled: true,
                    fillColor: t.bg,
                  ),
                  onChanged: (v) => section['label'] = v,
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Remove',
                child: InkWell(
                  onTap: () => setState(() => _sections.removeAt(index)),
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: t.line, width: 1),
                    ),
                    child: Icon(
                      Icons.remove_circle_outline,
                      size: 18,
                      color: t.error,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: section['key'] as String,
            style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
            decoration: InputDecoration(
              labelText: 'Key (unique id, e.g. summary)',
              isDense: true,
              filled: true,
              fillColor: t.bg,
            ),
            onChanged: (v) => section['key'] = v,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: widget.sectionTypes.contains(type) ? type : 'text',
            dropdownColor: t.panel,
            style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
            decoration: InputDecoration(
              labelText: 'Type',
              isDense: true,
              filled: true,
              fillColor: t.bg,
            ),
            items: widget.sectionTypes
                .map(
                  (typeName) =>
                      DropdownMenuItem(value: typeName, child: Text(typeName)),
                )
                .toList(),
            onChanged: (v) => setState(() => section['type'] = v ?? 'text'),
          ),
          if (type == 'select') ...[
            const SizedBox(height: 8),
            TextFormField(
              initialValue: section['options'] as String,
              style: t.mono(size: 12, weight: FontWeight.w600, color: t.text),
              decoration: InputDecoration(
                labelText: 'Options (comma-separated)',
                isDense: true,
                filled: true,
                fillColor: t.bg,
              ),
              onChanged: (v) => section['options'] = v,
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppLocalizations.of(context)!.requiredLabel,
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ),
              BauhausSwitch(
                value: section['required'] == true,
                onChanged: (v) => setState(() => section['required'] = v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
