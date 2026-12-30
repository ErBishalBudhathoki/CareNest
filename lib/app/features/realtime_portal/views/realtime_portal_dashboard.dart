import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/client/providers/client_provider.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/family_access_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/messaging_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/realtime_tracking_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/service_confirmation_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/views/admin_family_management_view.dart';
import 'package:carenest/app/features/realtime_portal/views/admin_service_confirmations_view.dart';
import 'package:carenest/app/features/realtime_portal/views/appointment_timeline_view.dart';
import 'package:carenest/app/features/realtime_portal/views/live_tracking_view.dart';
import 'package:carenest/app/features/realtime_portal/views/messaging_audit_view.dart';
import 'package:carenest/app/features/realtime_portal/widgets/portal_widgets.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Real-Time Client Portal dashboard connected to live backend data,
/// redesigned on the CareNest Dark Kinetic Terminal system.
class RealtimePortalDashboard extends ConsumerStatefulWidget {
  const RealtimePortalDashboard({super.key});

  @override
  ConsumerState<RealtimePortalDashboard> createState() =>
      _RealtimePortalDashboardState();
}

class _RealtimePortalDashboardState
    extends ConsumerState<RealtimePortalDashboard> {
  String? _loadedOrgId;
  String? _activeClientId;
  String? _activeClientName;
  String? _activeClientEmail;
  String? _userIdentifier;
  String? _userName;
  UserRole? _userRole;
  bool _isFetching = false;
  DateTime? _lastSyncedAt;

  static const List<_PortalModule> _modules = [
    _PortalModule(
      title: 'Live Insights',
      description: 'Real-time worker GPS & shift telemetry.',
      route: Routes.liveTracking,
      icon: Icons.sensors_rounded,
      accentKey: _AccentKey.lime,
    ),
    _PortalModule(
      title: 'Appointment Timeline',
      description: 'Scheduled care blocks & transit progression.',
      route: Routes.appointmentTimeline,
      icon: Icons.schedule_rounded,
      accentKey: _AccentKey.cobalt,
    ),
    _PortalModule(
      title: 'Secure Messaging',
      description: 'Encrypted care team & family threads.',
      route: Routes.secureMessaging,
      icon: Icons.forum_rounded,
      accentKey: _AccentKey.orange,
    ),
    _PortalModule(
      title: 'Service Confirmation',
      description: 'NDIS shift sign-off & task verification.',
      route: Routes.serviceConfirmation,
      icon: Icons.fact_check_rounded,
      accentKey: _AccentKey.orange,
    ),
    _PortalModule(
      title: 'Family Access',
      description: 'Guardian permissions & portal invites.',
      route: Routes.familyManagement,
      icon: Icons.family_restroom_rounded,
      accentKey: _AccentKey.cobalt,
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final orgId = ref.read(app_providers.organizationIdProvider);
      if (orgId != null && orgId.isNotEmpty) {
        _initializeDashboard(orgId);
      }
    });
  }

  Future<void> _initializeDashboard(
    String organizationId, {
    bool force = false,
  }) async {
    if (_isFetching && !force) return;
    if (!force && _loadedOrgId == organizationId && _userIdentifier != null) {
      return;
    }

    _isFetching = true;
    _loadedOrgId = organizationId;

    try {
      final prefs = ref.read(app_providers.sharedPreferencesProvider);
      await prefs.init();

      final userId = prefs.getUserId();
      final userEmail = prefs.getUserEmail();
      _userName = prefs.getName();
      _userRole = prefs.getRole();
      _userIdentifier = (userId != null && userId.isNotEmpty)
          ? userId
          : (userEmail != null && userEmail.isNotEmpty ? userEmail : null);

      final apiMethod = ref.read(app_providers.apiMethodProvider);
      if (userEmail != null && (_userName == null || _userName!.isEmpty)) {
        try {
          final initData = await apiMethod.getInitData(userEmail);
          if (initData is Map<String, dynamic>) {
            final firstName = initData['firstName'] ?? '';
            final lastName = initData['lastName'] ?? '';
            _userName = '$firstName $lastName'.trim();
            if (_userName!.isNotEmpty) {
              await prefs.setString('First LastName', _userName!);
            }
          }
        } catch (e) {
          debugPrint('Error resolving user name from initData: $e');
        }
      }

      await ref
          .read(clientProvider.notifier)
          .fetchClientsByOrganization(organizationId);

      final clients = ref
          .read(clientProvider)
          .clients
          .where((client) => client.id != null && client.id!.isNotEmpty)
          .toList();

      if (clients.isEmpty) {
        _activeClientId = null;
        _activeClientName = null;
        _activeClientEmail = null;
      } else {
        final selectedClient = clients.firstWhere(
          (client) => client.id == _activeClientId,
          orElse: () => clients.first,
        );
        _activeClientId = selectedClient.id;
        _activeClientName = selectedClient.displayName;
        _activeClientEmail = selectedClient.clientEmail;
      }

      final isAdmin = _userRole == UserRole.admin;
      final preloadTasks = <Future<void>>[
        ref
            .read(serviceConfirmationViewModelProvider.notifier)
            .getChecklistTemplate(serviceType: 'home_care'),
      ];

      final conversationUserId = isAdmin ? _activeClientId : _userIdentifier;
      if (conversationUserId != null && conversationUserId.isNotEmpty) {
        preloadTasks.add(
          ref
              .read(messagingViewModelProvider.notifier)
              .getUserConversations(userId: conversationUserId),
        );
      }

      if (_activeClientId != null) {
        preloadTasks.addAll([
          ref
              .read(familyAccessViewModelProvider.notifier)
              .getFamilyMembers(clientId: _activeClientId!),
          ref
              .read(familyAccessViewModelProvider.notifier)
              .getAccessLog(clientId: _activeClientId!),
        ]);
      }

      await Future.wait(preloadTasks);

      String? appointmentId;
      final conversations = ref.read(messagingViewModelProvider).conversations;
      if (conversations.isNotEmpty &&
          conversations.first.appointmentId.isNotEmpty) {
        appointmentId = conversations.first.appointmentId;
      }
      if (appointmentId == null && _activeClientId != null) {
        try {
          final dashboard = await apiMethod.getClientDashboard(
            clientId: _activeClientId!,
          );
          final today = dashboard['data']?['todayAppointments'];
          if (dashboard['success'] == true &&
              today is List &&
              today.isNotEmpty) {
            final first = today.first;
            if (first is Map && first['appointmentId'] != null) {
              appointmentId = first['appointmentId'].toString();
            }
          }
        } catch (e) {
          debugPrint('Error resolving active appointment: $e');
        }
      }

      if (appointmentId != null && appointmentId.isNotEmpty) {
        await Future.wait([
          ref
              .read(realtimeTrackingViewModelProvider.notifier)
              .getLiveTracking(appointmentId: appointmentId),
          ref
              .read(serviceConfirmationViewModelProvider.notifier)
              .getConfirmation(appointmentId: appointmentId),
        ]);
      }

      _lastSyncedAt = DateTime.now();
    } finally {
      _isFetching = false;
      if (mounted) {
        setState(() {});
      }
    }
  }

  Color _resolveAccent(TerminalThemeContext t, _AccentKey key) {
    switch (key) {
      case _AccentKey.lime:
        return t.lime;
      case _AccentKey.cobalt:
        return t.cobalt;
      case _AccentKey.orange:
        return t.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final organizationId = ref.watch(app_providers.organizationIdProvider);
    final clientState = ref.watch(clientProvider);
    final trackingState = ref.watch(realtimeTrackingViewModelProvider);
    final messagingState = ref.watch(messagingViewModelProvider);
    final serviceState = ref.watch(serviceConfirmationViewModelProvider);
    final familyState = ref.watch(familyAccessViewModelProvider);

    if (organizationId != null &&
        organizationId.isNotEmpty &&
        _loadedOrgId != organizationId &&
        !_isFetching) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _initializeDashboard(organizationId);
        }
      });
    }

    final metrics = _buildLiveMetrics(
      t,
      trackingState: trackingState,
      messagingState: messagingState,
      serviceState: serviceState,
      familyState: familyState,
    );

    final moduleTiles = _buildModuleTiles(
      t,
      trackingState: trackingState,
      messagingState: messagingState,
      serviceState: serviceState,
      familyState: familyState,
    );

    final activityEntries = _buildActivityEntries(
      t,
      trackingState: trackingState,
      messagingState: messagingState,
      serviceState: serviceState,
      familyState: familyState,
    );

    final hasAnyData =
        trackingState.liveLocation != null ||
        trackingState.activeSession != null ||
        trackingState.appointmentStatus != null ||
        messagingState.conversations.isNotEmpty ||
        messagingState.unreadCount > 0 ||
        serviceState.confirmation != null ||
        serviceState.checklist.isNotEmpty ||
        familyState.members.isNotEmpty ||
        familyState.auditLogs.isNotEmpty ||
        familyState.pendingInvitation != null;

    final isLoading =
        (clientState.isLoading ||
            trackingState.isLoading ||
            messagingState.isLoading ||
            serviceState.isLoading ||
            familyState.isLoading ||
            _isFetching) &&
        !hasAnyData;

    final error = _firstMeaningfulError([
      clientState.error,
      trackingState.error,
      messagingState.error,
      serviceState.error,
      familyState.error,
    ]);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: PortalAppBar(
        title: 'Realtime Portal',
        actions: organizationId != null && organizationId.isNotEmpty
            ? [
                IconButton(
                  icon: Icon(Icons.refresh_rounded, color: t.onPrimary),
                  tooltip: 'Refresh',
                  onPressed: () =>
                      _initializeDashboard(organizationId, force: true),
                ),
              ]
            : null,
      ),
      body: organizationId == null || organizationId.isEmpty
          ? _buildMissingOrganizationState()
          : isLoading
          ? const Center(child: BauhausLoadingState())
          : RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: () =>
                  _initializeDashboard(organizationId, force: true),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (error != null) ...[
                            PortalNoticeBanner(message: error),
                            const SizedBox(height: 12),
                          ],
                          _buildContextStrip(t, clientState),
                          const SizedBox(height: 12),
                          _buildCommandDeck(
                            t,
                            metrics: metrics,
                            hasLiveSignal: trackingState.liveLocation != null,
                          ),
                          const SizedBox(height: 18),
                          PortalSectionBar(
                            title: 'Module Control',
                            trailing: '${moduleTiles.length} WORKFLOWS',
                            accent: t.lime,
                          ),
                          const SizedBox(height: 10),
                          _buildModuleMatrix(t, moduleTiles),
                          const SizedBox(height: 18),
                          PortalSectionBar(
                            title: 'Activity Ledger',
                            trailing: 'LATEST PLATFORM EVENTS',
                            accent: t.lime,
                          ),
                          const SizedBox(height: 10),
                          _buildActivityLedger(t, activityEntries),
                          if (_activeClientId == null &&
                              !clientState.isLoading) ...[
                            const SizedBox(height: 14),
                            _buildClientHint(t, organizationId),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildMissingOrganizationState() {
    return Center(
      child: BauhausEmptyState(
        title: 'Organization Context Missing',
        message:
            'Realtime portal needs organization context before loading live services.',
        icon: Icons.domain_disabled_rounded,
        actionLabel: 'RETRY',
        onAction: () {
          final orgId = ref.read(app_providers.organizationIdProvider);
          if (orgId != null && orgId.isNotEmpty) {
            _initializeDashboard(orgId, force: true);
          }
        },
      ),
    );
  }

  Widget _buildContextStrip(TerminalThemeContext t, dynamic clientState) {
    final isAdmin = _userRole == UserRole.admin;
    final operatorLabel = (_userName != null && _userName!.trim().isNotEmpty)
        ? _userName!.trim().toUpperCase()
        : 'OPERATOR';
    final roleLabel = _userRole != null
        ? _humanize(_userRole!.name).toUpperCase()
        : 'UNKNOWN';
    final syncStamp = _lastSyncedAt != null
        ? 'SYNC ${DateFormat('HH:mm:ss').format(_lastSyncedAt!.toLocal())}'
        : 'AUTO-SYNC';

    return PortalContextStrip(
      label: 'Insights Client',
      title: _activeClientName ?? 'Not selected',
      onSwitch: isAdmin ? () => _showClientSelector(context) : null,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'OPERATOR: $operatorLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(width: 6, height: 6, color: t.lime),
              const SizedBox(width: 5),
              Text(
                'ROLE: $roleLabel',
                style: t.mono(size: 10, weight: FontWeight.w800, color: t.text),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  isAdmin && _loadedOrgId != null
                      ? 'ORG SYNCED • ${clientState.clients.length} CLIENTS'
                      : 'BACKEND REALTIME CONNECTED',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 9,
                    weight: FontWeight.w600,
                    color: t.muted,
                  ),
                ),
              ),
              Text(
                syncStamp,
                style: t
                    .mono(size: 9, weight: FontWeight.w700, color: t.lime)
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showClientSelector(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (_) => Consumer(
        builder: (context, ref, _) {
          final t = TerminalTheme.forContext(context);
          final clientState = ref.watch(clientProvider);
          final clients = clientState.clients
              .where((c) => c.id != null && c.id!.isNotEmpty)
              .toList();

          return Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.72,
            ),
            decoration: BoxDecoration(
              color: t.panel,
              border: Border(top: BorderSide(color: t.lime, width: 2)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border(
                      bottom: BorderSide(color: t.line, width: 1.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(width: 4, height: 20, color: t.lime),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'SELECT CLIENT',
                          style: t.display(
                            size: 16,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.refresh_rounded, color: t.text),
                        onPressed: () {
                          if (_loadedOrgId != null) {
                            ref
                                .read(clientProvider.notifier)
                                .fetchClientsByOrganization(_loadedOrgId!);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                if (clientState.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: BauhausLoadingState(),
                  )
                else if (clients.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                      'No clients found for this organization.',
                      style: t.mono(size: 12, color: t.muted),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: clients.length,
                      separatorBuilder: (_, _) =>
                          Divider(color: t.line, height: 1),
                      itemBuilder: (context, index) {
                        final client = clients[index];
                        final isSelected = client.id == _activeClientId;

                        return Material(
                          color: isSelected ? t.primaryContainer : t.panel,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _activeClientId = client.id;
                                _activeClientName = client.displayName;
                                _activeClientEmail = client.clientEmail;
                              });
                              Navigator.pop(context);
                              if (_loadedOrgId != null) {
                                _initializeDashboard(
                                  _loadedOrgId!,
                                  force: true,
                                );
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  PortalMonogramTile(
                                    name: client.displayName,
                                    accent: isSelected ? t.lime : t.cobalt,
                                    filled: isSelected,
                                    size: 38,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          client.displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: t.display(
                                            size: 14,
                                            weight: isSelected
                                                ? FontWeight.w800
                                                : FontWeight.w700,
                                            color: isSelected
                                                ? t.onPrimaryContainer
                                                : t.text,
                                          ),
                                        ),
                                        if (client.clientEmail
                                            .trim()
                                            .isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            client.clientEmail,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: t.mono(
                                              size: 10,
                                              weight: FontWeight.w500,
                                              color: isSelected
                                                  ? t.onPrimaryContainer
                                                        .withValues(alpha: 0.78)
                                                  : t.muted,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    PortalStatusChip(
                                      label: 'ACTIVE',
                                      color: t.lime,
                                      filled: true,
                                      fontSize: 9,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCommandDeck(
    TerminalThemeContext t, {
    required List<_PortalMetric> metrics,
    required bool hasLiveSignal,
  }) {
    final gridMetrics = metrics.take(4).toList();
    final incidentMetric = metrics.length > 4 ? metrics[4] : null;

    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                Icon(Icons.radar_rounded, color: t.lime, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'COMMAND DECK',
                    style: t.display(
                      size: 14,
                      weight: FontWeight.w800,
                      color: t.text,
                      letterSpacing: 0.9,
                    ),
                  ),
                ),
                PortalStatusChip(
                  label: hasLiveSignal ? 'LIVE FEED' : 'SYNCED',
                  color: hasLiveSignal ? t.lime : t.cobalt,
                  showLed: true,
                  fontSize: 9,
                ),
              ],
            ),
          ),
          Divider(color: t.line, height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 680 ? 4 : 2;
                    const spacing = 8.0;
                    final tileWidth =
                        (constraints.maxWidth - (columns - 1) * spacing) /
                        columns;

                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: [
                        for (final metric in gridMetrics)
                          SizedBox(
                            width: tileWidth,
                            child: PortalKpiTile(
                              label: metric.label,
                              value: metric.value,
                              detail: metric.detail,
                              accent: metric.accent,
                              valueColor: metric.highlightValue
                                  ? metric.accent
                                  : t.text,
                            ),
                          ),
                      ],
                    );
                  },
                ),
                if (incidentMetric != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(
                        color: incidentMetric.value == '0' ? t.line : t.orange,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          color: incidentMetric.value == '0'
                              ? t.muted
                              : t.orange,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                incidentMetric.label.toUpperCase(),
                                style: t.mono(
                                  size: 9,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                incidentMetric.detail,
                                style: t.mono(
                                  size: 10,
                                  weight: FontWeight.w500,
                                  color: t.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          incidentMetric.value,
                          style: t
                              .mono(
                                size: 22,
                                weight: FontWeight.w800,
                                color: incidentMetric.value == '0'
                                    ? t.text
                                    : t.orange,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleMatrix(
    TerminalThemeContext t,
    List<_PortalModuleTileData> modules,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900 ? 2 : 1;
        const spacing = 10.0;
        final cardWidth =
            (constraints.maxWidth - (columns - 1) * spacing) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final module in modules)
              SizedBox(width: cardWidth, child: _buildModuleCard(t, module)),
          ],
        );
      },
    );
  }

  Widget _buildModuleCard(
    TerminalThemeContext t,
    _PortalModuleTileData module,
  ) {
    final accent = _resolveAccent(t, module.module.accentKey);
    return Material(
      color: t.card,
      child: InkWell(
        onTap: () => _openModule(context, module.module.route),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: accent.withValues(
                                  alpha: t.isLight ? 0.14 : 0.16,
                                ),
                                border: Border.all(color: accent, width: 1),
                              ),
                              child: Icon(
                                module.module.icon,
                                color: accent,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    module.module.title.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.display(
                                      size: 14,
                                      weight: FontWeight.w800,
                                      color: t.text,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    module.module.description,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: t.display(
                                      size: 12,
                                      weight: FontWeight.w500,
                                      color: t.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            PortalStatusChip(
                              label: module.badgeLabel,
                              color: module.badgeColor,
                              fontSize: 9,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Divider(color: t.line, height: 1),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                module.detail.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 10,
                                  weight: FontWeight.w600,
                                  color: t.muted,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'OPEN →',
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w800,
                                color: t.lime,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActivityLedger(
    TerminalThemeContext t,
    List<_ActivityEntry> entries,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1.5),
      ),
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) Divider(color: t.line, height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(width: 6, height: 6, color: entries[i].accent),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 40,
                    child: Text(
                      entries[i].clockLabel,
                      style: t
                          .mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: t.muted,
                          )
                          .copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  PortalStatusChip(
                    label: entries[i].tag,
                    color: entries[i].accent,
                    fontSize: 8.5,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entries[i].detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 12,
                        weight: FontWeight.w600,
                        color: t.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    entries[i].relativeLabel,
                    style: t
                        .mono(size: 9, weight: FontWeight.w600, color: t.muted)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildClientHint(TerminalThemeContext t, String organizationId) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.orange.withValues(alpha: t.isLight ? 0.1 : 0.12),
        border: Border.all(color: t.orange, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.info_outline_rounded, color: t.orange, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NO CLIENT PROFILES RESOLVED',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.orange,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Family access metrics populate once clients are synced.',
                  style: t.display(
                    size: 12,
                    weight: FontWeight.w500,
                    color: t.text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PortalButton(
            label: 'SYNC',
            height: 36,
            background: t.orange,
            onPressed: () => _initializeDashboard(organizationId, force: true),
          ),
        ],
      ),
    );
  }

  void _openModule(BuildContext context, String route) {
    try {
      final isAdmin = _userRole == UserRole.admin;

      if (route == Routes.liveTracking) {
        final appointmentId =
            ref.read(realtimeTrackingViewModelProvider).activeAppointmentId ??
            ref
                .read(messagingViewModelProvider)
                .conversations
                .where((c) => c.appointmentId.isNotEmpty)
                .map((c) => c.appointmentId)
                .firstOrNull;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LiveTrackingView(appointmentId: appointmentId),
          ),
        );
        return;
      }

      if (isAdmin) {
        if (route == Routes.secureMessaging) {
          if (_requireActiveClient(context)) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => MessagingAuditView(
                clientId: _activeClientId!,
                clientName: _activeClientName ?? 'Client',
                clientEmail: _activeClientEmail,
              ),
            ),
          );
          return;
        }
        if (route == Routes.appointmentTimeline) {
          if (_requireActiveClient(context)) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AppointmentTimelineView(
                clientId: _activeClientId!,
                clientName: _activeClientName ?? 'Client',
                clientEmail: _activeClientEmail,
              ),
            ),
          );
          return;
        }
        if (route == Routes.familyManagement) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  AdminFamilyManagementView(clientId: _activeClientId ?? ''),
            ),
          );
          return;
        }
        if (route == Routes.serviceConfirmation) {
          if (_requireActiveClient(context)) return;
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdminServiceConfirmationsView(
                clientId: _activeClientId!,
                clientName: _activeClientName ?? 'Client',
                clientEmail: _activeClientEmail,
              ),
            ),
          );
          return;
        }
      }

      if (route == Routes.familyManagement) {
        Navigator.pushNamed(
          context,
          route,
          arguments: {
            'clientId': _activeClientId,
            'clientName': _activeClientName,
            'clientEmail': _activeClientEmail,
          },
        );
        return;
      }

      if (route == Routes.appointmentTimeline) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AppointmentTimelineView(
              clientId: _activeClientId,
              clientName: _activeClientName,
              clientEmail: _activeClientEmail,
            ),
          ),
        );
        return;
      }

      Navigator.pushNamed(context, route);
    } catch (e) {
      debugPrint('Navigation error to $route: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Navigation to ${_humanize(route.replaceAll('/', ''))} failed: $e',
          ),
        ),
      );
    }
  }

  bool _requireActiveClient(BuildContext context) {
    if (_activeClientId != null && _activeClientId!.isNotEmpty) {
      return false;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please select a client in the context bar first.'),
      ),
    );
    return true;
  }

  List<_PortalMetric> _buildLiveMetrics(
    TerminalThemeContext t, {
    required RealtimeTrackingState trackingState,
    required MessagingState messagingState,
    required ServiceConfirmationState serviceState,
    required FamilyAccessState familyState,
  }) {
    final activeMembers = familyState.members
        .where((member) => member.status == 'active')
        .length;
    final pendingMembers =
        familyState.members
            .where((member) => member.status == 'pending')
            .length +
        (familyState.pendingInvitation != null ? 1 : 0);

    final checklistTotal = serviceState.checklist.length;
    final checklistDone = serviceState.checklist
        .where((item) => item.completed == true)
        .length;

    final status = trackingState.liveLocation?.status;

    return [
      _PortalMetric(
        label: 'Insights State',
        value: trackingState.liveLocation != null
            ? (status != null && status.isNotEmpty
                  ? _humanize(status).toUpperCase()
                  : 'ACTIVE')
            : 'IDLE',
        detail: trackingState.liveLocation != null
            ? 'Last ping ${_formatRelative(trackingState.liveLocation?.timestamp)}'
            : 'No active session',
        accent: t.lime,
        highlightValue: true,
      ),
      _PortalMetric(
        label: 'Conversations',
        value: messagingState.conversations.length.toString(),
        detail:
            '${messagingState.unreadCount} unread msg${messagingState.unreadCount == 1 ? '' : 's'}',
        accent: t.cobalt,
      ),
      _PortalMetric(
        label: 'Family Members',
        value: activeMembers.toString(),
        detail:
            '$pendingMembers pending invite${pendingMembers == 1 ? '' : 's'}',
        accent: t.orange,
      ),
      _PortalMetric(
        label: 'Checklist',
        value: checklistTotal == 0 ? '—' : '$checklistDone/$checklistTotal',
        detail: serviceState.confirmation != null
            ? 'Confirmed ${_formatRelative(serviceState.confirmation?.timestamp)}'
            : 'Awaiting signature',
        accent: t.lime,
      ),
      _PortalMetric(
        label: 'Incidents Logged',
        value: serviceState.incidents.length.toString(),
        detail: serviceState.incidents.isEmpty
            ? 'No incidents reported'
            : 'Review incident records before closure',
        accent: serviceState.incidents.isEmpty ? t.muted : t.orange,
      ),
    ];
  }

  List<_PortalModuleTileData> _buildModuleTiles(
    TerminalThemeContext t, {
    required RealtimeTrackingState trackingState,
    required MessagingState messagingState,
    required ServiceConfirmationState serviceState,
    required FamilyAccessState familyState,
  }) {
    final activeMembers = familyState.members
        .where((member) => member.status == 'active')
        .length;
    final pendingMembers =
        familyState.members
            .where((member) => member.status == 'pending')
            .length +
        (familyState.pendingInvitation != null ? 1 : 0);

    final checklistTotal = serviceState.checklist.length;
    final checklistDone = serviceState.checklist
        .where((item) => item.completed == true)
        .length;

    final latestLog = familyState.auditLogs.isNotEmpty
        ? (familyState.auditLogs.toList()
                ..sort((a, b) => b.timestamp.compareTo(a.timestamp)))
              .first
        : null;

    return [
      _PortalModuleTileData(
        module: _modules[0],
        badgeLabel: trackingState.liveLocation != null ? 'ACTIVE' : 'IDLE',
        detail: trackingState.liveLocation != null
            ? 'Ping ${_formatRelative(trackingState.liveLocation?.timestamp)}'
            : 'Awaiting worker location pings',
        badgeColor: trackingState.liveLocation != null ? t.lime : t.muted,
      ),
      _PortalModuleTileData(
        module: _modules[1],
        badgeLabel: trackingState.appointmentStatus != null
            ? '${_humanize(trackingState.appointmentStatus!.status)} • ${trackingState.appointmentStatus!.progress}%'
            : 'STANDBY',
        detail: messagingState.conversations.isNotEmpty
            ? '${messagingState.conversations.length} thread(s) linked'
            : 'No linked appointment conversation yet',
        badgeColor: trackingState.appointmentStatus != null
            ? t.cobalt
            : t.muted,
      ),
      _PortalModuleTileData(
        module: _modules[2],
        badgeLabel: messagingState.unreadCount > 0
            ? '${messagingState.unreadCount} UNREAD'
            : 'CLEAR',
        detail: messagingState.conversations.isNotEmpty
            ? '${messagingState.conversations.length} active thread(s) • ${_formatRelative(_latestConversation(messagingState.conversations)?.lastMessageAt)}'
            : 'Conversation channel not initialized',
        badgeColor: messagingState.unreadCount > 0 ? t.orange : t.lime,
      ),
      _PortalModuleTileData(
        module: _modules[3],
        badgeLabel: serviceState.confirmation != null ? 'VERIFIED' : 'PENDING',
        detail: checklistTotal > 0
            ? '$checklistDone/$checklistTotal tasks complete'
            : 'Checklist template awaiting sync',
        badgeColor: serviceState.confirmation != null ? t.lime : t.orange,
      ),
      _PortalModuleTileData(
        module: _modules[4],
        badgeLabel: '$activeMembers ACTIVE • $pendingMembers PENDING',
        detail: latestLog != null
            ? 'Audit: ${_humanize(latestLog.action)} ${_formatRelative(latestLog.timestamp)}'
            : 'No family access audit entries yet',
        badgeColor: activeMembers > 0 ? t.cobalt : t.orange,
      ),
    ];
  }

  List<_ActivityEntry> _buildActivityEntries(
    TerminalThemeContext t, {
    required RealtimeTrackingState trackingState,
    required MessagingState messagingState,
    required ServiceConfirmationState serviceState,
    required FamilyAccessState familyState,
  }) {
    final entries = <_ActivityEntry>[];

    if (trackingState.liveLocation != null) {
      final ts = trackingState.liveLocation!.timestamp;
      entries.add(
        _ActivityEntry(
          tag: 'GPS',
          detail:
              'Worker status: ${_humanize(trackingState.liveLocation?.status ?? 'active')}',
          clockLabel: _formatClock(ts),
          relativeLabel: _formatRelative(ts, compact: true),
          accent: t.lime,
        ),
      );
    }

    final latestConversation = _latestConversation(
      messagingState.conversations,
    );
    if (latestConversation != null) {
      final ts =
          latestConversation.lastMessageAt ?? latestConversation.createdAt;
      entries.add(
        _ActivityEntry(
          tag: 'MSG',
          detail: latestConversation.lastMessage?.isNotEmpty == true
              ? latestConversation.lastMessage!
              : 'Conversation thread active',
          clockLabel: _formatClock(ts),
          relativeLabel: _formatRelative(ts, compact: true),
          accent: t.cobalt,
        ),
      );
    }

    if (serviceState.confirmation != null) {
      final ts = serviceState.confirmation!.timestamp;
      entries.add(
        _ActivityEntry(
          tag: 'SIGN',
          detail:
              'Service confirmation ${_humanize(serviceState.confirmation!.status).toLowerCase()}',
          clockLabel: _formatClock(ts),
          relativeLabel: _formatRelative(ts, compact: true),
          accent: t.lime,
        ),
      );
    }

    if (familyState.pendingInvitation != null) {
      final ts = familyState.pendingInvitation!.invitedAt;
      final inviteeName = familyState.pendingInvitation!.name.trim().isNotEmpty
          ? familyState.pendingInvitation!.name.trim()
          : 'family member';
      entries.add(
        _ActivityEntry(
          tag: 'FAM',
          detail: 'Invite pending for $inviteeName',
          clockLabel: _formatClock(ts),
          relativeLabel: _formatRelative(ts, compact: true),
          accent: t.orange,
        ),
      );
    }

    if (familyState.auditLogs.isNotEmpty) {
      final latestLog =
          (familyState.auditLogs.toList()
                ..sort((a, b) => b.timestamp.compareTo(a.timestamp)))
              .first;
      entries.add(
        _ActivityEntry(
          tag: 'AUDIT',
          detail: _humanize(latestLog.action),
          clockLabel: _formatClock(latestLog.timestamp),
          relativeLabel: _formatRelative(latestLog.timestamp, compact: true),
          accent: t.orange,
        ),
      );
    }

    if (entries.isEmpty) {
      entries.add(
        _ActivityEntry(
          tag: 'SYS',
          detail: 'Waiting for realtime telemetry events',
          clockLabel: '--:--',
          relativeLabel: 'IDLE',
          accent: t.muted,
        ),
      );
    }

    return entries.take(6).toList();
  }

  MessageThread? _latestConversation(List<MessageThread> conversations) {
    MessageThread? latest;
    for (final conversation in conversations) {
      if (latest == null) {
        latest = conversation;
        continue;
      }
      final currentTime = conversation.lastMessageAt ?? conversation.createdAt;
      final latestTime = latest.lastMessageAt ?? latest.createdAt;
      if (currentTime.isAfter(latestTime)) {
        latest = conversation;
      }
    }
    return latest;
  }

  String? _firstMeaningfulError(List<String?> candidates) {
    for (final candidate in candidates) {
      if (candidate == null || candidate.trim().isEmpty) continue;
      if (candidate.toLowerCase().contains('not found')) continue;
      return candidate;
    }
    return null;
  }

  String _humanize(String raw) {
    if (raw.isEmpty) return 'Unknown';
    final cleaned = raw.replaceAll('_', ' ').trim();
    if (cleaned.isEmpty) return 'Unknown';
    return cleaned[0].toUpperCase() + cleaned.substring(1);
  }

  String _formatClock(DateTime? timestamp) {
    if (timestamp == null) return '--:--';
    return DateFormat('HH:mm').format(timestamp.toLocal());
  }

  String _formatRelative(DateTime? timestamp, {bool compact = false}) {
    if (timestamp == null) return compact ? '—' : 'No timestamp';
    final diff = DateTime.now().difference(timestamp.toLocal());
    if (diff.inMinutes < 1) return compact ? 'NOW' : 'Just now';
    if (diff.inHours < 1) {
      return compact ? '${diff.inMinutes}m' : '${diff.inMinutes}m ago';
    }
    if (diff.inDays < 1) {
      return compact ? '${diff.inHours}h' : '${diff.inHours}h ago';
    }
    if (diff.inDays < 7) {
      return compact ? '${diff.inDays}d' : '${diff.inDays}d ago';
    }
    return DateFormat('dd/MM').format(timestamp.toLocal());
  }
}

enum _AccentKey { lime, cobalt, orange }

class _PortalMetric {
  const _PortalMetric({
    required this.label,
    required this.value,
    required this.detail,
    required this.accent,
    this.highlightValue = false,
  });

  final String label;
  final String value;
  final String detail;
  final Color accent;
  final bool highlightValue;
}

class _PortalModule {
  const _PortalModule({
    required this.title,
    required this.description,
    required this.route,
    required this.icon,
    required this.accentKey,
  });

  final String title;
  final String description;
  final String route;
  final IconData icon;
  final _AccentKey accentKey;
}

class _PortalModuleTileData {
  const _PortalModuleTileData({
    required this.module,
    required this.badgeLabel,
    required this.detail,
    required this.badgeColor,
  });

  final _PortalModule module;
  final String badgeLabel;
  final String detail;
  final Color badgeColor;
}

class _ActivityEntry {
  const _ActivityEntry({
    required this.tag,
    required this.detail,
    required this.clockLabel,
    required this.relativeLabel,
    required this.accent,
  });

  final String tag;
  final String detail;
  final String clockLabel;
  final String relativeLabel;
  final Color accent;
}
