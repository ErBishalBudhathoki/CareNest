import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/family_access_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/client/providers/client_provider.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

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
    final state = ref.watch(familyAccessViewModelProvider);
    final textTheme = TerminalTheme.textTheme(context);
    final clientState = ref.watch(clientProvider);
    final client =
        clientState.clients.where((c) => c.id == widget.clientId).firstOrNull ??
        clientState.clients.firstOrNull;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'FAMILY ADMINISTRATION',
          style: textTheme.titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onPrimary,
            size: 24,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildClientHeader(client),
          Expanded(
            child: state.isLoading
                ? const Center(child: BauhausLoadingState())
                : _buildMembersList(state),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Theme.of(context).colorScheme.inverseSurface,
        foregroundColor: Theme.of(context).colorScheme.onInverseSurface,
        onPressed: () => _showAddMemberDialog(),
        icon: Icon(Icons.person_add_rounded),
        label: const Text(
          'ADD MEMBER',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildClientHeader(dynamic client) {
    final textTheme = TerminalTheme.textTheme(context);
    final String displayName =
        client?.displayName ??
        (widget.clientId.isNotEmpty ? widget.clientId : 'Participant');
    final String email = client?.clientEmail ?? '';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline,
            width: 1.5,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Managing Access For:',
            style: textTheme.labelSmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.6),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            displayName,
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: TerminalTheme.primary,
            ),
          ),
          if (email.isNotEmpty)
            Text(
              email,
              style: textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMembersList(FamilyAccessState state) {
    if (state.members.isEmpty) {
      return Center(
        child: BauhausEmptyState(
          title: 'No Family Members',
          message: 'This client has no family members linked yet.',
          icon: Icons.family_restroom_rounded,
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      itemCount: state.members.length,
      separatorBuilder: (_, _) => SizedBox(height: BauhausDesign.space3),
      itemBuilder: (context, index) {
        final member = state.members[index];
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline,
              width: 1.5,
            ),
            boxShadow: const [BauhausDesign.shadowHardSm],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            title: Text(
              member.name.isNotEmpty ? member.name : member.email,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (member.name.isNotEmpty) ...[
                  SizedBox(height: 2),
                  Text(
                    member.email,
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.6),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                SizedBox(height: 4),
                Row(
                  children: [
                    _buildBadge(
                      member.relationship.toUpperCase(),
                      TerminalTheme.secondary,
                    ),
                    SizedBox(width: 8),
                    _buildBadge(
                      member.status.toUpperCase(),
                      member.status == 'active'
                          ? TerminalTheme.success
                          : TerminalTheme.warning,
                    ),
                  ],
                ),
              ],
            ),
            trailing: IconButton(
              icon: Icon(
                Icons.delete_outline_rounded,
                color: TerminalTheme.error,
              ),
              onPressed: () => _confirmRemoveMember(member),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  void _showAddMemberDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
        ),
        title: const Text(
          'ADD FAMILY MEMBER',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedRelation,
              decoration: const InputDecoration(
                labelText: 'Relationship',
                border: OutlineInputBorder(),
              ),
              items: ['relative', 'guardian', 'friend', 'other']
                  .map(
                    (r) => DropdownMenuItem(
                      value: r,
                      child: Text(r.toUpperCase()),
                    ),
                  )
                  .toList(),
              onChanged: (val) => setState(() => _selectedRelation = val!),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'CANCEL',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: TerminalTheme.primary,
            ),
            onPressed: () {
              if (_emailController.text.isNotEmpty &&
                  _nameController.text.isNotEmpty) {
                final prefs = ref.read(app_providers.sharedPreferencesProvider);
                final invitedBy = prefs.getUserEmail() ?? 'admin@system.com';

                ref
                    .read(familyAccessViewModelProvider.notifier)
                    .inviteFamilyMember(
                      clientId: widget.clientId,
                      invitedBy: invitedBy,
                      email: _emailController.text,
                      name: _nameController.text,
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
                Navigator.pop(context);
              }
            },
            child: Text(
              'INVITE',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmRemoveMember(FamilyMember member) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'REMOVE MEMBER?',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          'Are you sure you want to remove access for ${member.email}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancelCaps),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(familyAccessViewModelProvider.notifier)
                  .updateMemberStatus(
                    clientId: widget.clientId,
                    memberId: member.id,
                    status: 'removed',
                  );
              Navigator.pop(context);
            },
            child: const Text(
              'REMOVE',
              style: TextStyle(
                color: TerminalTheme.error,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
