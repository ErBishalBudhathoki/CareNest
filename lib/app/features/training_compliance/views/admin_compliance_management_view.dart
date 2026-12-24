import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/features/training_compliance/models/compliance_checklist.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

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
    final state = ref.watch(complianceViewModelProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          AppLocalizations.of(context)!.manageChecklistsTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onSecondary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddChecklistDialog(context),
        backgroundColor: TerminalTheme.primary,
        label: Text(
          AppLocalizations.of(context)!.addChecklistButton,
          style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
        icon: Icon(Icons.add, color: Theme.of(context).colorScheme.onPrimary),
      ),
      body: state.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: TerminalTheme.primary),
            )
          : state.checklists.isEmpty
          ? Center(
              child: Text(
                AppLocalizations.of(context)!.noChecklistsFound,
                style: TerminalTheme.textTheme(context).bodyLarge,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              itemCount: state.checklists.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: BauhausDesign.space3),
              itemBuilder: (context, index) {
                final list = state.checklists[index];
                return _buildChecklistCard(context, list);
              },
            ),
    );
  }

  Widget _buildChecklistCard(BuildContext context, ComplianceChecklist list) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BauhausDesign.cardDecorationFor(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            list.title,
            style: TerminalTheme.textTheme(context).headlineSmall,
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            list.description,
            style: TerminalTheme.textTheme(context).bodyMedium,
          ),
          const SizedBox(height: BauhausDesign.space3),
          Text(
            '${list.items.length} items',
            style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            children: [
              Expanded(
                child: BauhausButton(
                  text: AppLocalizations.of(context)!.editButton,
                  backgroundColor: TerminalTheme.primary,
                  onPressed: () => _showEditChecklistDialog(context, list),
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Expanded(
                child: BauhausButton(
                  text: AppLocalizations.of(context)!.deleteButton,
                  backgroundColor: TerminalTheme.error,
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
    showDialog(
      context: context,
      builder: (context) => const AddChecklistDialog(),
    );
  }

  void _showEditChecklistDialog(
    BuildContext context,
    ComplianceChecklist checklist,
  ) {
    showDialog(
      context: context,
      builder: (context) => EditChecklistDialog(checklist: checklist),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ComplianceChecklist checklist,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.deleteButton),
        content: Text(
          AppLocalizations.of(context)!.deleteThisChecklistQuestion,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.cancelButton),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context)!.deleteButton),
          ),
        ],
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
      _itemControllers.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
      ),
      title: Text(
        AppLocalizations.of(context)!.addChecklistTitle,
        style: TerminalTheme.textTheme(context).titleLarge,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: BauhausDesign.inputDecoration(
                  context,
                  '',
                ).copyWith(labelText: AppLocalizations.of(context)!.titleLabel),
                validator: (v) => v?.isEmpty == true
                    ? AppLocalizations.of(context)!.requiredValidation
                    : null,
              ),
              const SizedBox(height: BauhausDesign.space3),
              TextFormField(
                controller: _descController,
                decoration: BauhausDesign.inputDecoration(context, '').copyWith(
                  labelText: AppLocalizations.of(context)!.descriptionLabel,
                ),
                validator: (v) => v?.isEmpty == true
                    ? AppLocalizations.of(context)!.requiredValidation
                    : null,
              ),
              const SizedBox(height: BauhausDesign.space4),
              Text(
                AppLocalizations.of(context)!.itemsLabel,
                style: TerminalTheme.textTheme(context).labelLarge,
              ),
              const SizedBox(height: BauhausDesign.space2),
              ..._itemControllers.asMap().entries.map((entry) {
                final index = entry.key;
                final controller = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: BauhausDesign.space2),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: controller,
                          decoration: BauhausDesign.inputDecoration(context, '')
                              .copyWith(
                                labelText: AppLocalizations.of(
                                  context,
                                )!.itemNumberLabel(index + 1),
                              ),
                          validator: (v) => v?.isEmpty == true
                              ? AppLocalizations.of(context)!.requiredValidation
                              : null,
                        ),
                      ),
                      if (_itemControllers.length > 1)
                        IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: TerminalTheme.error,
                          ),
                          onPressed: () => _removeItem(index),
                        ),
                    ],
                  ),
                );
              }),
              TextButton.icon(
                onPressed: _addItem,
                icon: const Icon(Icons.add),
                label: Text(AppLocalizations.of(context)!.addItemButton),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            AppLocalizations.of(context)!.cancelButton,
            style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        BauhausButton(
          text: AppLocalizations.of(context)!.createButton,
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final data = {
                'title': _titleController.text,
                'description': _descController.text,
                'items': _itemControllers
                    .map((c) => {'text': c.text, 'isRequired': true})
                    .toList(),
              };
              ref
                  .read(complianceViewModelProvider.notifier)
                  .createChecklist(data);
              Navigator.pop(context);
            }
          },
        ),
      ],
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
      _itemControllers.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outline,
          width: 2,
        ),
      ),
      title: Text(
        AppLocalizations.of(context)!.editButton,
        style: TerminalTheme.textTheme(context).titleLarge,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: BauhausDesign.inputDecoration(
                  context,
                  '',
                ).copyWith(labelText: AppLocalizations.of(context)!.titleLabel),
                validator: (v) => v?.isEmpty == true
                    ? AppLocalizations.of(context)!.requiredValidation
                    : null,
              ),
              const SizedBox(height: BauhausDesign.space3),
              TextFormField(
                controller: _descController,
                decoration: BauhausDesign.inputDecoration(context, '').copyWith(
                  labelText: AppLocalizations.of(context)!.descriptionLabel,
                ),
                validator: (v) => v?.isEmpty == true
                    ? AppLocalizations.of(context)!.requiredValidation
                    : null,
              ),
              const SizedBox(height: BauhausDesign.space4),
              Text(
                AppLocalizations.of(context)!.itemsLabel,
                style: TerminalTheme.textTheme(context).labelLarge,
              ),
              const SizedBox(height: BauhausDesign.space2),
              ..._itemControllers.asMap().entries.map((entry) {
                final index = entry.key;
                final controller = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: BauhausDesign.space2),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: controller,
                          decoration: BauhausDesign.inputDecoration(context, '')
                              .copyWith(
                                labelText: AppLocalizations.of(
                                  context,
                                )!.itemNumberLabel(index + 1),
                              ),
                          validator: (v) => v?.isEmpty == true
                              ? AppLocalizations.of(context)!.requiredValidation
                              : null,
                        ),
                      ),
                      if (_itemControllers.length > 1)
                        IconButton(
                          icon: const Icon(
                            Icons.delete,
                            color: TerminalTheme.error,
                          ),
                          onPressed: () => _removeItem(index),
                        ),
                    ],
                  ),
                );
              }),
              TextButton.icon(
                onPressed: _addItem,
                icon: const Icon(Icons.add),
                label: Text(AppLocalizations.of(context)!.addItemButton),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            AppLocalizations.of(context)!.cancelButton,
            style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        BauhausButton(
          text: AppLocalizations.of(context)!.saveProgressButton,
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final data = {
                'title': _titleController.text,
                'description': _descController.text,
                'items': _itemControllers
                    .map((c) => {'text': c.text, 'isRequired': true})
                    .toList(),
              };
              ref
                  .read(complianceViewModelProvider.notifier)
                  .updateChecklist(widget.checklist.id!, data);
              Navigator.pop(context);
            }
          },
        ),
      ],
    );
  }
}
