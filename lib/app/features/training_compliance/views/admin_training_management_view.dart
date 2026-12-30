import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/training_compliance/models/training_module.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminTrainingManagementView extends ConsumerStatefulWidget {
  const AdminTrainingManagementView({super.key});

  @override
  ConsumerState<AdminTrainingManagementView> createState() =>
      _AdminTrainingManagementViewState();
}

class _AdminTrainingManagementViewState
    extends ConsumerState<AdminTrainingManagementView> {
  int _filterIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(trainingViewModelProvider.notifier).loadModules();
    });
  }

  List<TrainingModule> _filteredModules(List<TrainingModule> modules) {
    return switch (_filterIndex) {
      1 =>
        modules.where((m) => m.contentType.toLowerCase() == 'video').toList(),
      2 => modules.where((m) => m.contentType.toLowerCase() == 'text').toList(),
      3 => modules.where((m) => m.contentType.toLowerCase() == 'link').toList(),
      _ => modules,
    };
  }

  Color _typeAccent(TerminalThemeContext t, String contentType) {
    return switch (contentType.toLowerCase()) {
      'video' => t.lime,
      'text' => t.cobalt,
      'link' => t.orange,
      _ => t.muted,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;
          final state = ref.watch(trainingViewModelProvider);
          final modules = state.modules;
          final publishedCount = modules.where((m) => m.isPublished).length;
          final totalMinutes = modules.fold<int>(
            0,
            (sum, m) => sum + m.durationMinutes,
          );
          final filtered = _filteredModules(modules);

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: l10n.manageTrainingTitle,
              subtitle: 'NDIS // TRAINING',
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Center(
                    child: TerminalActionButton(
                      label: l10n.addModuleButton,
                      icon: Icons.add,
                      background: t.bg,
                      foreground: t.lime,
                      borderColor: t.line,
                      expand: false,
                      height: 34,
                      uppercase: false,
                      onPressed: () => _showAddModuleDialog(context),
                    ),
                  ),
                ),
              ],
            ),
            body: state.isLoading
                ? Center(child: CircularProgressIndicator(color: t.lime))
                : ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'MODULES',
                              value: '${modules.length}',
                              accent: t.lime,
                              valueColor: t.text,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'PUBLISHED',
                              value: '$publishedCount',
                              accent: t.cobalt,
                              valueColor: t.lime,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'TOTAL MIN',
                              value: '$totalMinutes',
                              accent: t.orange,
                              valueColor: t.text,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TerminalFilterBar(
                        labels: const ['ALL', 'VIDEO', 'TEXT', 'LINK'],
                        selectedIndex: _filterIndex,
                        onSelected: (index) =>
                            setState(() => _filterIndex = index),
                      ),
                      const SizedBox(height: 14),
                      if (filtered.isEmpty)
                        TerminalPanel(
                          borderWidth: 1.5,
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              l10n.noModulesFound,
                              style: t.mono(
                                size: 12,
                                weight: FontWeight.w600,
                                color: t.muted,
                              ),
                            ),
                          ),
                        )
                      else
                        for (var i = 0; i < filtered.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _buildModuleCard(context, t, l10n, filtered[i]),
                        ],
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _buildModuleCard(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    TrainingModule module,
  ) {
    final accent = _typeAccent(t, module.contentType);

    return TerminalPanel(
      borderWidth: 1.5,
      stripeColor: accent,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  module.title.toUpperCase(),
                  style: t.display(
                    size: 14.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(label: module.contentType, color: accent),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            module.description,
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(Icons.timer_outlined, size: 14, color: t.muted),
              const SizedBox(width: 5),
              Text(
                '${module.durationMinutes} minutes',
                style: t.mono(size: 11, weight: FontWeight.w700, color: t.text),
              ),
              const Spacer(),
              TerminalStatusChip(
                label: module.isPublished ? 'PUBLISHED' : 'DRAFT',
                color: module.isPublished ? t.lime : t.muted,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: l10n.editButton,
                  background: t.lime,
                  height: 36,
                  uppercase: false,
                  onPressed: () => _showEditModuleDialog(context, module),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalActionButton(
                  label: 'Progress',
                  outlined: true,
                  height: 36,
                  uppercase: false,
                  onPressed: () => _showProgressDialog(context, module),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalActionButton(
                  label: l10n.deleteButton,
                  background: t.error,
                  height: 36,
                  uppercase: false,
                  onPressed: () => _confirmDeleteModule(context, module),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddModuleDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => const AddTrainingModuleDialog(),
    );
  }

  void _showEditModuleDialog(BuildContext context, TrainingModule module) {
    showDialog(
      context: context,
      builder: (_) => EditTrainingModuleDialog(module: module),
    );
  }

  Future<void> _confirmDeleteModule(
    BuildContext context,
    TrainingModule module,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Theme(
        data: TerminalTheme.ambient(dialogContext),
        child: Builder(
          builder: (ctx) {
            final t = TerminalTheme.forContext(ctx);
            final l10n = AppLocalizations.of(ctx)!;
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(16),
              child: TerminalPanel(
                color: t.panel,
                borderColor: t.error,
                borderWidth: 2,
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 4, height: 18, color: t.error),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.deleteButton,
                            style: t.display(
                              size: 18,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.deleteThisTrainingModuleQuestion,
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w500,
                        color: t.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TerminalActionButton(
                            label: l10n.cancelButton,
                            outlined: true,
                            height: 40,
                            uppercase: false,
                            onPressed: () => Navigator.pop(ctx, false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TerminalActionButton(
                            label: l10n.deleteButton,
                            background: t.error,
                            height: 40,
                            uppercase: false,
                            onPressed: () => Navigator.pop(ctx, true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );

    if (shouldDelete == true && module.id != null) {
      await ref
          .read(trainingViewModelProvider.notifier)
          .deleteModule(module.id!);
    }
  }

  Future<void> _showProgressDialog(
    BuildContext context,
    TrainingModule module,
  ) async {
    if (module.id == null) return;
    final repo = ref.read(trainingComplianceRepositoryProvider);
    try {
      final response = await repo.getTrainingModuleProgress(module.id!);
      final data = response['data'] as List<dynamic>? ?? [];
      final summary = response['summary'] as Map<String, dynamic>? ?? {};

      if (!context.mounted) return;
      showDialog(
        context: context,
        builder: (dialogContext) => Theme(
          data: TerminalTheme.ambient(dialogContext),
          child: Builder(
            builder: (ctx) {
              final t = TerminalTheme.forContext(ctx);
              final l10n = AppLocalizations.of(ctx)!;
              final completed = (summary['completed'] ?? 0) as num;
              final total = (summary['total'] ?? data.length) as num;
              final ratio = total > 0 ? (completed / total).toDouble() : 0.0;

              return Dialog(
                backgroundColor: Colors.transparent,
                insetPadding: const EdgeInsets.all(16),
                child: TerminalPanel(
                  color: t.panel,
                  borderColor: t.lime,
                  borderWidth: 2,
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: 420,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(width: 4, height: 20, color: t.lime),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Training Progress',
                                style: t.display(
                                  size: 18,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TerminalPanel(
                          color: t.card,
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Completed: $completed / $total',
                                      style: t.mono(
                                        size: 11.5,
                                        weight: FontWeight.w700,
                                        color: t.text,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${(ratio * 100).round()}%',
                                    style: t.mono(
                                      size: 11.5,
                                      weight: FontWeight.w800,
                                      color: t.lime,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TerminalProgressBar(value: ratio, color: t.lime),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (data.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: Text(
                                'No progress yet.',
                                style: t.mono(
                                  size: 12,
                                  weight: FontWeight.w500,
                                  color: t.muted,
                                ),
                              ),
                            ),
                          )
                        else
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 280),
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: data.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final entry = Map<String, dynamic>.from(
                                  data[index] as Map,
                                );
                                final user =
                                    entry['user'] as Map<String, dynamic>?;
                                final rawName = user == null
                                    ? ''
                                    : '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'
                                          .trim();
                                final displayName = rawName.isEmpty
                                    ? 'Employee'
                                    : rawName;
                                final status =
                                    (entry['status'] ?? 'not_started')
                                        .toString();
                                final progress =
                                    (entry['progressPercentage'] ?? 0) as num;
                                final isDone =
                                    status.toLowerCase() == 'completed';
                                final accent = isDone
                                    ? t.lime
                                    : (progress > 0 ? t.orange : t.muted);

                                return TerminalPanel(
                                  color: t.card,
                                  padding: const EdgeInsets.all(10),
                                  child: Row(
                                    children: [
                                      TerminalMonogramTile(
                                        name: displayName,
                                        accent: accent,
                                        size: 36,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              displayName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: t.display(
                                                size: 13,
                                                weight: FontWeight.w700,
                                                color: t.text,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              status
                                                  .replaceAll('_', ' ')
                                                  .toUpperCase(),
                                              style: t.mono(
                                                size: 9.5,
                                                weight: FontWeight.w700,
                                                color: accent,
                                                letterSpacing: 0.6,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$progress%',
                                        style: t.mono(
                                          size: 12,
                                          weight: FontWeight.w800,
                                          color: accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        const SizedBox(height: 16),
                        TerminalActionButton(
                          label: l10n.cancelButton,
                          outlined: true,
                          height: 40,
                          uppercase: false,
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
}

class AddTrainingModuleDialog extends ConsumerStatefulWidget {
  const AddTrainingModuleDialog({super.key});

  @override
  ConsumerState<AddTrainingModuleDialog> createState() =>
      _AddTrainingModuleDialogState();
}

class EditTrainingModuleDialog extends ConsumerStatefulWidget {
  final TrainingModule module;

  const EditTrainingModuleDialog({super.key, required this.module});

  @override
  ConsumerState<EditTrainingModuleDialog> createState() =>
      _EditTrainingModuleDialogState();
}

class _EditTrainingModuleDialogState
    extends ConsumerState<EditTrainingModuleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final TextEditingController _durationController;
  late final TextEditingController _contentUrlController;
  late final TextEditingController _contentTextController;
  late String _contentType;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.module.title);
    _descController = TextEditingController(text: widget.module.description);
    _durationController = TextEditingController(
      text: widget.module.durationMinutes.toString(),
    );
    _contentUrlController = TextEditingController(
      text: widget.module.contentUrl ?? '',
    );
    _contentTextController = TextEditingController(
      text: widget.module.contentText ?? '',
    );
    _contentType = widget.module.contentType;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _durationController.dispose();
    _contentUrlController.dispose();
    _contentTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth > 560 ? 520.0 : screenWidth - 32;

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;
          final fieldTextStyle = t.mono(
            size: 12,
            weight: FontWeight.w600,
            color: t.text,
          );

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(16),
            child: TerminalPanel(
              color: t.panel,
              borderColor: t.lime,
              borderWidth: 2,
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: dialogWidth,
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(width: 4, height: 20, color: t.lime),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.editButton,
                                style: t.display(
                                  size: 18,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _titleController,
                          style: fieldTextStyle,
                          decoration: InputDecoration(
                            labelText: l10n.titleLabel,
                          ),
                          validator: (v) => v?.isEmpty == true
                              ? l10n.requiredValidation
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descController,
                          style: fieldTextStyle,
                          decoration: InputDecoration(
                            labelText: l10n.descriptionLabel,
                          ),
                          validator: (v) => v?.isEmpty == true
                              ? l10n.requiredValidation
                              : null,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _contentType,
                          decoration: InputDecoration(
                            labelText: l10n.contentTypeLabel,
                          ),
                          dropdownColor: t.panel,
                          iconEnabledColor: t.text,
                          style: fieldTextStyle,
                          items: ['Video', 'Text', 'Link']
                              .map(
                                (type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type, style: fieldTextStyle),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() => _contentType = v!),
                        ),
                        const SizedBox(height: 12),
                        if (_contentType == 'Video' || _contentType == 'Link')
                          TextFormField(
                            controller: _contentUrlController,
                            style: fieldTextStyle,
                            decoration: InputDecoration(
                              labelText: l10n.contentUrlLabel,
                            ),
                            validator: (v) => v?.isEmpty == true
                                ? l10n.requiredValidation
                                : null,
                          ),
                        if (_contentType == 'Text')
                          TextFormField(
                            controller: _contentTextController,
                            style: fieldTextStyle,
                            decoration: InputDecoration(
                              labelText: l10n.contentLabel(l10n.articleType),
                            ),
                            validator: (v) => v?.isEmpty == true
                                ? l10n.requiredValidation
                                : null,
                            maxLines: 4,
                          ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _durationController,
                          style: fieldTextStyle,
                          decoration: InputDecoration(
                            labelText: l10n.durationMinutesLabel,
                          ),
                          validator: (v) => v?.isEmpty == true
                              ? l10n.requiredValidation
                              : null,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TerminalActionButton(
                                label: l10n.cancelButton,
                                outlined: true,
                                height: 42,
                                uppercase: false,
                                onPressed: () => Navigator.pop(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TerminalActionButton(
                                label: l10n.saveProgressButton,
                                background: t.lime,
                                height: 42,
                                uppercase: false,
                                onPressed: () {
                                  if (_formKey.currentState!.validate()) {
                                    final data = {
                                      'title': _titleController.text,
                                      'description': _descController.text,
                                      'contentType': _contentType,
                                      'durationMinutes': int.parse(
                                        _durationController.text,
                                      ),
                                      if (_contentType == 'Video' ||
                                          _contentType == 'Link')
                                        'contentUrl':
                                            _contentUrlController.text,
                                      if (_contentType == 'Text')
                                        'contentText':
                                            _contentTextController.text,
                                    };
                                    ref
                                        .read(
                                          trainingViewModelProvider.notifier,
                                        )
                                        .updateModule(widget.module.id!, data);
                                    Navigator.pop(context);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AddTrainingModuleDialogState
    extends ConsumerState<AddTrainingModuleDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _durationController = TextEditingController();
  final _contentUrlController = TextEditingController();
  final _contentTextController = TextEditingController();
  String _contentType = 'Video';

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _durationController.dispose();
    _contentUrlController.dispose();
    _contentTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dialogWidth = screenWidth > 560 ? 520.0 : screenWidth - 32;

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;
          final fieldTextStyle = t.mono(
            size: 12,
            weight: FontWeight.w600,
            color: t.text,
          );

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(16),
            child: TerminalPanel(
              color: t.panel,
              borderColor: t.lime,
              borderWidth: 2,
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: dialogWidth,
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(width: 4, height: 20, color: t.lime),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.addModuleTitle,
                                style: t.display(
                                  size: 18,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _titleController,
                          style: fieldTextStyle,
                          decoration: InputDecoration(
                            labelText: l10n.titleLabel,
                          ),
                          validator: (v) => v?.isEmpty == true
                              ? l10n.requiredValidation
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descController,
                          style: fieldTextStyle,
                          decoration: InputDecoration(
                            labelText: l10n.descriptionLabel,
                          ),
                          validator: (v) => v?.isEmpty == true
                              ? l10n.requiredValidation
                              : null,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _contentType,
                          decoration: InputDecoration(
                            labelText: l10n.contentTypeLabel,
                          ),
                          dropdownColor: t.panel,
                          iconEnabledColor: t.text,
                          style: fieldTextStyle,
                          items: ['Video', 'Text', 'Link']
                              .map(
                                (type) => DropdownMenuItem(
                                  value: type,
                                  child: Text(type, style: fieldTextStyle),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() => _contentType = v!),
                        ),
                        const SizedBox(height: 12),
                        if (_contentType == 'Video' || _contentType == 'Link')
                          TextFormField(
                            controller: _contentUrlController,
                            style: fieldTextStyle,
                            decoration: InputDecoration(
                              labelText: l10n.contentUrlLabel,
                            ),
                            validator: (v) => v?.isEmpty == true
                                ? l10n.requiredValidation
                                : null,
                          ),
                        if (_contentType == 'Text')
                          TextFormField(
                            controller: _contentTextController,
                            style: fieldTextStyle,
                            decoration: InputDecoration(
                              labelText: l10n.contentLabel(l10n.articleType),
                            ),
                            validator: (v) => v?.isEmpty == true
                                ? l10n.requiredValidation
                                : null,
                            maxLines: 4,
                          ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _durationController,
                          style: fieldTextStyle,
                          decoration: InputDecoration(
                            labelText: l10n.durationMinutesLabel,
                          ),
                          validator: (v) => v?.isEmpty == true
                              ? l10n.requiredValidation
                              : null,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TerminalActionButton(
                                label: l10n.cancelButton,
                                outlined: true,
                                height: 42,
                                uppercase: false,
                                onPressed: () => Navigator.pop(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TerminalActionButton(
                                label: l10n.createButton,
                                background: t.lime,
                                height: 42,
                                uppercase: false,
                                onPressed: () {
                                  if (_formKey.currentState!.validate()) {
                                    final data = {
                                      'title': _titleController.text,
                                      'description': _descController.text,
                                      'contentType': _contentType,
                                      'durationMinutes': int.parse(
                                        _durationController.text,
                                      ),
                                      if (_contentType == 'Video' ||
                                          _contentType == 'Link')
                                        'contentUrl':
                                            _contentUrlController.text,
                                      if (_contentType == 'Text')
                                        'contentText':
                                            _contentTextController.text,
                                    };
                                    ref
                                        .read(
                                          trainingViewModelProvider.notifier,
                                        )
                                        .createModule(data);
                                    Navigator.pop(context);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
