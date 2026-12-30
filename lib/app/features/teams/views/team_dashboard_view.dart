import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/team_models.dart';
import '../providers/team_providers.dart';

class TeamDashboardView extends StatelessWidget {
  const TeamDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _TeamDashboardViewBody(),
    );
  }
}

class _TeamDashboardViewBody extends ConsumerStatefulWidget {
  const _TeamDashboardViewBody();

  @override
  ConsumerState<_TeamDashboardViewBody> createState() =>
      _TeamDashboardViewBodyState();
}

class _TeamDashboardViewBodyState extends ConsumerState<_TeamDashboardViewBody>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeIn;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _filterIndex = 0; // 0 = ALL, 1 = ACTIVE, 2 = EMPTY

  @override
  void initState() {
    super.initState();
    debugPrint('TeamDashboardView: initState');
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _fadeIn = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      debugPrint('TeamDashboardView: Triggering initial loads');
      ref.read(teamViewModelProvider.notifier).loadMyTeams();
      ref.read(teamViewModelProvider.notifier).loadActiveBroadcasts();
      ref
          .read(teamViewModelProvider.notifier)
          .loadBroadcastHistory(silent: true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final viewModel = ref.watch(teamViewModelProvider);
    final isAdmin = ref.watch(userRoleProvider) == UserRole.admin;
    final currentUserId = ref.watch(userIdProvider);
    debugPrint(
      'TeamDashboardView: build (isLoading: ${viewModel.isLoading}, teams: ${viewModel.teams.length}, error: ${viewModel.errorMessage})',
    );

    final activeBroadcasts = viewModel.activeBroadcasts.where((b) {
      if (currentUserId == null) return true;
      return !b.acknowledgments.contains(currentUserId);
    }).toList();

    final totalMembers = viewModel.teams.fold<int>(
      0,
      (sum, team) => sum + team.members.length,
    );
    final filteredTeams = viewModel.teams.where((team) {
      if (_filterIndex == 1 && team.members.isEmpty) return false;
      if (_filterIndex == 2 && team.members.isNotEmpty) return false;
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      if (team.name.toLowerCase().contains(q)) return true;
      return team.members.any((m) => m.displayName.toLowerCase().contains(q));
    }).toList();

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Team coordination',
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: Icon(Icons.refresh, color: t.onPrimary, size: 22),
            onPressed: () {
              HapticFeedback.lightImpact();
              ref.read(teamViewModelProvider.notifier).loadMyTeams();
              ref.read(teamViewModelProvider.notifier).loadActiveBroadcasts();
              ref
                  .read(teamViewModelProvider.notifier)
                  .loadBroadcastHistory(silent: true);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: FadeTransition(
              opacity: _fadeIn,
              child: RefreshIndicator(
                color: t.lime,
                backgroundColor: t.panel,
                onRefresh: () async {
                  await ref.read(teamViewModelProvider.notifier).loadMyTeams();
                  await ref
                      .read(teamViewModelProvider.notifier)
                      .loadActiveBroadcasts();
                  await ref
                      .read(teamViewModelProvider.notifier)
                      .loadBroadcastHistory(silent: true);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    TextField(
                      controller: _searchController,
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w600,
                        color: t.text,
                      ),
                      onChanged: (v) => setState(() => _searchQuery = v.trim()),
                      decoration: InputDecoration(
                        hintText: 'SEARCH TEAM OR MEMBER...',
                        hintStyle: t.mono(
                          size: 11,
                          weight: FontWeight.w500,
                          color: t.muted,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          size: 18,
                          color: t.muted,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  Icons.close,
                                  size: 16,
                                  color: t.muted,
                                ),
                                onPressed: () => setState(() {
                                  _searchQuery = '';
                                  _searchController.clear();
                                }),
                              )
                            : null,
                        filled: true,
                        fillColor: t.card,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: t.line, width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: t.line, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: t.lime, width: 1.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TerminalKpiTile(
                            label: 'Teams',
                            value: '${viewModel.teams.length}',
                            accent: t.line,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TerminalKpiTile(
                            label: 'Members',
                            value: '$totalMembers',
                            accent: t.lime,
                            valueColor: t.lime,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TerminalKpiTile(
                            label: 'Alerts',
                            value: '${activeBroadcasts.length}',
                            accent: activeBroadcasts.isNotEmpty
                                ? t.error
                                : t.lime,
                            valueColor: activeBroadcasts.isNotEmpty
                                ? t.error
                                : t.lime,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildBroadcastPanel(
                      context,
                      viewModel,
                      activeBroadcasts,
                      isAdmin,
                    ),
                    const SizedBox(height: 14),
                    TerminalFilterBar(
                      labels: const ['ALL', 'ACTIVE', 'EMPTY'],
                      selectedIndex: _filterIndex,
                      onSelected: (i) => setState(() => _filterIndex = i),
                    ),
                    const SizedBox(height: 16),
                    TerminalSectionBar(
                      title: 'MY TEAMS',
                      trailing: '${filteredTeams.length} SHOWN',
                    ),
                    const SizedBox(height: 12),
                    if (viewModel.isLoading)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Column(
                          children: [
                            CircularProgressIndicator(
                              color: t.lime,
                              strokeWidth: 2.5,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'LOADING TEAMS...',
                              style: t.mono(
                                size: 10.5,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (viewModel.errorMessage != null &&
                        viewModel.teams.isEmpty)
                      TerminalNoticeBanner(
                        message: viewModel.errorMessage!,
                        isError: true,
                      )
                    else if (viewModel.teams.isEmpty)
                      _buildEmptyState(context)
                    else if (filteredTeams.isEmpty)
                      TerminalPanel(
                        color: t.card,
                        borderColor: t.line,
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No teams match your current filter.',
                          textAlign: TextAlign.center,
                          style: t.mono(
                            size: 11.5,
                            weight: FontWeight.w600,
                            color: t.muted,
                          ),
                        ),
                      )
                    else
                      for (var i = 0; i < filteredTeams.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _TeamCard(
                          team: filteredTeams[i],
                          index: i,
                          availableUsers: viewModel.availableUsers,
                          isAdmin: isAdmin,
                          onInvite: (teamId, email, role) async {
                            await ref
                                .read(teamViewModelProvider.notifier)
                                .inviteMember(teamId, email, role);
                            ref
                                .read(teamViewModelProvider.notifier)
                                .loadMyTeams();
                          },
                        ),
                      ],
                    if (isAdmin && viewModel.broadcastHistory.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      TerminalSectionBar(
                        title: 'EMERGENCY HISTORY',
                        trailing: '${viewModel.broadcastHistory.length} LOGS',
                        accent: t.orange,
                      ),
                      const SizedBox(height: 10),
                      for (final broadcast in viewModel.broadcastHistory) ...[
                        _HistoryTile(broadcast: broadcast),
                        const SizedBox(height: 8),
                      ],
                    ],
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
          if (isAdmin)
            TerminalBottomActionBar(
              child: TerminalActionButton(
                label: 'NEW TEAM',
                icon: Icons.add,
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  _showCreateTeamDialog(context);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBroadcastPanel(
    BuildContext context,
    dynamic viewModel,
    List<EmergencyBroadcast> broadcasts,
    bool isAdmin,
  ) {
    final t = TerminalTheme.forContext(context);
    final hasActive = broadcasts.isNotEmpty;
    final accent = hasActive ? t.error : t.lime;

    return TerminalPanel(
      color: t.card,
      borderColor: hasActive ? t.error : t.line,
      borderWidth: hasActive ? 1.5 : 1,
      stripeColor: accent,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                hasActive
                    ? Icons.warning_amber_rounded
                    : Icons.campaign_outlined,
                color: accent,
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasActive
                      ? 'ACTIVE EMERGENCY · ${broadcasts.length}'
                      : 'EMERGENCY BROADCASTS',
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: hasActive ? t.error : t.text,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              TerminalStatusChip(
                label: hasActive ? 'ALERT' : 'CLEAR',
                color: accent,
                showLed: true,
                fontSize: 9,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!hasActive)
            Text(
              'No active emergencies — all clear.',
              style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
            )
          else
            for (final b in broadcasts)
              _BroadcastTile(
                broadcast: b,
                onAcknowledge: () {
                  HapticFeedback.mediumImpact();
                  if (b.id != null) {
                    ref
                        .read(teamViewModelProvider.notifier)
                        .acknowledgeBroadcast(b.id!);
                  }
                },
              ),
          if (isAdmin) ...[
            const SizedBox(height: 10),
            TerminalActionButton(
              label: 'SEND EMERGENCY BROADCAST',
              icon: Icons.campaign,
              background: t.orange,
              height: 40,
              onPressed: () => _showEmergencyDialog(context, viewModel),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: t.orange,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NO TEAMS YET',
            style: t.display(
              size: 18,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tap the NEW TEAM button below to create your first coordination team.',
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  void _showCreateTeamDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        final dt = TerminalTheme.forContext(ctx);
        return _TerminalDialog(
          accentColor: dt.lime,
          title: 'CREATE NEW TEAM',
          titleIcon: Icons.groups_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _InputLabel('TEAM NAME'),
              const SizedBox(height: 6),
              _TerminalTextField(
                controller: nameCtrl,
                hint: 'e.g. Morning Shift Alpha',
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: 'CANCEL',
                      outlined: true,
                      height: 42,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalActionButton(
                      label: 'CREATE',
                      height: 42,
                      onPressed: () {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        HapticFeedback.mediumImpact();
                        ref
                            .read(teamViewModelProvider.notifier)
                            .createTeam(name);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEmergencyDialog(BuildContext context, dynamic viewModel) {
    final msgCtrl = TextEditingController();
    final teams = viewModel.teams as List<Team>;
    final selectedTeamIds = <String>{};
    if (teams.isNotEmpty && teams.first.id != null) {
      selectedTeamIds.add(teams.first.id!);
    }

    showDialog(
      context: context,
      builder: (ctx) {
        final dt = TerminalTheme.forContext(ctx);
        return _TerminalDialog(
          accentColor: dt.orange,
          title: 'EMERGENCY BROADCAST',
          titleIcon: Icons.warning_amber_rounded,
          child: StatefulBuilder(
            builder: (context, setS) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TerminalNoticeBanner(
                  label: 'ALERT',
                  isError: true,
                  message: 'This will notify all team members immediately.',
                ),
                const SizedBox(height: 14),
                const _InputLabel('MESSAGE'),
                const SizedBox(height: 6),
                _TerminalTextField(
                  controller: msgCtrl,
                  hint: 'Describe the emergency...',
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                const _InputLabel('TARGET TEAMS'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: teams.map((team) {
                    final teamId = team.id;
                    if (teamId == null) return const SizedBox.shrink();
                    final isSelected = selectedTeamIds.contains(teamId);
                    return Material(
                      color: isSelected ? dt.orange : dt.card,
                      child: InkWell(
                        onTap: () {
                          setS(() {
                            if (isSelected) {
                              if (selectedTeamIds.length > 1) {
                                selectedTeamIds.remove(teamId);
                              }
                            } else {
                              selectedTeamIds.add(teamId);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: isSelected ? dt.orange : dt.line,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            team.name.toUpperCase(),
                            style: dt.mono(
                              size: 10,
                              weight: FontWeight.w800,
                              color: isSelected
                                  ? terminalInkOn(dt.orange)
                                  : dt.text,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: 'CANCEL',
                        outlined: true,
                        height: 42,
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TerminalActionButton(
                        label: 'BROADCAST',
                        background: dt.orange,
                        height: 42,
                        onPressed: () async {
                          final msg = msgCtrl.text.trim();
                          if (msg.isEmpty) return;
                          HapticFeedback.heavyImpact();
                          try {
                            if (selectedTeamIds.isNotEmpty) {
                              await viewModel.sendBroadcast(
                                selectedTeamIds.toList(),
                                msg,
                                'alert',
                              );
                            }
                            if (context.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Emergency broadcast sent!',
                                    style: dt.mono(
                                      weight: FontWeight.w700,
                                      color: dt.onPrimary,
                                    ),
                                  ),
                                  backgroundColor: dt.lime,
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Failed to send broadcast: $e',
                                    style: dt.mono(
                                      weight: FontWeight.w700,
                                      color: terminalInkOn(dt.error),
                                    ),
                                  ),
                                  backgroundColor: dt.error,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Team Card
// ═══════════════════════════════════════════════════════════
class _TeamCard extends ConsumerStatefulWidget {
  final Team team;
  final int index;
  final bool isAdmin;
  final List<TeamMember> availableUsers;
  final Future<void> Function(String teamId, String email, String role)
  onInvite;

  const _TeamCard({
    required this.team,
    required this.index,
    required this.isAdmin,
    required this.availableUsers,
    required this.onInvite,
  });

  @override
  ConsumerState<_TeamCard> createState() => _TeamCardState();
}

class _TeamCardState extends ConsumerState<_TeamCard>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late AnimationController _ctrl;
  late Animation<double> _expandAnim;

  Color _accentFor(TerminalThemeContext t) {
    final accents = [t.lime, t.cobalt, t.orange];
    return accents[widget.index % accents.length];
  }

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _expandAnim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final accent = _accentFor(t);
    final members = widget.team.members;
    final activeCount = members.where((m) => m.status == 'active').length;
    final activeRatio = members.isEmpty ? 0.0 : activeCount / members.length;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _expanded = !_expanded);
              _expanded ? _ctrl.forward() : _ctrl.reverse();
            },
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: [
                      TerminalMonogramTile(
                        name: widget.team.name,
                        accent: accent,
                        filled: _expanded,
                        size: 42,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.team.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.display(
                                size: 15,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                TerminalStatusChip(
                                  label:
                                      '${members.length} MEMBER${members.length == 1 ? '' : 'S'}',
                                  color: accent,
                                  fontSize: 9,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                ),
                                if (members.isNotEmpty)
                                  Text(
                                    '$activeCount ACTIVE',
                                    style: t.mono(
                                      size: 9.5,
                                      weight: FontWeight.w700,
                                      color: t.muted,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (widget.isAdmin) ...[
                        IconButton(
                          tooltip: 'Edit team',
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: t.muted,
                          ),
                          onPressed: () => _showEditTeamDialog(context),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          tooltip: 'Archive team',
                          icon: Icon(
                            Icons.archive_outlined,
                            size: 18,
                            color: t.muted,
                          ),
                          onPressed: () => _showSquashConfirm(context),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          visualDensity: VisualDensity.compact,
                        ),
                        IconButton(
                          tooltip: 'Delete team',
                          icon: Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: t.error,
                          ),
                          onPressed: () => _showDeleteConfirm(context),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 220),
                        child: Icon(
                          Icons.keyboard_arrow_down,
                          color: t.text,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TerminalProgressBar(
                    value: activeRatio,
                    color: accent,
                    height: 4,
                  ),
                ],
              ),
            ),
          ),
          SizeTransition(
            sizeFactor: _expandAnim,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Divider(color: t.line, height: 1, thickness: 1),
                if (members.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'No members yet — invite someone below.',
                      style: t.mono(
                        size: 11,
                        weight: FontWeight.w500,
                        color: t.muted,
                      ),
                    ),
                  )
                else
                  ...members.map((m) => _MemberRow(member: m)),
                Material(
                  color: t.bg,
                  child: InkWell(
                    onTap: () => _showInviteDialog(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            color: accent,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.person_add,
                              color: terminalInkOn(accent),
                              size: 14,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'INVITE MEMBER',
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w800,
                              color: t.text,
                              letterSpacing: 0.9,
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.chevron_right, color: t.muted, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showInviteDialog(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final accent = _accentFor(t);
    String selectedRole = 'member';
    TeamMember? selectedUser;

    final existingUserIds = widget.team.members.map((m) => m.userId).toSet();
    final selectableUsers = widget.availableUsers
        .where((u) => !existingUserIds.contains(u.userId))
        .toList();

    showDialog(
      context: context,
      builder: (ctx) {
        final dt = TerminalTheme.forContext(ctx);
        return StatefulBuilder(
          builder: (ctx, setS) => _TerminalDialog(
            accentColor: accent,
            title: 'INVITE TO ${widget.team.name.toUpperCase()}',
            titleIcon: Icons.person_add_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _InputLabel('SELECT USER'),
                const SizedBox(height: 6),
                if (selectableUsers.isEmpty)
                  TerminalPanel(
                    color: dt.card,
                    borderColor: dt.line,
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'No available users to invite.',
                      style: dt.mono(size: 11.5, color: dt.muted),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: dt.card,
                      border: Border.all(color: dt.line, width: 1.5),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<TeamMember>(
                        isExpanded: true,
                        value: selectedUser,
                        hint: Text(
                          'Select an organization member',
                          style: dt.mono(size: 11.5, color: dt.muted),
                        ),
                        icon: Icon(Icons.keyboard_arrow_down, color: dt.text),
                        dropdownColor: dt.panel,
                        items: selectableUsers.map((user) {
                          final label = user.displayName.trim().isNotEmpty
                              ? user.displayName.trim()
                              : 'Team member';
                          return DropdownMenuItem<TeamMember>(
                            value: user,
                            child: Text(
                              label,
                              overflow: TextOverflow.ellipsis,
                              style: dt.mono(
                                size: 12,
                                weight: FontWeight.w600,
                                color: dt.text,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) => setS(() => selectedUser = val),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                const _InputLabel('ROLE'),
                const SizedBox(height: 8),
                TerminalFilterBar(
                  labels: const ['MEMBER', 'ADMIN', 'MANAGER'],
                  selectedIndex: const [
                    'member',
                    'admin',
                    'manager',
                  ].indexOf(selectedRole).clamp(0, 2),
                  onSelected: (i) {
                    setS(
                      () => selectedRole = const [
                        'member',
                        'admin',
                        'manager',
                      ][i],
                    );
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TerminalActionButton(
                        label: 'CANCEL',
                        outlined: true,
                        height: 42,
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TerminalActionButton(
                        label: 'SEND INVITE',
                        background: accent,
                        height: 42,
                        onPressed: () async {
                          if (selectedUser == null) return;
                          final email = selectedUser!.email;
                          if (email.isEmpty || !email.contains('@')) return;
                          final inviteeName =
                              selectedUser!.displayName.trim().isNotEmpty
                              ? selectedUser!.displayName.trim()
                              : 'team member';
                          HapticFeedback.mediumImpact();
                          Navigator.pop(ctx);
                          await widget.onInvite(
                            widget.team.id ?? '',
                            email,
                            selectedRole,
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Invite sent to $inviteeName',
                                  style: dt.mono(
                                    weight: FontWeight.w700,
                                    color: terminalInkOn(dt.cobalt),
                                  ),
                                ),
                                backgroundColor: dt.cobalt,
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEditTeamDialog(BuildContext context) {
    final nameCtrl = TextEditingController(text: widget.team.name);
    showDialog(
      context: context,
      builder: (ctx) {
        final dt = TerminalTheme.forContext(ctx);
        return _TerminalDialog(
          accentColor: dt.cobalt,
          title: 'EDIT TEAM',
          titleIcon: Icons.edit_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _InputLabel('TEAM NAME'),
              const SizedBox(height: 6),
              _TerminalTextField(
                controller: nameCtrl,
                hint: 'Enter team name...',
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: 'CANCEL',
                      outlined: true,
                      height: 42,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalActionButton(
                      label: 'SAVE',
                      background: dt.cobalt,
                      height: 42,
                      onPressed: () async {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        await ref
                            .read(teamViewModelProvider.notifier)
                            .updateTeam(widget.team.id!, name);
                        if (context.mounted) Navigator.pop(ctx);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteConfirm(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        final dt = TerminalTheme.forContext(ctx);
        return _TerminalDialog(
          accentColor: dt.error,
          title: 'DELETE TEAM',
          titleIcon: Icons.delete_outline,
          child: Column(
            children: [
              Text(
                'Are you sure you want to delete ${widget.team.name}?\nThis action cannot be undone.',
                style: dt.mono(
                  size: 11.5,
                  weight: FontWeight.w500,
                  color: dt.text,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: 'CANCEL',
                      outlined: true,
                      height: 42,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalActionButton(
                      label: 'DELETE',
                      background: dt.error,
                      height: 42,
                      onPressed: () async {
                        await ref
                            .read(teamViewModelProvider.notifier)
                            .deleteTeam(widget.team.id!);
                        if (context.mounted) Navigator.pop(ctx);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSquashConfirm(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        final dt = TerminalTheme.forContext(ctx);
        return _TerminalDialog(
          accentColor: dt.cobalt,
          title: 'SQUASH TEAM',
          titleIcon: Icons.archive_outlined,
          child: Column(
            children: [
              Text(
                'Squashing will archive ${widget.team.name}. It will be hidden from the active dashboard.',
                style: dt.mono(
                  size: 11.5,
                  weight: FontWeight.w500,
                  color: dt.text,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: 'CANCEL',
                      outlined: true,
                      height: 42,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TerminalActionButton(
                      label: 'SQUASH',
                      background: dt.cobalt,
                      height: 42,
                      onPressed: () async {
                        await ref
                            .read(teamViewModelProvider.notifier)
                            .squashTeam(widget.team.id!);
                        if (context.mounted) Navigator.pop(ctx);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Member Row — shows name only, never raw IDs or emails
// ═══════════════════════════════════════════════════════════
class _MemberRow extends StatelessWidget {
  final TeamMember member;

  const _MemberRow({required this.member});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final roleColor = switch (member.role) {
      'manager' => t.lime,
      'admin' => t.cobalt,
      _ => t.muted,
    };
    final isActive = member.status == 'active';
    final label = member.displayName.trim().isNotEmpty
        ? member.displayName.trim()
        : 'Pending invitation';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.line, width: 1)),
      ),
      child: Row(
        children: [
          Container(width: 6, height: 6, color: isActive ? t.lime : t.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: t.display(
                size: 13,
                weight: FontWeight.w700,
                color: t.text,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TerminalStatusChip(
            label: member.role,
            color: roleColor,
            fontSize: 9,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Broadcast Tiles
// ═══════════════════════════════════════════════════════════
class _HistoryTile extends StatelessWidget {
  final EmergencyBroadcast broadcast;

  const _HistoryTile({required this.broadcast});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final initiatorName = broadcast.initiatorName?.trim().isNotEmpty == true
        ? broadcast.initiatorName!.trim()
        : 'Admin';
    final ackCount = broadcast.acknowledgments.length;
    final dateStr =
        '${broadcast.createdAt.day}/${broadcast.createdAt.month} ${broadcast.createdAt.hour}:${broadcast.createdAt.minute.toString().padLeft(2, '0')}';

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.bg,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Icon(Icons.history, color: t.muted, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  broadcast.message,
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
                  'By $initiatorName · $dateStr',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TerminalStatusChip(
            label: '$ackCount ACK',
            color: t.lime,
            fontSize: 9,
          ),
        ],
      ),
    );
  }
}

class _BroadcastTile extends StatelessWidget {
  final EmergencyBroadcast broadcast;
  final VoidCallback onAcknowledge;

  const _BroadcastTile({required this.broadcast, required this.onAcknowledge});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: t.line, width: 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: t.error, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  broadcast.message,
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w600,
                    color: t.text,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  broadcast.type.toUpperCase(),
                  style: t.mono(
                    size: 9,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TerminalActionButton(
            label: 'ACK',
            background: t.error,
            expand: false,
            height: 32,
            onPressed: onAcknowledge,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// Shared Dialog Shell & Form Helpers
// ═══════════════════════════════════════════════════════════
class _TerminalDialog extends StatelessWidget {
  final Color accentColor;
  final String title;
  final IconData titleIcon;
  final Widget child;

  const _TerminalDialog({
    required this.accentColor,
    required this.title,
    required this.titleIcon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        decoration: BoxDecoration(
          color: t.panel,
          border: Border.all(color: accentColor, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              color: accentColor,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Icon(titleIcon, color: terminalInkOn(accentColor), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w800,
                        color: terminalInkOn(accentColor),
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.65,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InputLabel extends StatelessWidget {
  final String label;
  const _InputLabel(this.label);

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Text(
      label,
      style: t.mono(
        size: 10,
        weight: FontWeight.w800,
        color: t.muted,
        letterSpacing: 0.9,
      ),
    );
  }
}

class _TerminalTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int maxLines;

  const _TerminalTextField({
    required this.controller,
    required this.hint,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return TextField(
      controller: controller,
      autofocus: maxLines == 1,
      maxLines: maxLines,
      style: t.mono(size: 12.5, weight: FontWeight.w600, color: t.text),
      decoration: InputDecoration(
        filled: true,
        fillColor: t.card,
        hintText: hint,
        hintStyle: t.mono(size: 12, weight: FontWeight.w500, color: t.muted),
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
          borderSide: BorderSide(color: t.lime, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
      ),
    );
  }
}
