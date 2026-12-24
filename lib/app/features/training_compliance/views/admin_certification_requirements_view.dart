import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/features/training_compliance/models/certification_requirement.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class AdminCertificationRequirementsView extends ConsumerStatefulWidget {
  const AdminCertificationRequirementsView({super.key});

  @override
  ConsumerState<AdminCertificationRequirementsView> createState() =>
      _AdminCertificationRequirementsViewState();
}

class _AdminCertificationRequirementsViewState
    extends ConsumerState<AdminCertificationRequirementsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(certificationRequirementsViewModelProvider.notifier)
          .loadRequirements(includeInactive: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(certificationRequirementsViewModelProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          'Certification Requirements',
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
        onPressed: () => _showEditDialog(context),
        backgroundColor: TerminalTheme.primary,
        label: Text(
          AppLocalizations.of(context)!.addButton,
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
          : state.requirements.isEmpty
          ? Center(
              child: Text(
                'No requirements found.',
                style: TerminalTheme.textTheme(context).bodyLarge,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              itemCount: state.requirements.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: BauhausDesign.space3),
              itemBuilder: (context, index) {
                final requirement = state.requirements[index];
                return _buildRequirementCard(context, requirement);
              },
            ),
    );
  }

  Widget _buildRequirementCard(
    BuildContext context,
    CertificationRequirement requirement,
  ) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BauhausDesign.cardDecorationFor(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  requirement.name,
                  style: TerminalTheme.textTheme(context).headlineSmall,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BauhausDesign.space2,
                  vertical: BauhausDesign.space1,
                ),
                decoration: BoxDecoration(
                  color: requirement.isActive
                      ? TerminalTheme.success
                      : Theme.of(context).colorScheme.outline,
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                ),
                child: Text(
                  requirement.isActive ? 'ACTIVE' : 'INACTIVE',
                  style: TerminalTheme.textTheme(context).labelLarge
                      ?.copyWith(
                        color: requirement.isActive
                            ? Theme.of(context).colorScheme.onSecondary
                            : Theme.of(context).colorScheme.onInverseSurface,
                        fontSize: 10,
                      ),
                ),
              ),
            ],
          ),
          if (requirement.description.isNotEmpty) ...[
            const SizedBox(height: BauhausDesign.space2),
            Text(
              requirement.description,
              style: TerminalTheme.textTheme(context).bodyMedium,
            ),
          ],
          const SizedBox(height: BauhausDesign.space2),
          Text(
            requirement.isRequired ? 'Required' : 'Optional',
            style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            children: [
              Expanded(
                child: BauhausButton(
                  text: AppLocalizations.of(context)!.editButton,
                  backgroundColor: TerminalTheme.primary,
                  onPressed: () => _showEditDialog(context, requirement),
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Expanded(
                child: BauhausButton(
                  text: AppLocalizations.of(context)!.deleteButton,
                  backgroundColor: TerminalTheme.error,
                  onPressed: () => _confirmDelete(context, requirement),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEditDialog(
    BuildContext context, [
    CertificationRequirement? requirement,
  ]) {
    showDialog(
      context: context,
      builder: (context) => _RequirementDialog(requirement: requirement),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    CertificationRequirement requirement,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.deleteButton),
        content: Text(
          AppLocalizations.of(context)!.deleteThisRequirementQuestion,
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

    if (shouldDelete == true && requirement.id.isNotEmpty) {
      await ref
          .read(certificationRequirementsViewModelProvider.notifier)
          .deleteRequirement(requirement.id);
    }
  }
}

class _RequirementDialog extends ConsumerStatefulWidget {
  final CertificationRequirement? requirement;

  const _RequirementDialog({this.requirement});

  @override
  ConsumerState<_RequirementDialog> createState() => _RequirementDialogState();
}

class _RequirementDialogState extends ConsumerState<_RequirementDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  bool _isRequired = true;
  bool _isActive = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.requirement?.name ?? '',
    );
    _descController = TextEditingController(
      text: widget.requirement?.description ?? '',
    );
    _isRequired = widget.requirement?.isRequired ?? true;
    _isActive = widget.requirement?.isActive ?? true;
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.requirement != null;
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
        isEdit ? 'Edit Requirement' : 'Add Requirement',
        style: TerminalTheme.textTheme(context).titleLarge,
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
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
                maxLines: 2,
              ),
              const SizedBox(height: BauhausDesign.space3),
              _BauhausSwitchRow(
                label: 'Required',
                value: _isRequired,
                onChanged: (val) => setState(() => _isRequired = val),
                variant: BauhausSwitchVariant.primary,
              ),
              const SizedBox(height: BauhausDesign.space2),
              _BauhausSwitchRow(
                label: 'Active',
                value: _isActive,
                onChanged: (val) => setState(() => _isActive = val),
                variant: BauhausSwitchVariant.secondary,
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
          onPressed: () async {
            if (!_formKey.currentState!.validate()) return;
            final data = {
              'name': _nameController.text,
              'description': _descController.text,
              'isRequired': _isRequired,
              'isActive': _isActive,
            };
            final vm = ref.read(
              certificationRequirementsViewModelProvider.notifier,
            );
            if (isEdit && widget.requirement != null) {
              await vm.updateRequirement(widget.requirement!.id, data);
            } else {
              await vm.createRequirement(data);
            }
            if (!context.mounted) return;
            Navigator.pop(context);
          },
        ),
      ],
    );
  }
}

class _BauhausSwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final BauhausSwitchVariant variant;

  const _BauhausSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.variant,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        BauhausSwitch(value: value, onChanged: onChanged, variant: variant),
      ],
    );
  }
}
