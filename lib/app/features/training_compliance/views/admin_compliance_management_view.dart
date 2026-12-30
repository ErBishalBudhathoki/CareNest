import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/training_compliance/models/compliance_checklist.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminComplianceManagementView extends ConsumerStatefulWidget {
  const AdminComplianceManagementView({super.key});

  @override
  ConsumerState<AdminComplianceManagementView> createState() =>
      _AdminComplianceManagementViewState();
}

class _AdminComplianceManagementViewState
    extends ConsumerState<AdminComplianceManagementView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(complianceViewModelProvider.notifier).loadChecklists();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;
          final state = ref.watch(complianceViewModelProvider);
          final checklists = state.checklists;
          final totalItems = checklists.fold<int>(
            0,
            (sum, c) => sum + c.items.length,
          );
          final requiredItems = checklists.fold<int>(
            0,
            (sum, c) => sum + c.items.where((item) => item.isRequired).length,
          );

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: l10n.manageChecklistsTitle,
              subtitle: 'NDIS // COMPLIANCE',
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
                              label: 'LISTS',
                              value: '${checklists.length}',
                              accent: t.lime,
                              valueColor: t.lime,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'ITEMS',
                              value: '$totalItems',
                              accent: t.cobalt,
                              valueColor: t.text,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'REQUIRED',
                              value: '$requiredItems',
                              accent: t.orange,
                              valueColor: requiredItems > 0 ? t.orange : t.text,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TerminalSectionBar(
                        title: 'COMPLIANCE DOMAINS',
                        trailing: '${checklists.length} MODULES',
                      ),
                      const SizedBox(height: 12),
                      if (checklists.isEmpty)
                        TerminalPanel(
                          borderWidth: 1.5,
                          padding: const EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              l10n.noChecklistsFound,
                              style: t.mono(
                                size: 12,
                                weight: FontWeight.w600,
                                color: t.muted,
                              ),
                            ),
                          ),
                        )
                      else
                        for (var i = 0; i < checklists.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _buildChecklistCard(context, t, l10n, checklists[i]),
                        ],
                    ],
                  ),
            bottomNavigationBar: TerminalBottomActionBar(
              child: TerminalActionButton(
                label: l10n.addChecklistButton,
                icon: Icons.add,
                uppercase: false,
                onPressed: () => _showAddChecklistDialog(context),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildChecklistCard(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    ComplianceChecklist list,
  ) {
    final total = list.items.length;
    final requiredCount = list.items.where((item) => item.isRequired).length;
    final ratio = total > 0 ? requiredCount / total : 0.0;
    final stripeColor = requiredCount > 0 ? t.lime : t.cobalt;

    return TerminalPanel(
      borderWidth: 1.5,
      stripeColor: stripeColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  list.title,
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(label: '$total ITEMS', color: stripeColor),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            list.description,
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
              Expanded(
                child: Text(
                  '$requiredCount / $total REQUIRED',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: t.text,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: stripeColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TerminalProgressBar(value: ratio, color: stripeColor, height: 6),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: l10n.editButton,
                  background: t.lime,
                  height: 38,
                  uppercase: false,
                  onPressed: () => _showEditChecklistDialog(context, list),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TerminalActionButton(
                  label: l10n.deleteButton,
                  background: t.error,
                  height: 38,
                  uppercase: false,
                  onPressed: () => _confirmDelete(context, list),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAddChecklistDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => const AddChecklistDialog());
  }

  void _showEditChecklistDialog(
    BuildContext context,
    ComplianceChecklist checklist,
  ) {
    showDialog(
      context: context,
      builder: (_) => EditChecklistDialog(checklist: checklist),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ComplianceChecklist checklist,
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
                      l10n.deleteThisChecklistQuestion,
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

    if (shouldDelete == true && checklist.id != null) {
      await ref
          .read(complianceViewModelProvider.notifier)
          .deleteChecklist(checklist.id!);
    }
  }
}

class AddChecklistDialog extends ConsumerStatefulWidget {
  const AddChecklistDialog({super.key});

  @override
  ConsumerState<AddChecklistDialog> createState() => _AddChecklistDialogState();
}

class _AddChecklistDialogState extends ConsumerState<AddChecklistDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final List<TextEditingController> _itemControllers = [
    TextEditingController(),
  ];

  void _addItem() {
    setState(() {
      _itemControllers.add(TextEditingController());
    });
  }

  void _removeItem(int index) {
    setState(() {
      final removed = _itemControllers.removeAt(index);
      removed.dispose();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    for (final c in _itemControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(16),
            child: TerminalPanel(
              color: t.panel,
              borderColor: t.lime,
              borderWidth: 2,
              padding: const EdgeInsets.all(16),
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
                              l10n.addChecklistTitle,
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
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w600,
                          color: t.text,
                        ),
                        decoration: InputDecoration(labelText: l10n.titleLabel),
                        validator: (v) =>
                            v?.isEmpty == true ? l10n.requiredValidation : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descController,
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w600,
                          color: t.text,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.descriptionLabel,
                        ),
                        validator: (v) =>
                            v?.isEmpty == true ? l10n.requiredValidation : null,
                      ),
                      const SizedBox(height: 16),
                      TerminalSectionBar(
                        title: l10n.itemsLabel,
                        trailing: '${_itemControllers.length}',
                      ),
                      const SizedBox(height: 10),
                      ..._itemControllers.asMap().entries.map((entry) {
                        final index = entry.key;
                        final controller = entry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: controller,
                                  style: t.mono(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    color: t.text,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: l10n.itemNumberLabel(index + 1),
                                  ),
                                  validator: (v) => v?.isEmpty == true
                                      ? l10n.requiredValidation
                                      : null,
                                ),
                              ),
                              if (_itemControllers.length > 1) ...[
                                const SizedBox(width: 6),
                                InkWell(
                                  onTap: () => _removeItem(index),
                                  child: Container(
                                    width: 42,
                                    height: 46,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: t.card,
                                      border: Border.all(color: t.error),
                                    ),
                                    child: Icon(
                                      Icons.delete_outline,
                                      color: t.error,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                      TerminalActionButton(
                        label: l10n.addItemButton,
                        icon: Icons.add,
                        outlined: true,
                        height: 38,
                        uppercase: false,
                        onPressed: _addItem,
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
                                    'items': _itemControllers
                                        .map(
                                          (c) => {
                                            'text': c.text,
                                            'isRequired': true,
                                          },
                                        )
                                        .toList(),
                                  };
                                  ref
                                      .read(
                                        complianceViewModelProvider.notifier,
                                      )
                                      .createChecklist(data);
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
          );
        },
      ),
    );
  }
}

class EditChecklistDialog extends ConsumerStatefulWidget {
  final ComplianceChecklist checklist;

  const EditChecklistDialog({super.key, required this.checklist});

  @override
  ConsumerState<EditChecklistDialog> createState() =>
      _EditChecklistDialogState();
}

class _EditChecklistDialogState extends ConsumerState<EditChecklistDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final List<TextEditingController> _itemControllers;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.checklist.title);
    _descController = TextEditingController(text: widget.checklist.description);
    _itemControllers = widget.checklist.items
        .map((item) => TextEditingController(text: item.text))
        .toList();
    if (_itemControllers.isEmpty) {
      _itemControllers.add(TextEditingController());
    }
  }

  void _addItem() {
    setState(() {
      _itemControllers.add(TextEditingController());
    });
  }

  void _removeItem(int index) {
    setState(() {
      final removed = _itemControllers.removeAt(index);
      removed.dispose();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    for (final c in _itemControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(16),
            child: TerminalPanel(
              color: t.panel,
              borderColor: t.lime,
              borderWidth: 2,
              padding: const EdgeInsets.all(16),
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
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w600,
                          color: t.text,
                        ),
                        decoration: InputDecoration(labelText: l10n.titleLabel),
                        validator: (v) =>
                            v?.isEmpty == true ? l10n.requiredValidation : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descController,
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w600,
                          color: t.text,
                        ),
                        decoration: InputDecoration(
                          labelText: l10n.descriptionLabel,
                        ),
                        validator: (v) =>
                            v?.isEmpty == true ? l10n.requiredValidation : null,
                      ),
                      const SizedBox(height: 16),
                      TerminalSectionBar(
                        title: l10n.itemsLabel,
                        trailing: '${_itemControllers.length}',
                      ),
                      const SizedBox(height: 10),
                      ..._itemControllers.asMap().entries.map((entry) {
                        final index = entry.key;
                        final controller = entry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: controller,
                                  style: t.mono(
                                    size: 12,
                                    weight: FontWeight.w600,
                                    color: t.text,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: l10n.itemNumberLabel(index + 1),
                                  ),
                                  validator: (v) => v?.isEmpty == true
                                      ? l10n.requiredValidation
                                      : null,
                                ),
                              ),
                              if (_itemControllers.length > 1) ...[
                                const SizedBox(width: 6),
                                InkWell(
                                  onTap: () => _removeItem(index),
                                  child: Container(
                                    width: 42,
                                    height: 46,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: t.card,
                                      border: Border.all(color: t.error),
                                    ),
                                    child: Icon(
                                      Icons.delete_outline,
                                      color: t.error,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                      TerminalActionButton(
                        label: l10n.addItemButton,
                        icon: Icons.add,
                        outlined: true,
                        height: 38,
                        uppercase: false,
                        onPressed: _addItem,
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
                                    'items': _itemControllers
                                        .map(
                                          (c) => {
                                            'text': c.text,
                                            'isRequired': true,
                                          },
                                        )
                                        .toList(),
                                  };
                                  ref
                                      .read(
                                        complianceViewModelProvider.notifier,
                                      )
                                      .updateChecklist(
                                        widget.checklist.id!,
                                        data,
                                      );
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
          );
        },
      ),
    );
  }
}
