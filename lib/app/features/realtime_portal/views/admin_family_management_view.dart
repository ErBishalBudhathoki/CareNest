import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/client/providers/client_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/family_access_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminFamilyManagementView extends ConsumerStatefulWidget {
  final String clientId;

  const AdminFamilyManagementView({super.key, required this.clientId});

  @override
  ConsumerState<AdminFamilyManagementView> createState() =>
      _AdminFamilyManagementViewState();
}

class _AdminFamilyManagementViewState
    extends ConsumerState<AdminFamilyManagementView> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  String _selectedRelation = 'relative';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(familyAccessViewModelProvider.notifier)
          .getFamilyMembers(clientId: widget.clientId);
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(familyAccessViewModelProvider);
    final clientState = ref.watch(clientProvider);
    final client =
        clientState.clients.where((c) => c.id == widget.clientId).firstOrNull ??
        clientState.clients.firstOrNull;
    final displayName =
        (client?.displayName != null && client!.displayName.trim().isNotEmpty)
        ? client.displayName.trim()
        : 'Participant';
    final email = client?.clientEmail.trim() ?? '';

    return Scaffold(
      backgroundColor: t.bg,
      appBar: PortalAppBar(
        title: 'Family Administration',
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: t.onPrimary),
            tooltip: 'Refresh',
            onPressed: () => ref
                .read(familyAccessViewModelProvider.notifier)
                .getFamilyMembers(clientId: widget.clientId),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: PortalContextStrip(
              label: 'Managing Access For',
              title: displayName,
              subtitle: email.isNotEmpty ? email : null,
            ),
          ),
          Expanded(
            child: state.isLoading
                ? const Center(child: BauhausLoadingState())
                : _buildMembersBody(t, state),
          ),
          PortalBottomActionBar(
            child: PortalButton(
              label: '+ ADD FAMILY MEMBER',
              height: 48,
              background: t.lime,
              onPressed: _showAddMemberDialog,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembersBody(TerminalThemeContext t, FamilyAccessState state) {
    final activeCount = state.members
        .where((m) => m.status.toLowerCase() == 'active')
        .length;
    final pendingCount = state.members
        .where((m) => m.status.toLowerCase() == 'pending')
        .length;
    final removedCount = state.members
        .where(
          (m) =>
              m.status.toLowerCase() == 'removed' ||
              m.status.toLowerCase() == 'inactive',
        )
        .length;

    return RefreshIndicator(
      color: t.lime,
      backgroundColor: t.panel,
      onRefresh: () => ref
          .read(familyAccessViewModelProvider.notifier)
          .getFamilyMembers(clientId: widget.clientId),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: PortalKpiTile(
                  label: 'Active',
                  value: activeCount.toString(),
                  accent: t.lime,
                  valueColor: t.lime,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PortalKpiTile(
                  label: 'Pending',
                  value: pendingCount.toString(),
                  accent: pendingCount > 0 ? t.orange : t.line,
                  valueColor: pendingCount > 0 ? t.orange : t.text,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PortalKpiTile(
                  label: 'Removed',
                  value: removedCount.toString(),
                  accent: t.line,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PortalSectionBar(
            title: 'Linked Family Members',
            trailing: '${state.members.length} TOTAL',
            accent: t.orange,
          ),
          const SizedBox(height: 10),
          if (state.members.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 28),
              child: BauhausEmptyState(
                title: 'No Family Members',
                message: 'This client has no family members linked yet.',
                icon: Icons.family_restroom_rounded,
              ),
            )
          else
            for (final member in state.members) ...[
              _buildMemberCard(t, member),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildMemberCard(TerminalThemeContext t, FamilyMember member) {
    final status = member.status.toLowerCase();
    final isActive = status == 'active';
    final isRemoved = status == 'removed' || status == 'inactive';
    final stripeColor = isActive ? t.lime : (isRemoved ? t.error : t.orange);
    final labelName = member.name.trim().isNotEmpty
        ? member.name.trim()
        : 'Family Member';

    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: stripeColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    PortalMonogramTile(
                      name: labelName,
                      accent: stripeColor,
                      size: 42,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            labelName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 14,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            member.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.mono(
                              size: 10,
                              weight: FontWeight.w500,
                              color: t.muted,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              PortalStatusChip(
                                label: member.relationship,
                                color: t.cobalt,
                                filled: true,
                                fontSize: 8.5,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                              ),
                              PortalStatusChip(
                                label: member.status,
                                color: stripeColor,
                                filled: true,
                                fontSize: 8.5,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _confirmRemoveMember(member),
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: t.error.withValues(alpha: 0.1),
                          border: Border.all(
                            color: t.error.withValues(alpha: 0.6),
                            width: 1,
                          ),
                        ),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          color: t.error,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddMemberDialog() {
    var relation = _selectedRelation;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => BauhausDialog(
          tone: BauhausDialogTone.primary,
          icon: Icons.person_add_outlined,
          title: const Text('ADD FAMILY MEMBER'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BauhausTextField(
                controller: _nameController,
                label: 'Full Name',
                hintText: 'Enter full name',
              ),
              const SizedBox(height: 14),
              BauhausTextField(
                controller: _emailController,
                label: 'Email Address',
                hintText: 'name@example.com',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),
              BauhausDropdownField<String>(
                label: 'Relationship',
                initialValue: relation,
                items: ['relative', 'guardian', 'friend', 'other']
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(r.toUpperCase()),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val == null) return;
                  setDialogState(() => relation = val);
                  setState(() => _selectedRelation = val);
                },
              ),
            ],
          ),
          actions: [
            BauhausActionButton(
              text: AppLocalizations.of(context)!.cancelCaps,
              variant: BauhausActionVariant.neutral,
              isSmall: true,
              onPressed: () => Navigator.pop(dialogContext),
            ),
            BauhausActionButton(
              text: 'INVITE',
              variant: BauhausActionVariant.primary,
              isSmall: true,
              onPressed: () {
                if (_emailController.text.trim().isNotEmpty &&
                    _nameController.text.trim().isNotEmpty) {
                  final prefs = ref.read(
                    app_providers.sharedPreferencesProvider,
                  );
                  final invitedBy = prefs.getUserEmail() ?? 'admin@system.com';

                  ref
                      .read(familyAccessViewModelProvider.notifier)
                      .inviteFamilyMember(
                        clientId: widget.clientId,
                        invitedBy: invitedBy,
                        email: _emailController.text.trim(),
                        name: _nameController.text.trim(),
                        role: 'family',
                        relationship: _selectedRelation,
                        permissions: const FamilyPermissions(
                          viewAppointments: true,
                          viewDocuments: true,
                          viewInvoices: true,
                          editProfile: false,
                          approveServices: true,
                          manageFamily: false,
                          viewMessages: true,
                          sendMessages: true,
                          viewLocation: true,
                          receiveNotifications: true,
                        ),
                      );
                  _emailController.clear();
                  _nameController.clear();
                  Navigator.pop(dialogContext);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmRemoveMember(FamilyMember member) {
    final t = TerminalTheme.forContext(context);
    final labelName = member.name.trim().isNotEmpty
        ? member.name.trim()
        : member.email;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.danger,
        icon: Icons.warning_amber_rounded,
        title: const Text('REMOVE MEMBER'),
        content: Text(
          'Remove portal access for $labelName?',
          style: t.display(size: 13, weight: FontWeight.w500, color: t.text),
        ),
        actions: [
          BauhausActionButton(
            text: AppLocalizations.of(context)!.cancelCaps,
            variant: BauhausActionVariant.neutral,
            isSmall: true,
            onPressed: () => Navigator.pop(dialogContext),
          ),
          BauhausActionButton(
            text: 'REMOVE',
            variant: BauhausActionVariant.error,
            isSmall: true,
            onPressed: () {
              ref
                  .read(familyAccessViewModelProvider.notifier)
                  .updateMemberStatus(
                    clientId: widget.clientId,
                    memberId: member.id,
                    status: 'removed',
                  );
              Navigator.pop(dialogContext);
            },
          ),
        ],
      ),
    );
  }
}
