import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/training_compliance/models/certification_requirement.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminCertificationRequirementsView extends ConsumerStatefulWidget {
  const AdminCertificationRequirementsView({super.key});

  @override
  ConsumerState<AdminCertificationRequirementsView> createState() =>
      _AdminCertificationRequirementsViewState();
}

class _AdminCertificationRequirementsViewState
    extends ConsumerState<AdminCertificationRequirementsView> {
  int _filterIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(certificationRequirementsViewModelProvider.notifier)
          .loadRequirements(includeInactive: true);
    });
  }

  List<CertificationRequirement> _filteredRequirements(
    List<CertificationRequirement> requirements,
  ) {
    return switch (_filterIndex) {
      1 => requirements.where((r) => r.isRequired).toList(),
      2 => requirements.where((r) => !r.isRequired).toList(),
      _ => requirements,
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
          final state = ref.watch(certificationRequirementsViewModelProvider);
          final requirements = state.requirements;
          final activeCount = requirements.where((r) => r.isActive).length;
          final filtered = _filteredRequirements(requirements);

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: 'Certification Requirements',
              subtitle: 'NDIS // ADMIN',
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Center(
                    child: TerminalActionButton(
                      label: l10n.addButton,
                      icon: Icons.add,
                      background: t.bg,
                      foreground: t.lime,
                      borderColor: t.line,
                      expand: false,
                      height: 34,
                      uppercase: false,
                      onPressed: () => _showEditDialog(context),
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
                          Container(width: 8, height: 8, color: t.lime),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '$activeCount RULES ACTIVE',
                              style: t.mono(
                                size: 11,
                                weight: FontWeight.w800,
                                color: t.text,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          Text(
                            'NDIS // ADMIN',
                            style: t.mono(
                              size: 10,
                              weight: FontWeight.w700,
                              color: t.muted,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TerminalFilterBar(
                        labels: const ['ALL', 'MANDATORY', 'OPTIONAL'],
                        selectedIndex: _filterIndex,
                        onSelected: (index) =>
                            setState(() => _filterIndex = index),
                      ),
                      const SizedBox(height: 14),
                      if (filtered.isEmpty)
                        TerminalPanel(
                          borderWidth: 1.5,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Text(
                                'No requirements found.',
                                style: t.mono(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: t.muted,
                                ),
                              ),
                              const SizedBox(height: 12),
                              TerminalActionButton(
                                label: l10n.addButton,
                                icon: Icons.add,
                                expand: false,
                                uppercase: false,
                                onPressed: () => _showEditDialog(context),
                              ),
                            ],
                          ),
                        )
                      else
                        for (var i = 0; i < filtered.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _buildRequirementCard(context, t, l10n, filtered[i]),
                        ],
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _buildRequirementCard(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    CertificationRequirement requirement,
  ) {
    final stripeColor = !requirement.isActive
        ? t.line
        : (requirement.isRequired ? t.lime : t.cobalt);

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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      requirement.name,
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        TerminalStatusChip(
                          label: requirement.isActive ? 'ACTIVE' : 'INACTIVE',
                          color: requirement.isActive ? t.lime : t.muted,
                        ),
                        for (final role in requirement.roles)
                          TerminalStatusChip(label: role, color: t.muted),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              BauhausSwitch(
                value: requirement.isActive,
                semanticLabel: requirement.name,
                variant: BauhausSwitchVariant.primary,
                onChanged: (val) async {
                  if (requirement.id.isEmpty) return;
                  await ref
                      .read(certificationRequirementsViewModelProvider.notifier)
                      .updateRequirement(requirement.id, {
                        'name': requirement.name,
                        'description': requirement.description,
                        'isRequired': requirement.isRequired,
                        'isActive': val,
                      });
                },
              ),
            ],
          ),
          if (requirement.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              requirement.description,
              style: t.mono(
                size: 11,
                weight: FontWeight.w500,
                color: t.muted,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                requirement.isRequired ? 'REQUIRED' : 'OPTIONAL',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: requirement.isRequired ? t.lime : t.muted,
                  letterSpacing: 0.7,
                ),
              ),
              const Spacer(),
              TerminalActionButton(
                label: l10n.editButton,
                background: t.lime,
                expand: false,
                height: 36,
                uppercase: false,
                onPressed: () => _showEditDialog(context, requirement),
              ),
              const SizedBox(width: 8),
              TerminalActionButton(
                label: l10n.deleteButton,
                background: t.error,
                expand: false,
                height: 36,
                uppercase: false,
                onPressed: () => _confirmDelete(context, requirement),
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
      builder: (_) => _RequirementDialog(requirement: requirement),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    CertificationRequirement requirement,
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
                      l10n.deleteThisRequirementQuestion,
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
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.requirement != null;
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
                              isEdit ? 'Edit Requirement' : 'Add Requirement',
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
                        controller: _nameController,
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
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),
                      _TerminalSwitchRow(
                        label: 'Required',
                        value: _isRequired,
                        onChanged: (val) => setState(() => _isRequired = val),
                        variant: BauhausSwitchVariant.primary,
                      ),
                      const SizedBox(height: 8),
                      _TerminalSwitchRow(
                        label: 'Active',
                        value: _isActive,
                        onChanged: (val) => setState(() => _isActive = val),
                        variant: BauhausSwitchVariant.secondary,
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
                              onPressed: () async {
                                if (!_formKey.currentState!.validate()) return;
                                final data = {
                                  'name': _nameController.text,
                                  'description': _descController.text,
                                  'isRequired': _isRequired,
                                  'isActive': _isActive,
                                };
                                final vm = ref.read(
                                  certificationRequirementsViewModelProvider
                                      .notifier,
                                );
                                if (isEdit && widget.requirement != null) {
                                  await vm.updateRequirement(
                                    widget.requirement!.id,
                                    data,
                                  );
                                } else {
                                  await vm.createRequirement(data);
                                }
                                if (!context.mounted) return;
                                Navigator.pop(context);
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

class _TerminalSwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final BauhausSwitchVariant variant;

  const _TerminalSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.variant,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label.toUpperCase(),
              style: t.mono(
                size: 11.5,
                weight: FontWeight.w700,
                color: t.text,
                letterSpacing: 0.7,
              ),
            ),
          ),
          BauhausSwitch(value: value, onChanged: onChanged, variant: variant),
        ],
      ),
    );
  }
}
