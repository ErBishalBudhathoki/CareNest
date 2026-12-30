import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/core/utils/permission_manager.dart';
import 'package:carenest/app/features/auth/services/session_timeout_service.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/realtime_portal/models/realtime_portal_models.dart';
import 'package:carenest/app/features/realtime_portal/repositories/realtime_portal_repository.dart';
import 'package:carenest/app/features/realtime_portal/views/secure_messaging_view.dart';
import 'package:carenest/app/features/requests/models/request_model.dart';
import 'package:carenest/app/features/requests/repositories/request_repository.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'client_appointment_view.dart';
import 'client_invoice_list_view.dart';
import 'client_portal_dashboard.dart';

class ClientDashboardView extends ConsumerStatefulWidget {
  final String? clientId;
  final bool isFamilyViewer;

  const ClientDashboardView({
    super.key,
    this.clientId,
    this.isFamilyViewer = false,
  });

  @override
  ConsumerState<ClientDashboardView> createState() =>
      _ClientDashboardViewState();
}

class _ClientDashboardViewState extends ConsumerState<ClientDashboardView> {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  int _currentIndex = 0;
  FamilyPermissions? _viewerPermissions;
  bool _permissionsFetched = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) {
        await PermissionManager.requestNotificationPermission(context);
        if (widget.isFamilyViewer && widget.clientId != null) {
          _loadMyPermissions();
        }
      }
    });
  }

  @override
  void didUpdateWidget(ClientDashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final needsReload =
        (widget.isFamilyViewer != oldWidget.isFamilyViewer ||
            widget.clientId != oldWidget.clientId) &&
        widget.isFamilyViewer &&
        widget.clientId != null;
    if (needsReload) {
      _permissionsFetched = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadMyPermissions();
      });
    }
  }

  Future<void> _loadMyPermissions() async {
    if (widget.clientId == null) return;
    try {
      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final repository = RealtimePortalRepository(apiMethod);
      final permissions = await repository.getMyFamilyPermissions(
        clientId: widget.clientId!,
      );
      debugPrint(
        'FAMILY PERMISSIONS: '
        'appointments=${permissions?.viewAppointments}, '
        'invoices=${permissions?.viewInvoices}, '
        'messages=${permissions?.viewMessages}, '
        'location=${permissions?.viewLocation}, '
        'manage=${permissions?.manageFamily}, '
        'feedback=${permissions?.approveServices}',
      );
      if (!mounted) return;
      setState(() {
        _viewerPermissions = permissions;
        _permissionsFetched = true;
      });
    } catch (e) {
      debugPrint('Error loading family permissions: $e');
      debugPrint('Stack: ${StackTrace.current}');
      if (!mounted) return;
      setState(() => _permissionsFetched = true);
    }
  }

  bool _canViewInvoices() =>
      !widget.isFamilyViewer || (_viewerPermissions?.viewInvoices ?? false);

  bool _canViewAppointments() =>
      !widget.isFamilyViewer || (_viewerPermissions?.viewAppointments ?? false);

  bool _canViewMessages() =>
      !widget.isFamilyViewer || (_viewerPermissions?.viewMessages ?? false);

  @override
  Widget build(BuildContext context) {
    final viewerPermissions = widget.isFamilyViewer ? _viewerPermissions : null;
    final showInvoices = _canViewInvoices();
    final showAppointments = _canViewAppointments() || !_permissionsFetched;
    final showMessages = _canViewMessages();

    final pages = <Widget>[
      ClientPortalDashboardBody(
        clientId: widget.clientId,
        showHeroHeader: false,
        useSafeArea: false,
        isFamilyViewer: widget.isFamilyViewer,
        viewerPermissions: viewerPermissions,
        footer: widget.isFamilyViewer
            ? null
            : _buildDeleteAccountFooter(context),
      ),
    ];

    if (showInvoices) {
      pages.add(ClientInvoiceListView(isFamilyViewer: widget.isFamilyViewer));
    }

    if (showAppointments) {
      pages.add(
        ClientAppointmentView(
          clientId: widget.clientId,
          isFamilyViewer: widget.isFamilyViewer,
        ),
      );
    }

    if (showMessages) {
      pages.add(const SecureMessagingView(userType: 'client', embedded: true));
    }

    final headerTitle = widget.isFamilyViewer
        ? 'FAMILY DASHBOARD'
        : 'CLIENT DASHBOARD';
    final headerSubtitle = widget.isFamilyViewer
        ? 'View your loved one\'s care updates'
        : 'Manage services, invoices, and appointments';

    return Scaffold(
      backgroundColor: t.bg,
      body: Column(
        children: [
          ClientPortalHeader(
            title: headerTitle,
            subtitle: headerSubtitle,
            onLogout: () async {
              await SessionTimeoutService().logoutAndClearSession(
                reason: 'manual_logout_from_client_portal',
              );
              if (!context.mounted) return;
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil(Routes.login, (route) => false);
            },
          ),
          Expanded(
            child: _currentIndex < pages.length
                ? pages[_currentIndex]
                : pages[0],
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(
        context,
        showInvoices: showInvoices,
        showAppointments: showAppointments,
        showMessages: showMessages,
      ),
    );
  }

  Widget _buildDeleteAccountFooter(BuildContext context) {
    final theme = TerminalTheme.forContext(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TerminalActionButton(
        label: 'Delete Account',
        icon: Icons.delete_forever_outlined,
        background: theme.error,
        foreground: terminalInkOn(theme.error),
        onPressed: () => _showDeleteAccountConfirmation(context, ref),
      ),
    );
  }

  Widget _buildBottomNav(
    BuildContext context, {
    required bool showInvoices,
    required bool showAppointments,
    required bool showMessages,
  }) {
    final theme = TerminalTheme.forContext(context);
    final entries = <_NavEntry>[
      const _NavEntry(
        icon: Icons.home_outlined,
        activeIcon: Icons.home,
        label: 'Home',
      ),
    ];

    if (showInvoices) {
      entries.add(
        const _NavEntry(
          icon: Icons.receipt_long_outlined,
          activeIcon: Icons.receipt_long,
          label: 'Invoices',
        ),
      );
    }

    if (showAppointments) {
      entries.add(
        const _NavEntry(
          icon: Icons.calendar_today_outlined,
          activeIcon: Icons.calendar_today,
          label: 'Shifts',
        ),
      );
    }

    if (showMessages) {
      entries.add(
        const _NavEntry(
          icon: Icons.chat_bubble_outline,
          activeIcon: Icons.chat_bubble,
          label: 'Messages',
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.panel,
        border: Border(top: BorderSide(color: theme.line, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) Container(width: 1, color: theme.line),
                Expanded(
                  child: _buildNavItem(
                    context: context,
                    entry: entries[i],
                    index: i,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required _NavEntry entry,
    required int index,
  }) {
    final isSelected = _currentIndex == index;
    final theme = TerminalTheme.forContext(context);
    final fg = isSelected ? theme.onPrimary : theme.muted;

    return Material(
      color: isSelected ? theme.lime : Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _currentIndex = index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected ? entry.activeIcon : entry.icon,
                color: fg,
                size: 21,
              ),
              const SizedBox(height: 4),
              Text(
                entry.label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.mono(
                  size: 9.5,
                  weight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteAccountConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        bool isLoading = false;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final theme = TerminalTheme.forContext(context);
            return BauhausDialog(
              tone: BauhausDialogTone.danger,
              icon: Icons.warning_amber_rounded,
              title: const Text('DELETE ACCOUNT'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Are you sure you want to start account deletion?',
                    style: theme.display(
                      size: 15,
                      weight: FontWeight.w700,
                      color: theme.text,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const TerminalNoticeBanner(
                    isError: false,
                    label: '90 DAYS',
                    message:
                        'After approval, your account is deactivated and records required for payroll, tax, audit, and care obligations are retained for up to 90 days before permanent deletion.',
                  ),
                ],
              ),
              actions: [
                if (!isLoading)
                  TerminalActionButton(
                    label: 'Cancel',
                    outlined: true,
                    expand: false,
                    height: 40,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                TerminalActionButton(
                  label: isLoading ? 'Submitting...' : 'Submit Request',
                  expand: false,
                  height: 40,
                  isLoading: isLoading,
                  background: theme.error,
                  foreground: terminalInkOn(theme.error),
                  onPressed: isLoading
                      ? null
                      : () async {
                          setDialogState(() => isLoading = true);
                          try {
                            final orgId = ref.read(
                              app_providers.organizationIdProvider,
                            );
                            final currentUser =
                                FirebaseAuth.instance.currentUser;

                            if (orgId == null ||
                                orgId.isEmpty ||
                                currentUser == null) {
                              throw Exception(
                                'Missing organization or user context',
                              );
                            }

                            final request = RequestModel(
                              organizationId: orgId,
                              userId: currentUser.uid,
                              type: 'ACCOUNT_DELETION',
                              status: RequestStatus.pending,
                              details: {
                                'reason':
                                    'Client requested account deletion via portal with 90-day retention',
                                'retentionDays': 90,
                                'retentionReason':
                                    'Payroll, tax, audit, and care-service record obligations',
                                'deactivateOnApproval': true,
                                'requestedAt': DateTime.now().toIso8601String(),
                              },
                            );

                            await ref
                                .read(requestRepositoryProvider)
                                .createRequest(
                                  request,
                                  currentUser.email ?? '',
                                );

                            if (!context.mounted) return;
                            Navigator.of(dialogContext).pop();

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Deletion requested. After approval, the account is deactivated and required records are retained for up to 90 days before permanent deletion.',
                                  style: theme.mono(
                                    size: 11.5,
                                    color: terminalInkOn(theme.lime),
                                  ),
                                ),
                                backgroundColor: theme.lime,
                                behavior: SnackBarBehavior.floating,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.zero,
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!context.mounted) return;
                            setDialogState(() => isLoading = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Error: ${e.toString()}',
                                  style: theme.mono(
                                    size: 11.5,
                                    color: terminalInkOn(theme.error),
                                  ),
                                ),
                                backgroundColor: theme.error,
                                behavior: SnackBarBehavior.floating,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: BorderRadius.zero,
                                ),
                              ),
                            );
                          }
                        },
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _NavEntry {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavEntry({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Portal page header: title, supporting line and Logout.
///
/// Kept as its own widget so it can be pumped in isolation by widget tests.
class ClientPortalHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Future<void> Function() onLogout;

  const ClientPortalHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final bg = t.lime;
    final fg = t.onPrimary;
    final overlay = ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          border: Border(bottom: BorderSide(color: t.line, width: 2)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(Icons.shield_outlined, color: fg, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 16,
                          weight: FontWeight.w800,
                          color: fg,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w600,
                          color: fg.withValues(alpha: 0.82),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: fg.withValues(alpha: 0.5)),
                  ),
                  child: IconButton(
                    onPressed: onLogout,
                    tooltip: 'Logout',
                    icon: Icon(Icons.logout, color: fg, size: 19),
                    constraints: const BoxConstraints(
                      minWidth: 38,
                      minHeight: 38,
                    ),
                    padding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
