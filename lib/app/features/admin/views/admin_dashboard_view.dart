import 'dart:ui';

import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/admin/command_desk/command_desk_launcher.dart';
import 'package:carenest/app/features/admin/command_desk/command_desk_registry.dart';
import 'package:carenest/app/features/admin/command_desk/widgets/command_desk_tile.dart';
import 'package:carenest/app/features/admin/models/invoicing_email_setup_state.dart';
import 'package:carenest/app/features/admin/providers/admin_organization_provider.dart';
import 'package:carenest/app/features/admin/providers/invoicing_email_setup_provider.dart';
import 'package:carenest/app/features/admin/setup_checklist/admin_setup_checklist.dart';
import 'package:carenest/app/features/admin/widgets/admin_setup_checklist_card.dart';
import 'package:carenest/app/features/admin/widgets/business_overview_sliver.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/business/views/business_list_view.dart';
import 'package:carenest/app/features/client/views/add_client_details_view.dart';
import 'package:carenest/app/features/client/views/client_list_view.dart';
import 'package:carenest/app/features/expenses/views/quick_expense_capture_view.dart';
import 'package:carenest/app/features/notifications/providers/notification_provider.dart';
import 'package:carenest/app/features/notifications/views/notification_list_view.dart';
import 'package:carenest/app/features/settings/views/settings_view.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/constants/values/strings/asset_strings.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/home_detail_card_widget.dart';
import 'package:carenest/app/shared/widgets/profile_image_widget.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:persistent_bottom_nav_bar_v2/persistent_bottom_nav_bar_v2.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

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
  Map<String, dynamic> getInitialData = {};
  late final ApiMethod _apiMethod;
  final SharedPreferencesUtils _sharedPrefs = SharedPreferencesUtils();
  bool _isLoading = true;
  late AnimationController _headerAnimationController;
  late AnimationController _contentAnimationController;
  late AnimationController _statsAnimationController;
  late ScrollController _scrollController;
  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(apiMethodProvider);

    _initializeAnimations();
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

  void _initializeAnimations() {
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

    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _headerAnimationController.dispose();
    _contentAnimationController.dispose();
    _statsAnimationController.dispose();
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
        if (!mounted) return;
        _statsAnimationController.forward();
      });
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        _contentAnimationController.forward();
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
        content: Text(
          message,
          style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.surface,
          ),
        ),
        backgroundColor: isError ? TerminalTheme.error : TerminalTheme.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
        ),
        margin: const EdgeInsets.all(BauhausDesign.space6),
        elevation: 8,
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

  @override
  Widget build(BuildContext context) {
    final businessStatsState = ref.watch(businessStatsProvider);
    final businessStats = businessStatsState.stats;
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: Center(
          child: BauhausLoadingState(
            message: AppLocalizations.of(context)!.loadingDashboard,
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      floatingActionButton: FloatingActionButton(
        onPressed: _openVoiceAssistant,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: TerminalTheme.textDark,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: TerminalTheme.neoInk, width: 2.5),
        ),
        clipBehavior: Clip.antiAlias,
        tooltip: 'Voice Assistant',
        child: Icon(Icons.keyboard_voice_outlined),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              _buildEnhancedHeaderSliver(businessStats),
              BusinessOverviewSliver(
                animation: _statsAnimationController,
                businessStats: businessStats,
                onActiveBusinessesTap: _navigateToBusinessList,
                onTotalClientsTap: _navigateToClientList,
                onInvoicesGeneratedTap: _navigateToInvoiceList,
              ),
              _buildSetupChecklistSliver(),
              _buildFeaturedActionsSliver(businessStats),
              _buildQuickActionsSliver(),
              _buildCommandDeskEntrySliver(),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
          _buildStickyAdminLabel(),
        ],
      ),
    );
  }

  String get _resolvedOrgId =>
      _resolveOrganizationId(getInitialData) ?? widget.organizationId ?? '';

  CommandDeskLaunchContext get _launchContext => CommandDeskLaunchContext(
    email: widget.email,
    organizationId: widget.organizationId,
    organizationName: widget.organizationName,
    organizationCode: widget.organizationCode,
  );

  Widget _buildFeaturedActionsSliver(Map<String, dynamic> businessStats) {
    return SliverToBoxAdapter(
      child: AnimatedBuilder(
        animation: _contentAnimationController,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, 20 * (1 - _contentAnimationController.value)),
            child: Opacity(
              opacity: _contentAnimationController.value,
              child: Container(
                // 24, not 32: the Command Desk section below uses 24 and the
                // rest of this file favours 24, so 32 left the two sections'
                // content on different vertical edges.
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.getStarted,
                      style: TerminalTheme.textTheme(context).titleMedium
                          ?.copyWith(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                            letterSpacing: -0.5,
                          ),
                    ),
                    const SizedBox(height: BauhausDesign.space1),
                    Text(
                      AppLocalizations.of(context)!.getStartedDesc,
                      style: TerminalTheme.textTheme(context).bodyMedium
                          ?.copyWith(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: BauhausDesign.space8),
                    Row(
                      children: [
                        Expanded(
                          child:
                              HomeDetailCard(
                                    buttonLabel: AppLocalizations.of(
                                      context,
                                    )!.addClientButton,
                                    cardLabel: AppLocalizations.of(
                                      context,
                                    )!.knowYourClient,
                                    image: Image.asset(
                                      AssetsStrings.cardImageGirl,
                                      fit: BoxFit.contain,
                                    ),
                                    gradientStartColor: TerminalTheme.secondary,
                                    gradientEndColor: TerminalTheme.secondary,
                                    onPressed: _navigateToAddClient,
                                  )
                                  .animate()
                                  .scale(
                                    begin: const Offset(0.9, 0.9),
                                    curve: Curves.easeOutBack,
                                    duration: 800.ms,
                                  )
                                  .fadeIn(duration: 600.ms),
                        ),
                        const SizedBox(width: BauhausDesign.space6),
                        Expanded(
                          child:
                              HomeDetailCard(
                                    buttonLabel: AppLocalizations.of(
                                      context,
                                    )!.addBusinessButton,
                                    cardLabel: AppLocalizations.of(
                                      context,
                                    )!.knowYourBusiness,
                                    image: Image.asset(
                                      AssetsStrings.cardImageBoy,
                                      fit: BoxFit.contain,
                                    ),
                                    gradientStartColor: TerminalTheme.primary,
                                    gradientEndColor: TerminalTheme.primary,
                                    onPressed: _navigateToAddBusiness,
                                  )
                                  .animate(delay: 200.ms)
                                  .scale(
                                    begin: const Offset(0.9, 0.9),
                                    curve: Curves.easeOutBack,
                                    duration: 800.ms,
                                  )
                                  .fadeIn(duration: 600.ms),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _navigateToAddClient() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddClientDetails()),
    );

    if (result == true) {
      await _refreshBusinessOverview();
    }
  }

  Future<void> _navigateToAddBusiness() async {
    final result = await Navigator.of(
      context,
      rootNavigator: true,
    ).pushNamed(Routes.addBusinessDetails);
    if (result == true) {
      await _refreshBusinessOverview();
    }
  }

  static const List<String> _quickActionIds = [
    'generate-invoices',
    'invoice-list',
    'ndis-claiming',
    'schedule',
    'client-list',
    'add-client',
    'requests-dashboard',
    'payroll-export',
  ];

  Widget _buildQuickActionsSliver() {
    final emailNeedsSetup = ref
        .watch(invoicingEmailSetupProvider)
        .requiresSetup;
    final org = ref.watch(adminOrganizationProvider(_resolvedOrgId)).value;
    final ndiaRegistered = org?.ndisRegistration?.isRegistered == true;
    final byId = {for (final item in buildCommandDeskItems()) item.id: item};
    final items = [
      for (final id in _quickActionIds)
        if (byId[id] != null) byId[id]!,
    ];

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BauhausSectionHeader(
              title: 'Quick Actions',
              subtitle: 'Your most-used workflows, one tap away.',
            ),
            const SizedBox(height: BauhausDesign.space4),
            GridView.builder(
              shrinkWrap: true,
              primary: false,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisExtent: 72,
                mainAxisSpacing: BauhausDesign.space2,
                crossAxisSpacing: BauhausDesign.space2,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return CommandDeskTile(
                  item: item,
                  variant: CommandDeskTileVariant.compact,
                  locked: item.requiresNdisRegistration && !ndiaRegistered,
                  emailBlocked: item.requiresInvoicingEmail && emailNeedsSetup,
                  onTap: () => _openQuickAction(item),
                );
              },
            ),
          ],
        ),
      ),
    );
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

  Widget _buildSetupChecklistSliver() {
    final org = ref.watch(adminOrganizationProvider(_resolvedOrgId)).value;
    final emailState = ref.watch(invoicingEmailSetupProvider);
    final stats = ref.watch(businessStatsProvider).stats;
    final totalClients = (stats['totalClients'] as num?)?.toInt() ?? 0;
    final checklist = buildAdminSetupChecklist(
      org: org,
      emailState: emailState,
      totalClients: totalClients,
    );

    if (checklist.isComplete) {
      return const SliverToBoxAdapter(child: SizedBox(height: 14));
    }
    // 10px comes from the overview section above, so 14 + 10 = 24 above the
    // card and 24 below it (Get Started has no top padding) — the same 24px
    // section cadence used between the other dashboard sections.
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
        child: AdminSetupChecklistCard(
          checklist: checklist,
          onStepTap: _openSetupStep,
        ),
      ),
    );
  }

  Future<void> _openSetupStep(AdminSetupStep step) async {
    final matches = buildCommandDeskItems()
        .where((i) => i.id == step.itemId)
        .toList();
    if (matches.isEmpty) return;
    await openCommandDeskItem(context, matches.first, _launchContext);
    if (!mounted) return;
    ref.invalidate(adminOrganizationProvider(_resolvedOrgId));
    await ref.read(invoicingEmailSetupProvider.notifier).check(widget.email);
    await _refreshBusinessOverview();
  }

  Widget _buildCommandDeskEntrySliver() {
    final colorScheme = Theme.of(context).colorScheme;
    final actionCount = buildCommandDeskItems().length;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        child: Material(
          color: colorScheme.surface,
          child: InkWell(
            onTap: _openCommandDesk,
            child: Container(
              padding: const EdgeInsets.all(BauhausDesign.space5),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border.all(color: colorScheme.outline, width: 2),
                boxShadow: const [BauhausDesign.shadowHard],
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: TerminalTheme.primary,
                      border: Border.all(color: colorScheme.outline, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.grid_view_rounded,
                      size: 28,
                      color: TerminalTheme.textDark,
                    ),
                  ),
                  const SizedBox(width: BauhausDesign.space4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'COMMAND DESK',
                          style: GoogleFonts.oswald(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'All $actionCount admin actions — search, recent and categories',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurfaceVariant,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: BauhausDesign.space3),
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colorScheme.onSurface,
                      border: Border.all(
                        color: colorScheme.onSurface,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.arrow_outward_rounded,
                      size: 22,
                      color: colorScheme.surface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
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

  Widget _buildEnhancedHeaderSliver(Map<String, dynamic> businessStats) {
    final apiFirstName = getInitialData['firstName']?.toString().trim() ?? '';
    final apiLastName = getInitialData['lastName']?.toString().trim() ?? '';
    final storedName = _sharedPrefs.getName()?.trim() ?? '';
    final displayName = '$apiFirstName $apiLastName'.trim().isNotEmpty
        ? '$apiFirstName $apiLastName'.trim()
        : (storedName.isNotEmpty ? storedName : 'Test User');
    final photoDataState = ref.watch(photoDataProvider);
    final displayPhoto = photoDataState.photoData ?? widget.photoData;

    // Detect small screen to adjust layout
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 700;

    return SliverAppBar(
      expandedHeight: isSmallScreen ? 260.0 : 240.0,
      pinned: false,
      floating: false,
      elevation: 0,
      backgroundColor: TerminalTheme.primary,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            color: TerminalTheme.primary,
            border: Border(
              bottom: BorderSide(
                color: Theme.of(context).colorScheme.outline,
                width: 2,
              ),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, isSmallScreen ? 10 : 20, 24, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedBuilder(
                    animation: _headerAnimationController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          0,
                          15 * (1 - _headerAnimationController.value),
                        ),
                        child: Opacity(
                          opacity: _headerAnimationController.value,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Hero(
                                tag: 'profile_photo',
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: TerminalTheme.textDark,
                                      width: 2,
                                    ),
                                    boxShadow: const [BauhausDesign.shadowHard],
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(0),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: TerminalTheme.surfaceWhite,
                                    ),
                                    child: AdminProfileImage(
                                      email: widget.email,
                                      photoData: displayPhoto,
                                      size: 70,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: BauhausDesign.space6),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Greeting row with icons
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: TweenAnimationBuilder<double>(
                                            duration: const Duration(
                                              milliseconds: 600,
                                            ),
                                            tween: Tween(begin: 0.0, end: 1.0),
                                            builder: (context, value, child) {
                                              return Transform.translate(
                                                offset: Offset(
                                                  0,
                                                  8 * (1 - value),
                                                ),
                                                child: Opacity(
                                                  opacity: value,
                                                  child: Text(
                                                    _getCurrentGreeting(),
                                                    style:
                                                        TerminalTheme.textTheme(
                                                          context,
                                                        ).bodyMedium?.copyWith(
                                                          color: BauhausDesign
                                                              .textDark,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                        // Notification & Settings icons
                                        Transform.scale(
                                          scale:
                                              _headerAnimationController.value,
                                          child: Opacity(
                                            opacity: _headerAnimationController
                                                .value,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                GestureDetector(
                                                  onTap: _openScanInvoice,
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(8),
                                                    decoration: BoxDecoration(
                                                      color: BauhausDesign
                                                          .surfaceWhite,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            BauhausDesign
                                                                .radiusMd,
                                                          ),
                                                      border: Border.all(
                                                        color: BauhausDesign
                                                            .textDark,
                                                        width: 2,
                                                      ),
                                                      boxShadow: const [
                                                        BauhausDesign
                                                            .shadowHardSm,
                                                      ],
                                                    ),
                                                    child: Icon(
                                                      Icons
                                                          .document_scanner_outlined,
                                                      color: BauhausDesign
                                                          .textDark,
                                                      size: 20,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: BauhausDesign.space4,
                                                ),
                                                Consumer(
                                                  builder: (context, ref, child) {
                                                    final unreadCount = ref.watch(
                                                      unreadNotificationCountProvider,
                                                    );
                                                    final hasUnread =
                                                        unreadCount > 0;

                                                    return GestureDetector(
                                                      onTap: () {
                                                        Navigator.of(
                                                          context,
                                                        ).push(
                                                          MaterialPageRoute(
                                                            builder: (context) =>
                                                                const NotificationListView(),
                                                          ),
                                                        );
                                                      },
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets.all(
                                                              8,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: BauhausDesign
                                                              .surfaceWhite,
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                BauhausDesign
                                                                    .radiusMd,
                                                              ),
                                                          border: Border.all(
                                                            color: BauhausDesign
                                                                .textDark,
                                                            width: 2,
                                                          ),
                                                          boxShadow: const [
                                                            BauhausDesign
                                                                .shadowHardSm,
                                                          ],
                                                        ),
                                                        child: Stack(
                                                          children: [
                                                            Icon(
                                                              hasUnread
                                                                  ? Icons
                                                                        .notifications_active
                                                                  : Icons
                                                                        .notifications_outlined,
                                                              color:
                                                                  BauhausDesign
                                                                      .textDark,
                                                              size: 20,
                                                            ),
                                                            if (hasUnread)
                                                              Positioned(
                                                                top: 0,
                                                                right: 0,
                                                                child: Container(
                                                                  width: 10,
                                                                  height: 10,
                                                                  decoration: BoxDecoration(
                                                                    color: BauhausDesign
                                                                        .error,
                                                                    shape: BoxShape
                                                                        .rectangle,
                                                                    border: Border.all(
                                                                      color: BauhausDesign
                                                                          .surfaceWhite,
                                                                      width: 1,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                ),
                                                const SizedBox(
                                                  width: BauhausDesign.space4,
                                                ),
                                                GestureDetector(
                                                  onTap: () {
                                                    Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (context) => SettingsView(
                                                          userEmail:
                                                              widget.email,
                                                          userName: displayName,
                                                          photoData:
                                                              photoDataState
                                                                  .photoData,
                                                          organizationId: widget
                                                              .organizationId,
                                                          organizationName: widget
                                                              .organizationName,
                                                          organizationCode: widget
                                                              .organizationCode,
                                                          currentDashboardRole:
                                                              UserRole.admin,
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(8),
                                                    decoration: BoxDecoration(
                                                      color: BauhausDesign
                                                          .surfaceWhite,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            BauhausDesign
                                                                .radiusMd,
                                                          ),
                                                      border: Border.all(
                                                        color: BauhausDesign
                                                            .textDark,
                                                        width: 2,
                                                      ),
                                                      boxShadow: const [
                                                        BauhausDesign
                                                            .shadowHardSm,
                                                      ],
                                                    ),
                                                    child: Icon(
                                                      Icons.settings_outlined,
                                                      color: BauhausDesign
                                                          .textDark,
                                                      size: 20,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(
                                      height: BauhausDesign.space1,
                                    ),
                                    TweenAnimationBuilder<double>(
                                      duration: const Duration(
                                        milliseconds: 800,
                                      ),
                                      tween: Tween(begin: 0.0, end: 1.0),
                                      builder: (context, value, child) {
                                        return Transform.translate(
                                          offset: Offset(0, 12 * (1 - value)),
                                          child: Opacity(
                                            opacity: value,
                                            child: Text(
                                              displayName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  TerminalTheme.textTheme(
                                                    context,
                                                  ).headlineMedium?.copyWith(
                                                    color:
                                                        TerminalTheme.textDark,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing: -0.5,
                                                    height: 1.1,
                                                    fontSize: isSmallScreen
                                                        ? 24
                                                        : 32,
                                                  ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(
                                      height: BauhausDesign.space2,
                                    ),
                                    TweenAnimationBuilder<double>(
                                      duration: const Duration(
                                        milliseconds: 1000,
                                      ),
                                      tween: Tween(begin: 0.0, end: 1.0),
                                      builder: (context, value, child) {
                                        return Transform.translate(
                                          offset: Offset(0, 15 * (1 - value)),
                                          child: Opacity(
                                            opacity: value,
                                            child: Row(
                                              children: [
                                                _buildQuickStat(
                                                  context,
                                                  'Active',
                                                  (businessStats['activeInvoices'] ??
                                                          0)
                                                      .toString(),
                                                  Icons.trending_up,
                                                ),
                                                const SizedBox(
                                                  width: BauhausDesign.space4,
                                                ),
                                                _buildQuickStat(
                                                  context,
                                                  'Pending',
                                                  (businessStats['pendingInvoices'] ??
                                                          0)
                                                      .toString(),
                                                  Icons.schedule,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const Spacer(),
                  AnimatedBuilder(
                    animation: _headerAnimationController,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(
                          0,
                          (isSmallScreen ? 10 : 20) *
                              (1 - _headerAnimationController.value),
                        ),
                        child: Opacity(
                          opacity: _headerAnimationController.value,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface,
                                  borderRadius: BorderRadius.circular(
                                    BauhausDesign.radiusLg,
                                  ),
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outline,
                                    width: 1.5,
                                  ),
                                  boxShadow: const [BauhausDesign.shadowHardSm],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: TerminalTheme.success,
                                        shape: BoxShape.rectangle,
                                        border: Border.all(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurface,
                                          width: 1,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: BauhausDesign.space2),
                                    Text(
                                      AppLocalizations.of(context)!.adminActive,
                                      style: TerminalTheme.textTheme(context)
                                          .labelSmall
                                          ?.copyWith(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurface,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: TerminalTheme.accent,
                                  borderRadius: BorderRadius.circular(
                                    BauhausDesign.radiusMd,
                                  ),
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                    width: 2,
                                  ),
                                  boxShadow: const [BauhausDesign.shadowHard],
                                ),
                                child: Icon(
                                  Icons.add_rounded,
                                  color: BauhausDesign.readableOnColor(
                                    TerminalTheme.accent,
                                  ),
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _navigateToInvoiceList() async {
    debugPrint("in invoice list");
    await Navigator.of(context).pushNamed(
      Routes.invoiceList,
      arguments: {
        'organizationId': widget.organizationId,
        'userEmail': widget.email,
      },
    );
    if (!mounted) return;
    await _refreshBusinessOverview();
  }

  Future<void> _navigateToBusinessList() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const BusinessListView()),
    );
    if (!mounted) return;
    await _refreshBusinessOverview();
  }

  Future<void> _navigateToClientList() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ClientListView()),
    );
    if (!mounted) return;
    await _refreshBusinessOverview();
  }

  Widget _buildStickyAdminLabel() {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 10,
      left: 16,
      child: AnimatedBuilder(
        animation: _scrollController,
        builder: (context, child) {
          double opacity = 0.0;
          if (_scrollController.hasClients) {
            opacity = (_scrollController.offset > 200) ? 1.0 : 0.0;
          }
          return AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: opacity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.inverseSurface,
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusLg),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.onInverseSurface,
                      width: 2,
                    ),
                    boxShadow: const [BauhausDesign.shadowHardSm],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.secondary,
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusMd,
                          ),
                        ),
                        child: Icon(
                          Icons.dashboard_rounded,
                          color: BauhausDesign.readableOnColor(
                            TerminalTheme.secondary,
                          ),
                          size: 12,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Admin Dashboard',
                        style: TerminalTheme.textTheme(context).labelSmall
                            ?.copyWith(
                              color: Theme.of(
                                context,
                              ).colorScheme.onInverseSurface,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.1,
                            ),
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

String _getCurrentGreeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) {
    return 'Good Morning';
  } else if (hour < 17) {
    return 'Good Afternoon';
  } else {
    return 'Good Evening';
  }
}

Widget _buildQuickStat(
  BuildContext context,
  String label,
  String value,
  IconData icon,
) {
  // This badge sits on the fixed yellow header plane, so its colours must stay
  // theme-independent: tinted ink on yellow, never colorScheme.surface.
  const ink = TerminalTheme.textDark;

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: ink.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
      border: Border.all(color: ink.withValues(alpha: 0.25)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: ink, size: 14),
        const SizedBox(width: 6),
        Text(
          value,
          style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
            color: ink,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
            color: ink.withValues(alpha: 0.85),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}
