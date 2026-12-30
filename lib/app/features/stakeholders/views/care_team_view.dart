import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/stakeholders/models/stakeholder_models.dart';
import 'package:carenest/app/features/stakeholders/viewmodels/stakeholder_viewmodel.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

/// Client care team (Phase 5): plan manager, support coordinator, nominee and
/// family, with funding-type routing.
class CareTeamView extends StatelessWidget {
  const CareTeamView({
    super.key,
    required this.clientId,
    required this.clientName,
  });

  final String clientId;
  final String clientName;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _CareTeamViewBody(clientId: clientId, clientName: clientName),
    );
  }
}

class _CareTeamViewBody extends ConsumerStatefulWidget {
  const _CareTeamViewBody({required this.clientId, required this.clientName});

  final String clientId;
  final String clientName;

  @override
  ConsumerState<_CareTeamViewBody> createState() => _CareTeamViewBodyState();
}

class _CareTeamViewBodyState extends ConsumerState<_CareTeamViewBody> {
  static const _types = [
    'plan_manager',
    'support_coordinator',
    'nominee',
    'family',
    'other',
  ];

  static const _fundingTypes = [
    'ndia_managed',
    'plan_managed',
    'self_managed',
    'combination',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(careTeamViewModelProvider(widget.clientId).notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(careTeamViewModelProvider(widget.clientId));
    final entries = state.careTeam?.careTeam ?? [];

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Care team',
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Center(
              child: Material(
                color: t.isLight ? t.panel : t.bg,
                child: InkWell(
                  onTap: () => _showAddSheet(state),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: t.line, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add,
                          size: 14,
                          color: t.isLight ? t.text : t.lime,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          l10n.add.toUpperCase(),
                          style: t.mono(
                            size: 10.5,
                            weight: FontWeight.w800,
                            color: t.isLight ? t.text : t.lime,
                            letterSpacing: 0.8,
                          ),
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
      body: Column(
        children: [
          Expanded(
            child: state.isLoading && state.careTeam == null
                ? Center(child: CircularProgressIndicator(color: t.lime))
                : RefreshIndicator(
                    color: t.lime,
                    backgroundColor: t.panel,
                    onRefresh: () => ref
                        .read(
                          careTeamViewModelProvider(widget.clientId).notifier,
                        )
                        .load(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      children: [
                        _buildHeroBanner(context, state, entries.length),
                        const SizedBox(height: 18),
                        const TerminalSectionBar(
                          title: 'Assigned stakeholders',
                          trailing: 'SYNC: LIVE',
                        ),
                        const SizedBox(height: 12),
                        if (state.error != null) ...[
                          TerminalNoticeBanner(
                            message: state.error!,
                            isError: true,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (entries.isEmpty)
                          TerminalPanel(
                            color: t.card,
                            borderColor: t.line,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 28,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.groups_outlined,
                                  size: 28,
                                  color: t.muted,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'No stakeholders linked yet.',
                                  textAlign: TextAlign.center,
                                  style: t.mono(
                                    size: 12,
                                    weight: FontWeight.w700,
                                    color: t.muted,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TerminalActionButton(
                                  label: l10n.add,
                                  icon: Icons.person_add_alt_1,
                                  expand: false,
                                  height: 40,
                                  onPressed: () => _showAddSheet(state),
                                ),
                              ],
                            ),
                          )
                        else
                          for (var i = 0; i < entries.length; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            _buildEntry(entries[i]),
                          ],
                      ],
                    ),
                  ),
          ),
          _buildStatusFooter(t),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(
    BuildContext context,
    CareTeamState state,
    int count,
  ) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final current = state.careTeam?.fundingType ?? 'plan_managed';

    return TerminalContextBanner(
      label: 'NDIS participant · Active plan',
      title: widget.clientName,
      accent: t.lime,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: t.bg,
          border: Border.all(color: t.line, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$count',
              style: t.mono(
                size: 13,
                weight: FontWeight.w800,
                color: t.text,
                height: 1.0,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'STAKEHOLDERS',
              style: t.mono(
                size: 8.5,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ),
      ),
      footer: Row(
        children: [
          Icon(Icons.account_balance_wallet_outlined, size: 16, color: t.lime),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.fundingType.toUpperCase(),
                  style: t.mono(
                    size: 9,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _fundingLabelFor(current),
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: t.bg,
              border: Border.all(color: t.line, width: 1),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _fundingTypes.contains(current) ? current : null,
                isDense: true,
                dropdownColor: t.panel,
                icon: Icon(Icons.keyboard_arrow_down, color: t.text, size: 18),
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: t.text,
                ),
                items: _fundingTypes
                    .map(
                      (ft) => DropdownMenuItem(
                        value: ft,
                        child: Text(
                          _fundingLabelFor(ft),
                          style: t.mono(
                            size: 10.5,
                            weight: FontWeight.w700,
                            color: t.text,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) async {
                  if (value == null) return;
                  final entries = state.careTeam?.careTeam ?? [];
                  final notifier = ref.read(
                    careTeamViewModelProvider(widget.clientId).notifier,
                  );
                  if (entries.isNotEmpty) {
                    await notifier.link(
                      stakeholderId: entries.first.stakeholder.id,
                      role: entries.first.linkRole,
                      isPrimary: entries.first.isPrimary,
                      fundingType: value,
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.linkAStakeholderToSetFundingType),
                      ),
                    );
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntry(CareTeamEntry entry) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final s = entry.stakeholder;
    final accent = _accentFor(t, s.type);
    final displayName = s.name.trim().isNotEmpty ? s.name.trim() : 'Unknown';

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: accent,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          TerminalMonogramTile(name: displayName, accent: accent, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TerminalStatusChip(
                      label: _labelFor(s.type),
                      color: accent,
                      filled: true,
                      fontSize: 9.5,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                    ),
                    if (entry.isPrimary)
                      TerminalStatusChip(
                        label: l10n.primary,
                        color: t.lime,
                        fontSize: 9.5,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                      ),
                  ],
                ),
                if (s.company.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    s.company.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w500,
                      color: t.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Unlink',
            child: Material(
              color: t.bg,
              child: InkWell(
                onTap: () => ref
                    .read(careTeamViewModelProvider(widget.clientId).notifier)
                    .unlink(s.id),
                child: Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Icon(Icons.link_off, size: 18, color: t.muted),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusFooter(TerminalThemeContext t) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        10 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(top: BorderSide(color: t.line, width: 1.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'ACCESS: AUTHORIZED',
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.8,
            ),
          ),
          Text(
            'NDIS COMPLIANT',
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w800,
              color: t.lime,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddSheet(CareTeamState state) async {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: t.panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) {
        final st = TerminalTheme.forContext(sheetContext);
        return SafeArea(
          child: Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: st.line, width: 2)),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const TerminalSectionBar(title: 'Add to care team'),
                const SizedBox(height: 14),
                TerminalActionButton(
                  label: l10n.linkExistingStakeholder,
                  icon: Icons.link,
                  outlined: true,
                  uppercase: false,
                  onPressed: state.allStakeholders.isNotEmpty
                      ? () => Navigator.of(sheetContext).pop('link')
                      : null,
                ),
                const SizedBox(height: 10),
                TerminalActionButton(
                  label: l10n.createNewStakeholder,
                  icon: Icons.person_add_alt_1,
                  uppercase: false,
                  onPressed: () => Navigator.of(sheetContext).pop('create'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || action == null) return;
    if (action == 'link') {
      await _showLinkDialog(state);
    } else {
      await _showCreateDialog();
    }
  }

  Future<void> _showLinkDialog(CareTeamState state) async {
    final available = state.allStakeholders;
    if (available.isEmpty) return;
    String? stakeholderId = available.first.id;
    bool isPrimary = false;
    String? role = available.first.type;
    final l10n = AppLocalizations.of(context)!;

    final linked = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dt = TerminalTheme.forContext(dialogContext);
        return StatefulBuilder(
          builder: (dialogContext, setState) => Dialog(
            backgroundColor: dt.panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: dt.lime, width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TerminalSectionBar(
                    title: l10n.linkStakeholder,
                    accent: dt.lime,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: stakeholderId,
                    isExpanded: true,
                    dropdownColor: dt.panel,
                    decoration: const InputDecoration(labelText: 'Stakeholder'),
                    items: available
                        .map(
                          (s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(
                              '${s.name} (${_labelFor(s.type)})',
                              overflow: TextOverflow.ellipsis,
                              style: dt.mono(size: 12, color: dt.text),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => stakeholderId = v),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: role,
                    isExpanded: true,
                    dropdownColor: dt.panel,
                    decoration: const InputDecoration(
                      labelText: 'Role on plan',
                    ),
                    items: _types
                        .map(
                          (tp) => DropdownMenuItem(
                            value: tp,
                            child: Text(
                              _labelFor(tp),
                              style: dt.mono(size: 12, color: dt.text),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => role = v),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: isPrimary,
                    title: Text(
                      l10n.primaryContact,
                      style: dt.mono(size: 12, color: dt.text),
                    ),
                    onChanged: (v) => setState(() => isPrimary = v ?? false),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TerminalActionButton(
                          label: l10n.cancel,
                          outlined: true,
                          uppercase: false,
                          height: 42,
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TerminalActionButton(
                          label: l10n.link,
                          uppercase: false,
                          height: 42,
                          onPressed: () async {
                            final ok = await ref
                                .read(
                                  careTeamViewModelProvider(
                                    widget.clientId,
                                  ).notifier,
                                )
                                .link(
                                  stakeholderId: stakeholderId!,
                                  role: role,
                                  isPrimary: isPrimary,
                                );
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop(ok);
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
        );
      },
    );

    if (linked == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.stakeholderLinked)));
    }
  }

  Future<void> _showCreateDialog() async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final companyController = TextEditingController();
    String type = 'plan_manager';
    final l10n = AppLocalizations.of(context)!;

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final dt = TerminalTheme.forContext(dialogContext);
        return StatefulBuilder(
          builder: (dialogContext, setState) => Dialog(
            backgroundColor: dt.panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: dt.lime, width: 1.5),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TerminalSectionBar(
                    title: l10n.newStakeholder,
                    accent: dt.lime,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameController,
                    style: dt.mono(size: 12, color: dt.text),
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    isExpanded: true,
                    dropdownColor: dt.panel,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: _types
                        .map(
                          (tp) => DropdownMenuItem(
                            value: tp,
                            child: Text(
                              _labelFor(tp),
                              style: dt.mono(size: 12, color: dt.text),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => type = v ?? 'other'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: dt.mono(size: 12, color: dt.text),
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: companyController,
                    style: dt.mono(size: 12, color: dt.text),
                    decoration: const InputDecoration(labelText: 'Company'),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: TerminalActionButton(
                          label: l10n.cancel,
                          outlined: true,
                          uppercase: false,
                          height: 42,
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TerminalActionButton(
                          label: l10n.create,
                          uppercase: false,
                          height: 42,
                          onPressed: () async {
                            final ok = await ref
                                .read(
                                  careTeamViewModelProvider(
                                    widget.clientId,
                                  ).notifier,
                                )
                                .createStakeholder({
                                  'name': nameController.text.trim(),
                                  'type': type,
                                  'email': emailController.text.trim(),
                                  'company': companyController.text.trim(),
                                });
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop(ok);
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
        );
      },
    );

    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.stakeholderCreatedLinkToClient)),
      );
    }
  }

  Color _accentFor(TerminalThemeContext t, String type) {
    switch (type) {
      case 'support_coordinator':
        return t.cobalt;
      case 'plan_manager':
        return t.lime;
      case 'nominee':
      case 'family':
        return t.orange;
      default:
        return t.lime;
    }
  }

  String _labelFor(String type) {
    switch (type) {
      case 'plan_manager':
        return 'Plan manager';
      case 'support_coordinator':
        return 'Support coordinator';
      case 'nominee':
        return 'Nominee';
      case 'family':
        return 'Family';
      default:
        return 'Other';
    }
  }

  String _fundingLabelFor(String type) {
    switch (type) {
      case 'ndia_managed':
        return 'NDIA Managed';
      case 'plan_managed':
        return 'Plan Managed';
      case 'self_managed':
        return 'Self Managed';
      case 'combination':
        return 'Combination';
      default:
        return type;
    }
  }
}
