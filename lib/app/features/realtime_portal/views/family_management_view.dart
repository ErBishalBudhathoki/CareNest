import 'package:carenest/app/features/auth/models/user_model.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/auth/providers/user_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/family_access_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_switch.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FamilyManagementView extends ConsumerStatefulWidget {
  final String? clientId;
  final String? clientName;

  const FamilyManagementView({super.key, this.clientId, this.clientName});

  @override
  ConsumerState<FamilyManagementView> createState() =>
      _FamilyManagementViewState();
}

class _FamilyManagementViewState extends ConsumerState<FamilyManagementView> {
  final Set<String> _activeMemberActions = <String>{};

  String? get _resolvedClientId {
    final clientId = widget.clientId?.trim();
    if (clientId == null || clientId.isEmpty) return null;
    return clientId;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadFamilyMembers();
    });
  }

  Future<void> _loadFamilyMembers() async {
    final clientId = _resolvedClientId;
    if (clientId == null) return;
    await ref
        .read(familyAccessViewModelProvider.notifier)
        .getFamilyMembers(clientId: clientId);
  }

  bool _isActionInProgress(String actionKey) =>
      _activeMemberActions.contains(actionKey);

  void _setActionInProgress(String actionKey, bool value) {
    if (!mounted) return;
    setState(() {
      if (value) {
        _activeMemberActions.add(actionKey);
      } else {
        _activeMemberActions.remove(actionKey);
      }
    });
  }

  bool _isFamilyActor(User user) {
    final tags = user.roles.map((role) => role.trim().toLowerCase()).toSet();
    return tags.contains('family');
  }

  bool _isClientOwner(User user) {
    final tags = user.roles.map((role) => role.trim().toLowerCase()).toSet();
    if (tags.contains('family')) return false;
    return tags.contains('client') || user.role == UserRole.client;
  }

  bool _canManageMembers(User? user, FamilyAccessState state) {
    if (user == null) return false;
    if (user.hasAdminAccess) return true;
    if (_isClientOwner(user)) return true;
    if (!_isFamilyActor(user)) return false;

    FamilyMember? actorMember;
    for (final member in state.members) {
      if (member.email.trim().toLowerCase() ==
          user.email.trim().toLowerCase()) {
        actorMember = member;
        break;
      }
    }

    return actorMember?.status == 'active' &&
        actorMember?.permissions.manageFamily == true;
  }

  String _relationshipLabel(String relationship) {
    if (relationship.trim().isEmpty) return 'Family';
    return relationship
        .trim()
        .split(RegExp(r'[\s_-]+'))
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  String _roleLabel(String role) {
    switch (role.trim().toLowerCase()) {
      case 'guardian':
        return 'Guardian';
      case 'viewer':
        return 'Viewer';
      default:
        return 'Family';
    }
  }

  FamilyPermissions _permissionsForRole(String role) {
    switch (role.trim().toLowerCase()) {
      case 'guardian':
        return const FamilyPermissions(
          viewAppointments: true,
          viewDocuments: true,
          viewInvoices: true,
          editProfile: true,
          approveServices: true,
          manageFamily: true,
          viewMessages: true,
          sendMessages: true,
          viewLocation: true,
          viewServiceHistory: true,
          receiveNotifications: true,
        );
      case 'viewer':
        return const FamilyPermissions(
          viewAppointments: true,
          viewDocuments: false,
          viewInvoices: false,
          editProfile: false,
          approveServices: false,
          manageFamily: false,
          viewMessages: true,
          sendMessages: false,
          viewLocation: false,
          viewServiceHistory: false,
          receiveNotifications: true,
        );
      default:
        return const FamilyPermissions(
          viewAppointments: false,
          viewDocuments: false,
          viewInvoices: false,
          editProfile: false,
          approveServices: false,
          manageFamily: false,
          viewMessages: false,
          sendMessages: false,
          viewLocation: false,
          viewServiceHistory: false,
          receiveNotifications: false,
        );
    }
  }

  Future<String> _resolveActorEmail() async {
    final currentUser = await ref
        .read(currentUserProvider.future)
        .catchError((_) => null);

    if (currentUser is User && currentUser.email.trim().isNotEmpty) {
      return currentUser.email.trim().toLowerCase();
    }

    final prefs = SharedPreferencesUtils();
    await prefs.init();
    return (prefs.getUserEmail() ?? 'unknown@carenest.local')
        .trim()
        .toLowerCase();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final bg = isError ? t.error : t.lime;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.display(
            size: 13,
            weight: FontWeight.w700,
            color: portalInkOn(bg),
          ),
        ),
        backgroundColor: bg,
      ),
    );
  }

  Widget _buildPermissionChip(
    TerminalThemeContext t,
    String label,
    bool enabled,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: enabled
            ? t.lime.withValues(alpha: t.isLight ? 0.14 : 0.12)
            : t.panel,
        border: Border.all(color: enabled ? t.lime : t.line, width: 1),
      ),
      child: Text(
        label,
        style: t.mono(
          size: 9.5,
          weight: FontWeight.w700,
          color: enabled ? t.lime : t.muted,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  List<Widget> _buildPermissionChips(
    TerminalThemeContext t,
    FamilyPermissions permissions,
  ) {
    return [
      _buildPermissionChip(t, 'Appointments', permissions.viewAppointments),
      _buildPermissionChip(t, 'Documents', permissions.viewDocuments),
      _buildPermissionChip(t, 'Invoices', permissions.viewInvoices),
      _buildPermissionChip(t, 'Messages', permissions.viewMessages),
      _buildPermissionChip(t, 'Send Msg', permissions.sendMessages),
      _buildPermissionChip(t, 'Location', permissions.viewLocation),
      _buildPermissionChip(t, 'History', permissions.viewServiceHistory),
      _buildPermissionChip(t, 'Approvals', permissions.approveServices),
      _buildPermissionChip(t, 'Manage Family', permissions.manageFamily),
      _buildPermissionChip(t, 'Alerts', permissions.receiveNotifications),
    ];
  }

  Future<void> _showInviteDialog() async {
    final clientId = _resolvedClientId;
    if (clientId == null) return;

    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();

    String selectedRelationship = 'guardian';
    String selectedRole = 'family';
    FamilyPermissions draftPermissions = _permissionsForRole(selectedRole);
    bool isSubmitting = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final t = TerminalTheme.forContext(dialogContext);
          return BauhausDialog(
            maxWidth: 600,
            tone: BauhausDialogTone.primary,
            icon: Icons.person_add_alt_1_outlined,
            title: const Text('INVITE FAMILY MEMBER'),
            content: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Send a real account setup email so they can activate access with their own password.',
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w500,
                      color: t.muted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 14),
                  BauhausTextField(
                    controller: nameController,
                    label: 'Full Name',
                    hintText: 'Enter family member name',
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Name is required'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  BauhausTextField(
                    controller: emailController,
                    label: 'Email',
                    hintText: 'Enter email address',
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      if (email.isEmpty) return 'Email is required';
                      if (!email.contains('@')) return 'Enter a valid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  BauhausDropdownField<String>(
                    label: 'Relationship',
                    initialValue: selectedRelationship,
                    items: const [
                      DropdownMenuItem(
                        value: 'guardian',
                        child: Text('Guardian'),
                      ),
                      DropdownMenuItem(value: 'spouse', child: Text('Spouse')),
                      DropdownMenuItem(value: 'parent', child: Text('Parent')),
                      DropdownMenuItem(
                        value: 'sibling',
                        child: Text('Sibling'),
                      ),
                      DropdownMenuItem(value: 'child', child: Text('Child')),
                      DropdownMenuItem(value: 'family', child: Text('Family')),
                      DropdownMenuItem(value: 'other', child: Text('Other')),
                    ],
                    onChanged: (value) => setDialogState(
                      () => selectedRelationship = value ?? 'family',
                    ),
                  ),
                  const SizedBox(height: 12),
                  BauhausDropdownField<String>(
                    label: 'Access Role',
                    initialValue: selectedRole,
                    items: const [
                      DropdownMenuItem(value: 'family', child: Text('Family')),
                      DropdownMenuItem(
                        value: 'guardian',
                        child: Text('Guardian'),
                      ),
                      DropdownMenuItem(value: 'viewer', child: Text('Viewer')),
                    ],
                    onChanged: (value) => setDialogState(() {
                      selectedRole = value ?? 'family';
                      draftPermissions = _permissionsForRole(selectedRole);
                    }),
                  ),
                  const SizedBox(height: 16),
                  const PortalSectionBar(title: 'Permissions'),
                  const SizedBox(height: 8),
                  _buildPermissionToggleList(
                    t,
                    permissions: draftPermissions,
                    onChanged: (next) =>
                        setDialogState(() => draftPermissions = next),
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 12),
                    PortalNoticeBanner(message: dialogError!),
                  ],
                ],
              ),
            ),
            actions: [
              BauhausActionButton(
                text: 'Cancel',
                variant: BauhausActionVariant.neutral,
                isSmall: true,
                onPressed: isSubmitting
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
              ),
              BauhausActionButton(
                text: isSubmitting ? 'Sending...' : 'Send Invite',
                icon: isSubmitting ? null : Icons.send_rounded,
                variant: BauhausActionVariant.warning,
                isSmall: true,
                isLoading: isSubmitting,
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) {
                          return;
                        }
                        setDialogState(() {
                          isSubmitting = true;
                          dialogError = null;
                        });
                        final actorEmail = await _resolveActorEmail();
                        await ref
                            .read(familyAccessViewModelProvider.notifier)
                            .inviteFamilyMember(
                              clientId: clientId,
                              invitedBy: actorEmail,
                              email: emailController.text.trim(),
                              name: nameController.text.trim(),
                              relationship: selectedRelationship,
                              role: selectedRole,
                              permissions: draftPermissions,
                            );

                        final updatedState = ref.read(
                          familyAccessViewModelProvider,
                        );
                        if (updatedState.error != null) {
                          if (!mounted) return;
                          setDialogState(() {
                            isSubmitting = false;
                            dialogError = updatedState.error!;
                          });
                          return;
                        }

                        if (!dialogContext.mounted) return;
                        Navigator.of(dialogContext).pop();
                        await _loadFamilyMembers();
                        _showSnackBar(
                          'Invitation sent to ${emailController.text.trim()}',
                        );
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPermissionToggleList(
    TerminalThemeContext t, {
    required FamilyPermissions permissions,
    required ValueChanged<FamilyPermissions> onChanged,
  }) {
    Widget tile(String label, bool value, FamilyPermissions nextValue) {
      return Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: t.card,
          border: Border.all(color: t.line, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: t.display(
                  size: 13,
                  weight: FontWeight.w600,
                  color: t.text,
                ),
              ),
            ),
            const SizedBox(width: BauhausDesign.space2),
            BauhausSwitch(
              value: value,
              variant: BauhausSwitchVariant.primary,
              onChanged: (_) => onChanged(nextValue),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        tile(
          'View appointments',
          permissions.viewAppointments,
          permissions.copyWith(viewAppointments: !permissions.viewAppointments),
        ),
        tile(
          'View documents',
          permissions.viewDocuments,
          permissions.copyWith(viewDocuments: !permissions.viewDocuments),
        ),
        tile(
          'View invoices',
          permissions.viewInvoices,
          permissions.copyWith(viewInvoices: !permissions.viewInvoices),
        ),
        tile(
          'View messages',
          permissions.viewMessages,
          permissions.copyWith(viewMessages: !permissions.viewMessages),
        ),
        tile(
          'Send messages',
          permissions.sendMessages,
          permissions.copyWith(sendMessages: !permissions.sendMessages),
        ),
        tile(
          'View live location',
          permissions.viewLocation,
          permissions.copyWith(viewLocation: !permissions.viewLocation),
        ),
        tile(
          'View service history',
          permissions.viewServiceHistory,
          permissions.copyWith(
            viewServiceHistory: !permissions.viewServiceHistory,
          ),
        ),
        tile(
          'Approve services',
          permissions.approveServices,
          permissions.copyWith(approveServices: !permissions.approveServices),
        ),
        tile(
          'Manage family access',
          permissions.manageFamily,
          permissions.copyWith(manageFamily: !permissions.manageFamily),
        ),
        tile(
          'Receive notifications',
          permissions.receiveNotifications,
          permissions.copyWith(
            receiveNotifications: !permissions.receiveNotifications,
          ),
        ),
      ],
    );
  }

  Future<void> _showPermissionsDialog(FamilyMember member) async {
    final clientId = _resolvedClientId;
    if (clientId == null) return;

    FamilyPermissions draftPermissions = member.permissions;
    bool isSaving = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final t = TerminalTheme.forContext(dialogContext);
          return BauhausDialog(
            maxWidth: 600,
            tone: BauhausDialogTone.info,
            icon: Icons.tune_rounded,
            title: const Text('MANAGE PERMISSIONS'),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${member.name} can only do what is explicitly enabled here.',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
                const SizedBox(height: 12),
                _buildPermissionToggleList(
                  t,
                  permissions: draftPermissions,
                  onChanged: (next) =>
                      setDialogState(() => draftPermissions = next),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 12),
                  PortalNoticeBanner(message: dialogError!),
                ],
              ],
            ),
            actions: [
              BauhausActionButton(
                text: 'Cancel',
                variant: BauhausActionVariant.neutral,
                isSmall: true,
                onPressed: isSaving
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
              ),
              BauhausActionButton(
                text: isSaving ? 'Saving...' : 'Save',
                icon: isSaving ? null : Icons.save_outlined,
                variant: BauhausActionVariant.secondary,
                isLoading: isSaving,
                isSmall: true,
                onPressed: isSaving
                    ? null
                    : () async {
                        setDialogState(() {
                          isSaving = true;
                          dialogError = null;
                        });
                        final actorEmail = await _resolveActorEmail();
                        await ref
                            .read(familyAccessViewModelProvider.notifier)
                            .updatePermissions(
                              memberId: member.id,
                              clientId: clientId,
                              updatedBy: actorEmail,
                              permissions: draftPermissions,
                            );
                        final updatedState = ref.read(
                          familyAccessViewModelProvider,
                        );
                        if (updatedState.error != null) {
                          if (!mounted) return;
                          setDialogState(() {
                            isSaving = false;
                            dialogError = updatedState.error!;
                          });
                          return;
                        }
                        if (!dialogContext.mounted) return;
                        Navigator.of(dialogContext).pop();
                        _showSnackBar('Permissions updated for ${member.name}');
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmStatusChange(
    FamilyMember member,
    String nextStatus,
  ) async {
    final clientId = _resolvedClientId;
    if (clientId == null) return;

    final isDeactivate = nextStatus == 'inactive';
    bool isSubmitting = false;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) {
          final t = TerminalTheme.forContext(dialogContext);
          return BauhausDialog(
            tone: isDeactivate
                ? BauhausDialogTone.danger
                : BauhausDialogTone.primary,
            icon: isDeactivate
                ? Icons.block_rounded
                : Icons.restart_alt_rounded,
            title: Text(
              isDeactivate ? 'DEACTIVATE ACCESS' : 'REACTIVATE ACCESS',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDeactivate
                      ? 'This will immediately stop ${member.name} from using their family access account.'
                      : 'This will re-enable ${member.name}\'s family access account.',
                  style: t.display(
                    size: 13,
                    weight: FontWeight.w500,
                    color: t.text,
                    height: 1.4,
                  ),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 12),
                  PortalNoticeBanner(message: dialogError!),
                ],
              ],
            ),
            actions: [
              BauhausActionButton(
                text: 'Cancel',
                variant: BauhausActionVariant.neutral,
                isSmall: true,
                onPressed: isSubmitting
                    ? null
                    : () => Navigator.of(dialogContext).pop(),
              ),
              BauhausActionButton(
                text: isSubmitting
                    ? (isDeactivate ? 'Deactivating...' : 'Reactivating...')
                    : (isDeactivate ? 'Deactivate' : 'Reactivate'),
                icon: isSubmitting
                    ? null
                    : (isDeactivate
                          ? Icons.block_rounded
                          : Icons.restart_alt_rounded),
                variant: isDeactivate
                    ? BauhausActionVariant.error
                    : BauhausActionVariant.success,
                isLoading: isSubmitting,
                isSmall: true,
                onPressed: isSubmitting
                    ? null
                    : () async {
                        setDialogState(() {
                          isSubmitting = true;
                          dialogError = null;
                        });
                        final actorEmail = await _resolveActorEmail();
                        await ref
                            .read(familyAccessViewModelProvider.notifier)
                            .updateMemberStatus(
                              memberId: member.id,
                              clientId: clientId,
                              status: nextStatus,
                              updatedBy: actorEmail,
                            );
                        final updatedState = ref.read(
                          familyAccessViewModelProvider,
                        );
                        if (updatedState.error != null) {
                          if (!mounted) return;
                          setDialogState(() {
                            isSubmitting = false;
                            dialogError = updatedState.error!;
                          });
                          return;
                        }
                        if (!dialogContext.mounted) return;
                        Navigator.of(dialogContext).pop();
                        _showSnackBar(
                          nextStatus == 'inactive'
                              ? '${member.name} has been deactivated'
                              : '${member.name} has been reactivated',
                        );
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _resendInvite(FamilyMember member) async {
    final clientId = _resolvedClientId;
    if (clientId == null || member.status != 'pending') return;

    final actionKey = 'resend:${member.id}';
    if (_isActionInProgress(actionKey)) return;

    _setActionInProgress(actionKey, true);
    try {
      final actorEmail = await _resolveActorEmail();
      await ref
          .read(familyAccessViewModelProvider.notifier)
          .inviteFamilyMember(
            clientId: clientId,
            invitedBy: actorEmail,
            email: member.email,
            name: member.name,
            relationship: member.relationship,
            role: member.role,
            permissions: member.permissions,
          );
      final updatedState = ref.read(familyAccessViewModelProvider);
      if (updatedState.error != null) {
        _showSnackBar(updatedState.error!, isError: true);
        return;
      }
      await _loadFamilyMembers();
      _showSnackBar('Invitation resent to ${member.email}');
    } finally {
      _setActionInProgress(actionKey, false);
    }
  }

  Widget _buildHeroCard(
    TerminalThemeContext t,
    FamilyAccessState state,
    bool canManageMembers,
  ) {
    final activeCount = state.members
        .where((member) => member.status == 'active')
        .length;
    final pendingCount = state.members
        .where((member) => member.status == 'pending')
        .length;
    final inactiveCount = state.members
        .where((member) => member.status == 'inactive')
        .length;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CONTROLLED FAMILY ACCESS',
            style: t.display(
              size: 15,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'NDIS PARTICIPANT DELEGATION & PERMISSION MATRIX',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 9.5,
              weight: FontWeight.w600,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatRowBox(t, 'ACTIVE', '$activeCount', t.lime),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatRowBox(
                  t,
                  'PENDING',
                  '$pendingCount',
                  pendingCount > 0 ? t.orange : t.line,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildStatRowBox(
                  t,
                  'INACTIVE',
                  '$inactiveCount',
                  inactiveCount > 0 ? t.error : t.line,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatRowBox(
                  t,
                  'MANAGE',
                  canManageMembers ? 'ON' : 'OFF',
                  canManageMembers ? t.cobalt : t.line,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatRowBox(
    TerminalThemeContext t,
    String label,
    String value,
    Color accent,
  ) {
    final textColor = accent == t.line ? t.muted : accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: accent, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: t.mono(
                size: 9.5,
                weight: FontWeight.w700,
                color: textColor,
                letterSpacing: 0.7,
              ),
            ),
          ),
          Text(
            value,
            style: t
                .mono(size: 12, weight: FontWeight.w800, color: textColor)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberCard(
    TerminalThemeContext t,
    FamilyMember member, {
    required bool canManageMembers,
  }) {
    final isInactive = member.status == 'inactive';
    final isPending = member.status == 'pending';
    final statusTone = isInactive ? t.error : (isPending ? t.orange : t.lime);
    final headerInk = portalInkOn(statusTone);
    final resendActionKey = 'resend:${member.id}';
    final isResending = _isActionInProgress(resendActionKey);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: statusTone, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Status header band
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            color: statusTone,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    isPending
                        ? 'INVITE PENDING'
                        : (isInactive ? 'ACCESS PAUSED' : 'ACCESS ACTIVE'),
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: headerInk,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                if (isPending && canManageMembers)
                  InkWell(
                    onTap: isResending ? null : () => _resendInvite(member),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0E0E0E),
                        border: Border.all(
                          color: const Color(0xFF0E0E0E),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        isResending ? 'SENDING...' : 'RESEND INVITE',
                        style: TerminalTheme.mono(
                          size: 9,
                          weight: FontWeight.w800,
                          color: statusTone,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    color: headerInk.withValues(alpha: 0.16),
                    child: Text(
                      member.status.toUpperCase(),
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w800,
                        color: headerInk,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PortalMonogramTile(
                      name: member.name.isNotEmpty
                          ? member.name
                          : 'Family Member',
                      accent: statusTone,
                      size: 46,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.name.isNotEmpty
                                ? member.name
                                : 'Family Member',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.display(
                              size: 16,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_relationshipLabel(member.relationship)} • ${_roleLabel(member.role)}',
                            style: t.mono(
                              size: 10,
                              weight: FontWeight.w600,
                              color: t.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow(t, 'EMAIL', member.email),
                      if (member.updatedAt != null) ...[
                        Divider(color: t.line, height: 1),
                        _buildInfoRow(
                          t,
                          'UPDATED',
                          member.updatedAt!.toLocal().toString().substring(
                            0,
                            16,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'PERMISSION MATRIX',
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _buildPermissionChips(t, member.permissions),
                ),
                if (canManageMembers) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: PortalButton(
                          label: 'PERMISSIONS',
                          height: 40,
                          outlined: true,
                          borderColor: t.line,
                          foreground: t.text,
                          onPressed: () => _showPermissionsDialog(member),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: PortalButton(
                          label: isInactive ? 'REACTIVATE' : 'DEACTIVATE',
                          height: 40,
                          outlined: true,
                          borderColor: isInactive ? t.lime : t.error,
                          foreground: isInactive ? t.lime : t.error,
                          onPressed: () => _confirmStatusChange(
                            member,
                            isInactive ? 'active' : 'inactive',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(TerminalThemeContext t, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            child: Text(
              label,
              style: t.mono(
                size: 9,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.7,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t
                  .mono(size: 10.5, weight: FontWeight.w700, color: t.text)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final state = ref.watch(familyAccessViewModelProvider);
    final currentUser = ref.watch(currentUserProvider).value;
    final canManageMembers = _canManageMembers(currentUser, state);
    final clientId = _resolvedClientId;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: PortalAppBar(
        title: 'Family Access',
        subtitle: (widget.clientName ?? '').trim().isNotEmpty
            ? widget.clientName!.trim()
            : null,
        actions: [
          if (clientId != null && canManageMembers)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: InkWell(
                  onTap: _showInviteDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: t.orange,
                      border: Border.all(
                        color: portalInkOn(t.orange),
                        width: 1.5,
                      ),
                    ),
                    child: Text(
                      '+ INVITE',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w800,
                        color: portalInkOn(t.orange),
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: clientId == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: BauhausEmptyState(
                  title: 'Client Context Required',
                  subtitle:
                      'Open Family Access from a specific client so the right records can be loaded.',
                  icon: Icons.person_search_rounded,
                ),
              ),
            )
          : RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: _loadFamilyMembers,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                    sliver: SliverList.list(
                      children: [
                        _buildHeroCard(t, state, canManageMembers),
                        const SizedBox(height: 12),
                        if (state.error != null) ...[
                          PortalNoticeBanner(message: state.error!),
                          const SizedBox(height: 12),
                        ],
                        if (state.isLoading && state.members.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: BauhausLoadingState()),
                          )
                        else if (state.members.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 28),
                            child: BauhausEmptyState(
                              title: 'No Family Members Yet',
                              subtitle: canManageMembers
                                  ? 'Invite a family member to give them controlled access to appointments, messages, approvals, and live updates.'
                                  : 'No family members have access for this client yet.',
                              icon: Icons.family_restroom_rounded,
                              actionLabel: canManageMembers
                                  ? 'Invite Family Member'
                                  : null,
                              onAction: canManageMembers
                                  ? _showInviteDialog
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                    sliver: SliverList.builder(
                      itemCount: state.members.length,
                      itemBuilder: (context, index) => _buildMemberCard(
                        t,
                        state.members[index],
                        canManageMembers: canManageMembers,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
