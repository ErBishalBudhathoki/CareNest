import 'dart:async';

import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/admin/command_desk/command_desk_launcher.dart';
import 'package:carenest/app/features/admin/command_desk/command_desk_registry.dart';
import 'package:carenest/app/features/admin/providers/admin_organization_provider.dart';
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/admin/setup_checklist/admin_setup_checklist.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/business/views/business_list_view.dart';
import 'package:carenest/app/features/client/views/add_client_details_view.dart';
import 'package:carenest/app/features/client/views/client_list_view.dart';
import 'package:carenest/app/features/expenses/views/quick_expense_capture_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/views/invoice_list_view.dart';
import 'package:carenest/app/features/notifications/providers/notification_provider.dart';
import 'package:carenest/app/features/notifications/views/notification_list_view.dart';
import 'package:carenest/app/features/settings/views/settings_view.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:persistent_bottom_nav_bar_v2/persistent_bottom_nav_bar_v2.dart';

/// Admin home rendered in the Dark Kinetic Terminal language
/// (Stitch: "Admin Dashboard (Dark Kinetic Terminal)").
///
/// Layout follows the design: terminal command header, BUSINESS OVERVIEW
/// telemetry strip with the setup progress, COMMAND DESK launcher row,
/// GET STARTED modules and the filterable QUICK ACTIONS matrix. Every
/// navigation target and data source from the previous dashboard is kept.
class AdminDashboardView extends ConsumerStatefulWidget {
  final String email;
  final Uint8List? photoData;
  final String? organizationId;
  final String? organizationName;
  final String? organizationCode;
  final PersistentTabController? controller;
  const AdminDashboardView({
    super.key,
    required this.email,
    this.photoData,
    this.organizationId,
    this.organizationName,
    this.organizationCode,
    this.controller,
  });
  @override
  _AdminDashboardViewControllerState createState() =>
      _AdminDashboardViewControllerState();
}

class _AdminDashboardViewControllerState
    extends ConsumerState<AdminDashboardView>
    with TickerProviderStateMixin {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  Map<String, dynamic> getInitialData = {};
  late final ApiMethod _apiMethod;
  final SharedPreferencesUtils _sharedPrefs = SharedPreferencesUtils();
  bool _isLoading = true;
  late AnimationController _headerAnimationController;
  late AnimationController _contentAnimationController;
  late AnimationController _statsAnimationController;
  late AnimationController _blinkController;
  final ScrollController _scrollController = ScrollController();
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  String _actionFilter = 'all';
  bool _setupExpanded = true;

  static const List<String> _quickActionIds = [
    'generate-invoices',
    'invoice-list',
    'ndis-claiming',
    'schedule',
    'client-list',
    'add-client',
    'requests-dashboard',
    'leave-tracker',
    'shift-exchange',
    'payroll-export',
  ];

  // Design accents per quick action: filter category, stripe colour, icon
  // colour and trailing affordance.
  Map<String, ({String cat, Color stripe, Color icon})>
  get _quickActionAccents => {
    'generate-invoices': (cat: 'billing', stripe: t.lime, icon: t.lime),
    'invoice-list': (cat: 'billing', stripe: t.lime, icon: t.text),
    'ndis-claiming': (cat: 'billing', stripe: t.cobalt, icon: t.cobalt),
    'schedule': (cat: 'ops', stripe: t.cobalt, icon: t.lime),
    'client-list': (cat: 'people', stripe: t.cobalt, icon: t.text),
    'add-client': (cat: 'people', stripe: t.lime, icon: t.lime),
    'requests-dashboard': (cat: 'ops', stripe: t.orange, icon: t.orange),
    'leave-tracker': (cat: 'people', stripe: t.lime, icon: t.text),
    'shift-exchange': (cat: 'ops', stripe: t.orange, icon: t.orange),
    'payroll-export': (cat: 'billing', stripe: t.orange, icon: t.text),
  };

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(apiMethodProvider);
    _headerAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _contentAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _statsAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _blinkController = AnimationController(duration: t.ledBlink, vsync: this)
      ..repeat(reverse: true);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _fetchInitialData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(notificationProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _headerAnimationController.dispose();
    _contentAnimationController.dispose();
    _statsAnimationController.dispose();
    _blinkController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchInitialData() async {
    try {
      await _sharedPrefs.init();
      // Background role re-sync to prevent/fix role regressions
      ref.read(userRoleProvider.notifier).refreshRole();

      final data = await _apiMethod.getInitData(widget.email);
      ref.read(invoicingEmailSetupProvider.notifier).check(widget.email);
      final organizationId = _resolveOrganizationId(data);
      if (!mounted) return;
      await ref
          .read(businessStatsProvider.notifier)
          .loadBusinessStats(organizationId);
      if (!mounted) return;

      setState(() {
        getInitialData = data;
        _isLoading = false;
      });
      ref.read(photoDataProvider.notifier).fetchPhotoData(widget.email);

      _headerAnimationController.forward();
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) _statsAnimationController.forward();
      });
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) _contentAnimationController.forward();
      });
    } catch (e) {
      debugPrint("Error fetching initial data: $e");
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshBusinessOverview() async {
    final organizationId = _resolveOrganizationId(getInitialData);
    await ref
        .read(businessStatsProvider.notifier)
        .loadBusinessStats(organizationId);
  }

  String? _resolveOrganizationId(dynamic initData) {
    final widgetOrgId = widget.organizationId?.trim();
    if (widgetOrgId != null && widgetOrgId.isNotEmpty) return widgetOrgId;

    final prefsOrgId = _sharedPrefs.getOrganizationId()?.trim();
    if (prefsOrgId != null && prefsOrgId.isNotEmpty) return prefsOrgId;

    if (initData is Map<String, dynamic>) {
      final dynamic orgId =
          initData['organizationId'] ??
          initData['orgId'] ??
          (initData['data'] is Map<String, dynamic>
              ? (initData['data'] as Map<String, dynamic>)['organizationId']
              : null);
      final parsed = orgId?.toString().trim();
      if (parsed != null && parsed.isNotEmpty) return parsed;
    }
    return null;
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? t.error : t.panel,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        margin: const EdgeInsets.all(16),
        elevation: 0,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _openScanInvoice() {
    final orgId = widget.organizationId;
    if (orgId == null || orgId.isEmpty) {
      _showSnackBar('Organization ID is required', isError: true);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuickExpenseCaptureView(
          adminEmail: widget.email,
          organizationId: orgId,
        ),
      ),
    );
  }

  void _openVoiceAssistant() {
    Navigator.of(context, rootNavigator: true).pushNamed(Routes.voiceAssistant);
  }

  String get _resolvedOrgId =>
      _resolveOrganizationId(getInitialData) ?? widget.organizationId ?? '';

  CommandDeskLaunchContext get _launchContext => CommandDeskLaunchContext(
    email: widget.email,
    organizationId: widget.organizationId,
    organizationName: widget.organizationName,
    organizationCode: widget.organizationCode,
  );

  Future<void> _navigateToAddClient() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddClientDetails()),
    );
    if (result == true) await _refreshBusinessOverview();
  }

  Future<void> _navigateToAddBusiness() async {
    final result = await Navigator.of(
      context,
      rootNavigator: true,
    ).pushNamed(Routes.addBusinessDetails);
    if (result == true) await _refreshBusinessOverview();
  }

  Future<void> _openQuickAction(CommandDeskItem item) async {
    await launchCommandDeskItem(
      context,
      ref,
      item: item,
      launchContext: _launchContext,
      organizationId: _resolvedOrgId,
    );
    if (!mounted) return;
    await _refreshBusinessOverview();
  }

  Future<void> _openSetupStep(AdminSetupStep step) async {
    final matches = buildCommandDeskItems().where((i) => i.id == step.itemId);
    if (matches.isEmpty) return;
    await openCommandDeskItem(context, matches.first, _launchContext);
    if (!mounted) return;
    ref.invalidate(adminOrganizationProvider(_resolvedOrgId));
    await ref.read(invoicingEmailSetupProvider.notifier).check(widget.email);
    await _refreshBusinessOverview();
  }

  Future<void> _openCommandDesk() async {
    HapticFeedback.selectionClick();
    await Navigator.of(context, rootNavigator: true).pushNamed(
      Routes.commandDesk,
      arguments: {
        'email': widget.email,
        'organizationId': widget.organizationId,
        'organizationName': widget.organizationName,
        'organizationCode': widget.organizationCode,
      },
    );
    if (!mounted) return;
    ref.invalidate(adminOrganizationProvider(_resolvedOrgId));
    await ref.read(invoicingEmailSetupProvider.notifier).check(widget.email);
  }

  Future<void> _navigateToInvoiceList() async {
    await Navigator.of(context).pushNamed(Routes.invoiceList);
    if (!mounted) return;
    await _refreshBusinessOverview();
  }

  Future<void> _navigateToBusinessList() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BusinessListView()),
    );
    if (!mounted) return;
    await _refreshBusinessOverview();
  }

  Future<void> _navigateToClientList() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ClientListView()),
    );
    if (!mounted) return;
    await _refreshBusinessOverview();
  }

  String get _displayName {
    final apiFirstName = getInitialData['firstName']?.toString().trim() ?? '';
    final apiLastName = getInitialData['lastName']?.toString().trim() ?? '';
    final storedName = _sharedPrefs.getName()?.trim() ?? '';
    if ('$apiFirstName $apiLastName'.trim().isNotEmpty) {
      return '$apiFirstName $apiLastName'.trim();
    }
    return storedName.isNotEmpty ? storedName : 'Test User';
  }

  String get _greeting {
    final hour = _now.hour;
    if (hour < 12) return 'GOOD MORNING';
    if (hour < 18) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }

  String get _clockText => [
    _now.hour,
    _now.minute,
    _now.second,
  ].map((v) => v.toString().padLeft(2, '0')).join(':');

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(businessStatsProvider).stats;
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 3, color: t.lime),
              ),
              const SizedBox(height: 12),
              Text(
                AppLocalizations.of(context)!.loadingDashboard.toUpperCase(),
                style: t.mono(size: 12, color: t.muted),
              ),
            ],
          ),
        ),
      );
    }

    final checklist = buildAdminSetupChecklist(
      org: ref.watch(adminOrganizationProvider(_resolvedOrgId)).value,
      emailState: ref.watch(invoicingEmailSetupProvider),
      totalClients: (stats['totalClients'] as num?)?.toInt() ?? 0,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      floatingActionButton: _VoiceFab(onTap: _openVoiceAssistant),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: t.lime,
          backgroundColor: t.panel,
          onRefresh: _refreshBusinessOverview,
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(stats),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: FadeTransition(
                    opacity: _contentAnimationController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildTelemetryStrip(),
                        const SizedBox(height: 12),
                        _buildMetricsGrid(stats),
                        const SizedBox(height: 12),
                        _buildOverviewPanel(stats, checklist),
                        const SizedBox(height: 12),
                        _buildCommandDeskRow(),
                        const SizedBox(height: 12),
                        _buildGetStarted(),
                        const SizedBox(height: 12),
                        _buildQuickActions(stats),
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

  // ---------------------------------------------------------------- header

  /// Design strip: "ADMIN TERMINAL • LIVE OPS" with the org ID and a
  /// blinking live LED, straight from the Stitch admin dashboard concept.
  Widget _buildTelemetryStrip() {
    final orgId = _resolvedOrgId;
    final idLabel = orgId.length >= 4
        ? orgId.substring(orgId.length - 4).toUpperCase()
        : orgId.toUpperCase();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          _BlinkDot(color: t.lime),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'ADMIN TERMINAL • LIVE OPS',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 11,
                weight: FontWeight.w700,
                letterSpacing: 1.2,
                color: t.text,
              ),
            ),
          ),
          Text(
            'ID: $idLabel',
            style: t.mono(size: 11, color: t.muted, letterSpacing: 0.8),
          ),
        ],
      ),
    );
  }

  /// Design 2×2 metric grid: sharp cards with an accent value and a status
  /// chip, wired to the real invoice-stats payload (no invented numbers).
  Widget _buildMetricsGrid(Map<String, dynamic> stats) {
    int pick(String key) => (stats[key] as num?)?.toInt() ?? 0;
    final totalClients = pick('totalClients');
    final totalInvoices = pick('totalInvoices');
    final pendingInvoices = pick('pendingInvoices');
    final revenue = (stats['totalRevenue'] ?? '\$0').toString();

    final cards = <_MetricCardData>[
      _MetricCardData(
        label: 'CLIENTS',
        value: '$totalClients',
        chip: 'ON FILE',
        icon: Icons.groups_2_outlined,
        accent: t.lime,
      ),
      _MetricCardData(
        label: 'INVOICES',
        value: '$totalInvoices',
        chip: 'TOTAL',
        icon: Icons.receipt_long,
        accent: t.text,
      ),
      _MetricCardData(
        label: 'PENDING',
        value: '$pendingInvoices',
        chip: pendingInvoices > 0 ? 'ACTION REQ' : 'CLEAR',
        icon: Icons.hourglass_top,
        accent: pendingInvoices > 0 ? t.orange : t.lime,
      ),
      _MetricCardData(
        label: 'REVENUE',
        value: revenue,
        chip: 'ALL TIME',
        icon: Icons.payments_outlined,
        accent: t.lime,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < cards.length; i += 2) ...[
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  data: cards[i],
                  onTap: i == 2
                      ? () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => InvoiceListView(
                              organizationId: _resolvedOrgId,
                              userEmail: widget.email,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: i + 1 < cards.length
                    ? _MetricCard(data: cards[i + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          if (i + 2 < cards.length) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildHeader(Map<String, dynamic> stats) {
    final scheme = Theme.of(context).colorScheme;
    final photo = ref.watch(photoDataProvider).photoData ?? widget.photoData;
    final unread = ref.watch(unreadNotificationCountProvider);
    final activeInvoices = (stats['activeInvoices'] as num?)?.toInt() ?? 0;
    final pendingInvoices = (stats['pendingInvoices'] as num?)?.toInt() ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(bottom: BorderSide(color: scheme.primary, width: 2)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: FadeTransition(
        opacity: _headerAnimationController,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Emblem(photoData: photo, blink: _blinkController),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: '$_greeting • ',
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: scheme.onSurfaceVariant,
                                ),
                                children: [
                                  TextSpan(
                                    text: _clockText,
                                    style: t.mono(
                                      size: 11,
                                      weight: FontWeight.w700,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _HeaderIconButton(
                            icon: Icons.qr_code_scanner,
                            onTap: _openScanInvoice,
                          ),
                          const SizedBox(width: 6),
                          _HeaderIconButton(
                            icon: Icons.notifications_none,
                            badge: unread > 0,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const NotificationListView(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _HeaderIconButton(
                            icon: Icons.settings,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => SettingsView(
                                  userEmail: widget.email,
                                  userName: _displayName,
                                  photoData:
                                      ref.watch(photoDataProvider).photoData ??
                                      widget.photoData,
                                  organizationId: widget.organizationId,
                                  organizationName: widget.organizationName,
                                  organizationCode: widget.organizationCode,
                                  currentDashboardRole: UserRole.admin,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _displayName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.display(
                          size: 24,
                          weight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(height: 1, color: scheme.outline),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  color: scheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 6, height: 6, color: scheme.surface),
                      const SizedBox(width: 6),
                      Text(
                        'ADMIN ACTIVE',
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                _StatusChip(label: '$activeInvoices ACTIVE', lime: true),
                const SizedBox(width: 6),
                _StatusChip(label: '$pendingInvoices PENDING', lime: false),
                const Spacer(),
                Material(
                  color: scheme.tertiary,
                  child: InkWell(
                    onTap: _openCommandDesk,
                    child: SizedBox(
                      width: 40,
                      height: 36,
                      child: Center(
                        child: Text(
                          '+',
                          style: t.display(
                            size: 20,
                            weight: FontWeight.w800,
                            color: scheme.onTertiary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------- overview

  Widget _buildOverviewPanel(
    Map<String, dynamic> stats,
    AdminSetupChecklist checklist,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final biz = (stats['activeBusinesses'] as num?)?.toInt() ?? 0;
    final clients = (stats['totalClients'] as num?)?.toInt() ?? 0;
    final invoices = (stats['totalInvoices'] as num?)?.toInt() ?? 0;
    final next = checklist.pending.isEmpty ? null : checklist.pending.first;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              border: Border(bottom: BorderSide(color: scheme.outline)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'BUSINESS OVERVIEW',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
                Text(
                  (widget.organizationName ?? 'CARENEST NDIS').toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w500,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _KpiTile(
                        label: 'BIZ',
                        value: '$biz',
                        sub: 'ACTIVE',
                        onTap: _navigateToBusinessList,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _KpiTile(
                        label: 'CLIENTS',
                        value: '$clients',
                        sub: 'TOTAL',
                        onTap: _navigateToClientList,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _KpiTile(
                        label: 'INVOICES',
                        value: '$invoices',
                        sub: 'READY',
                        highlight: true,
                        onTap: _navigateToInvoiceList,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    border: Border.all(color: scheme.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              color: checklist.isComplete
                                  ? scheme.primary
                                  : scheme.tertiary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                checklist.isComplete
                                    ? 'SETUP COMPLETE • ${checklist.total}/${checklist.total}'
                                    : 'FINISH SETUP • ${checklist.completedCount}/${checklist.total}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                for (var i = 0; i < checklist.total; i++) ...[
                                  Container(
                                    width: 10,
                                    height: 6,
                                    color: i < checklist.completedCount
                                        ? scheme.primary
                                        : scheme.outline,
                                  ),
                                  if (i != checklist.total - 1)
                                    const SizedBox(width: 4),
                                ],
                              ],
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => setState(
                                () => _setupExpanded = !_setupExpanded,
                              ),
                              icon: Icon(
                                _setupExpanded
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                size: 20,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (next != null)
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _openSetupStep(next),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'NEXT: ${next.title.toUpperCase()}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: t.mono(
                                            size: 11,
                                            weight: FontWeight.w700,
                                            color: scheme.tertiary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          next.subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: t.display(
                                            size: 12,
                                            weight: FontWeight.w600,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    color: scheme.primary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    child: Text(
                                      'RESOLVE →',
                                      style: t.mono(
                                        size: 11,
                                        weight: FontWeight.w700,
                                        color: scheme.onPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                          child: Text(
                            'All setup steps complete.',
                            style: t.display(
                              size: 12,
                              weight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------- command desk

  Widget _buildCommandDeskRow() {
    final scheme = Theme.of(context).colorScheme;
    final count = buildCommandDeskItems().length;
    return Material(
      color: scheme.surface,
      child: InkWell(
        onTap: _openCommandDesk,
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: scheme.outline)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Text(
                '>_',
                style: t.display(
                  size: 16,
                  weight: FontWeight.w800,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'COMMAND DESK',
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'All $count admin actions — search & categories',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 12,
                        weight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  border: Border.all(color: scheme.outline),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  '↗ OPEN',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------- get started

  Widget _buildGetStarted() {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'GET STARTED',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(
              '02 MODULES',
              style: t.mono(
                size: 11,
                weight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _ModuleCard(
          accent: scheme.secondary,
          chipLabel: '01 · ONBOARDING',
          filledChip: true,
          title: 'Know Your Client!',
          subtitle: 'Register participant profile & plan',
          buttonLabel: '+ ADD CLIENT',
          filledButton: true,
          icon: Icons.person_add_alt_1,
          onTap: _navigateToAddClient,
        ),
        const SizedBox(height: 8),
        _ModuleCard(
          accent: scheme.tertiary,
          chipLabel: '02 · ORG DIRECTORY',
          filledChip: false,
          title: 'Partner Businesses',
          subtitle: 'Link billing entities & providers',
          buttonLabel: '+ ADD BUSINESS',
          filledButton: false,
          icon: Icons.apartment,
          onTap: _navigateToAddBusiness,
        ),
      ],
    );
  }

  // -------------------------------------------------------- quick actions

  Widget _buildQuickActions(Map<String, dynamic> stats) {
    final scheme = Theme.of(context).colorScheme;
    final byId = {for (final item in buildCommandDeskItems()) item.id: item};
    final entries = [
      for (final id in _quickActionIds)
        if (byId[id] != null) (id: id, item: byId[id]!),
    ];
    final visible = _actionFilter == 'all'
        ? entries
        : entries.where((e) => _quickActionAccents[e.id]!.cat == _actionFilter);
    final totalInvoices = (stats['totalInvoices'] as num?)?.toInt() ?? 0;
    final totalClients = (stats['totalClients'] as num?)?.toInt() ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'QUICK ACTIONS [${entries.length.toString().padLeft(2, '0')}]',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            for (final (label, value) in const [
              ('ALL', 'all'),
              ('BILL', 'billing'),
              ('OPS', 'ops'),
              ('TEAM', 'people'),
            ]) ...[
              _FilterChip(
                label: label,
                active: _actionFilter == value,
                onTap: () => setState(() => _actionFilter = value),
              ),
              const SizedBox(width: 4),
            ],
          ],
        ),
        const SizedBox(height: 8),
        for (final entry in visible) ...[
          _ActionRow(
            item: entry.item,
            accent: _quickActionAccents[entry.id]!,
            trailing: _trailingFor(entry.id, totalInvoices, totalClients),
            onTap: () => _openQuickAction(entry.item),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _trailingFor(String id, int totalInvoices, int totalClients) {
    final scheme = Theme.of(context).colorScheme;
    switch (id) {
      case 'generate-invoices':
        return Text(
          'RUN →',
          style: t.mono(
            size: 11,
            weight: FontWeight.w700,
            color: scheme.primary,
          ),
        );
      case 'invoice-list':
        return _CountChip(value: totalInvoices);
      case 'client-list':
        return _CountChip(value: totalClients);
      case 'add-client':
        return Text(
          'NEW →',
          style: t.mono(
            size: 11,
            weight: FontWeight.w700,
            color: scheme.onSurfaceVariant,
          ),
        );
      case 'payroll-export':
        return Text(
          'CSV →',
          style: t.mono(
            size: 11,
            weight: FontWeight.w700,
            color: scheme.onSurfaceVariant,
          ),
        );
      default:
        return Text(
          'OPEN →',
          style: t.mono(
            size: 11,
            weight: FontWeight.w700,
            color: scheme.onSurfaceVariant,
          ),
        );
    }
  }
}

// ---------------------------------------------------------------- widgets

class _Emblem extends StatelessWidget {
  final Uint8List? photoData;
  final Animation<double> blink;

  const _Emblem({required this.photoData, required this.blink});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              border: Border.all(color: scheme.primary, width: 2),
            ),
            clipBehavior: Clip.antiAlias,
            child: photoData == null
                ? Icon(Icons.person_outline, size: 30, color: scheme.onSurface)
                : Center(
                    child: Container(
                      width: 42,
                      height: 42,
                      // Avatar exception (DESIGN.md): the emblem frame is the
                      // square terminal module from the Stitch design, but the
                      // profile photo inside stays circular.
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: t.bg,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.memory(photoData!, fit: BoxFit.cover),
                    ),
                  ),
          ),
          Positioned(
            right: -3,
            bottom: -3,
            child: FadeTransition(
              opacity: blink,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  border: Border.all(
                    color: scheme.surfaceContainerLowest,
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool badge;

  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    this.badge = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(border: Border.all(color: scheme.outline)),
          child: Stack(
            children: [
              Center(child: Icon(icon, size: 18, color: scheme.onSurface)),
              if (badge)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(width: 8, height: 8, color: scheme.tertiary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final bool lime;

  const _StatusChip({required this.label, required this.lime});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        border: Border.all(color: scheme.outline),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        label,
        style: t.mono(
          size: 11,
          weight: FontWeight.w700,
          color: lime ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final bool highlight;
  final VoidCallback onTap;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.sub,
    required this.onTap,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: highlight ? scheme.primary : scheme.outline,
            ),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: highlight ? scheme.primary : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: t.mono(
                  size: 24,
                  weight: FontWeight.w700,
                  color: highlight ? scheme.primary : scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: highlight ? scheme.onSurface : scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final Color accent;
  final String chipLabel;
  final bool filledChip;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final bool filledButton;
  final IconData icon;
  final VoidCallback onTap;

  const _ModuleCard({
    required this.accent,
    required this.chipLabel,
    required this.filledChip,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.filledButton,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 96,
              color: scheme.surfaceContainerLowest,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Center(child: Icon(icon, size: 36, color: accent)),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(height: 4, color: accent),
                  ),
                ],
              ),
            ),
            Container(width: 1, color: scheme.outline),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      color: filledChip ? accent : Colors.transparent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text(
                        chipLabel,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: filledChip ? scheme.onSecondary : accent,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 16,
                        weight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 12,
                        weight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Material(
                      color: filledButton ? accent : Colors.transparent,
                      child: InkWell(
                        onTap: onTap,
                        child: Container(
                          height: 36,
                          decoration: filledButton
                              ? null
                              : BoxDecoration(
                                  border: Border.all(color: scheme.outline),
                                ),
                          alignment: Alignment.center,
                          child: Text(
                            buttonLabel,
                            style: t.mono(
                              size: 11,
                              weight: FontWeight.w700,
                              color: filledButton
                                  ? scheme.onSecondary
                                  : scheme.onSurface,
                            ),
                          ),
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
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: active ? scheme.primary : scheme.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: active ? scheme.primary : scheme.outline),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Text(
            label,
            style: t.mono(
              size: 11,
              weight: FontWeight.w700,
              color: active ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final CommandDeskItem item;
  final ({String cat, Color stripe, Color icon}) accent;
  final Widget trailing;
  final VoidCallback onTap;

  const _ActionRow({
    required this.item,
    required this.accent,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: scheme.outline)),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 6, color: accent.stripe),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(item.icon, size: 22, color: accent.icon),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 12,
                                  weight: FontWeight.w500,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        trailing,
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
}

class _CountChip extends StatelessWidget {
  final int value;

  const _CountChip({required this.value});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        border: Border.all(color: scheme.outline),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Text(
        value.toString().padLeft(2, '0'),
        style: t.mono(
          size: 11,
          weight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
    );
  }
}

class _VoiceFab extends StatelessWidget {
  final VoidCallback onTap;

  const _VoiceFab({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final scheme = Theme.of(context).colorScheme;
    return FloatingActionButton(
      onPressed: onTap,
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      tooltip: 'Voice Assistant',
      child: const Icon(Icons.mic),
    );
  }
}

/// Data for one cell of the admin dashboard metric grid (Stitch design).
class _MetricCardData {
  const _MetricCardData({
    required this.label,
    required this.value,
    required this.chip,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final String chip;
  final IconData icon;
  final Color accent;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.data, this.onTap});

  final _MetricCardData data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = TerminalTheme.forContext(context);
    return Material(
      color: theme.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: theme.line, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(data.icon, size: 16, color: theme.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      data.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: theme.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                data.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.display(
                  size: 24,
                  weight: FontWeight.w800,
                  color: data.accent,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: data.accent.withValues(alpha: 0.12),
                  border: Border.all(color: data.accent, width: 1),
                ),
                child: Text(
                  data.chip,
                  style: theme.mono(
                    size: 9,
                    weight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: data.accent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlinkDot extends StatefulWidget {
  const _BlinkDot({required this.color});

  final Color color;

  @override
  State<_BlinkDot> createState() => _BlinkDotState();
}

class _BlinkDotState extends State<_BlinkDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: TerminalTheme.ledBlink,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.25, end: 1.0).animate(_controller),
      child: Container(width: 8, height: 8, color: widget.color),
    );
  }
}
