import 'package:carenest/app/features/Appointment/views/schedule_assignment.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/confirmation_alert_dialog_widget.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/app/features/client/views/add_client_details_view.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class SelectClientForAssignment extends ConsumerStatefulWidget {
  final String userName;
  final String userEmail;

  /// SIL context carried from the SIL module into the assignment chain.
  final Map<String, dynamic>? silContext;

  const SelectClientForAssignment({
    super.key,
    required this.userName,
    required this.userEmail,
    this.silContext,
  });

  @override
  ConsumerState<SelectClientForAssignment> createState() =>
      _DropdownMenuState();
}

class _DropdownMenuState extends ConsumerState<SelectClientForAssignment>
    with TickerProviderStateMixin {
  late Future<List<Patient>> futureClientsData;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  final TextEditingController _searchController = TextEditingController();
  List<Patient> _filteredClients = [];
  List<Patient> _allClients = [];
  bool _isSearching = false;
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();
    final apiMethod = ref.read(app_providers.apiMethodProvider);
    futureClientsData = apiMethod.fetchClientData();
    debugPrint('futureClientsData: $futureClientsData');
    futureClientsData.then((clients) {
      debugPrint('clients: $clients');
    });
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Function to filter clients based on search query
  void _filterClients(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredClients = _allClients;
        _isSearching = false;
      } else {
        _isSearching = true;
        _filteredClients = _allClients
            .where(
              (client) => client.displayName.toLowerCase().contains(
                query.toLowerCase(),
              ),
            )
            .toList();
      }
    });
  }

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  Future<void> _returnToAdminDashboard() async {
    final sharedPrefs = SharedPreferencesUtils();
    await sharedPrefs.init();

    final userEmail =
        await sharedPrefs.getUserEmailFromSharedPreferences() ?? '';
    final role = sharedPrefs.getRole() ?? UserRole.admin;
    final organizationId = sharedPrefs.getOrganizationId() ?? '';
    final organizationName = sharedPrefs.getString('organizationName') ?? '';
    final organizationCode = sharedPrefs.getOrganizationCode() ?? '';

    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      Routes.bottomNavBar,
      (route) => false,
      arguments: {
        'email': userEmail,
        'role': role,
        'organizationId': organizationId,
        'organizationName': organizationName,
        'organizationCode': organizationCode,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _returnToAdminDashboard();
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: _buildAppBar(context),
        body: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              _buildSearchBar(),
              Expanded(
                child: FutureBuilder<List<Patient>>(
                  future: futureClientsData,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildLoadingState();
                    } else if (snapshot.hasError) {
                      return _buildErrorState(snapshot.error.toString());
                    } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return _buildEmptyState();
                    } else {
                      _allClients = snapshot.data!;
                      if (_filteredClients.isEmpty && !_isSearching) {
                        _filteredClients = _allClients;
                      }

                      List<Patient> clientsToShow = _isSearching
                          ? _filteredClients
                          : _allClients;

                      clientsToShow = [...clientsToShow]
                        ..sort(
                          (a, b) => _sortAscending
                              ? a.displayName.toLowerCase().compareTo(
                                  b.displayName.toLowerCase(),
                                )
                              : b.displayName.toLowerCase().compareTo(
                                  a.displayName.toLowerCase(),
                                ),
                        );

                      if (clientsToShow.isEmpty && _isSearching) {
                        return _buildNoSearchResultsState();
                      }

                      return _buildClientsList(clientsToShow);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build modern app bar
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      elevation: 0,
      centerTitle: true,
      backgroundColor: TerminalTheme.primary,
      foregroundColor: Theme.of(context).colorScheme.onPrimary,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      shape: Border(
        bottom: BorderSide(
          color: Theme.of(context).colorScheme.onSurface,
          width: 2,
        ),
      ),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Select Client',
            style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'for ${widget.userName}',
            style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
              color: Theme.of(
                context,
              ).colorScheme.onPrimary.withValues(alpha: 0.85),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back,
          // Must match the title: this app bar plane is the fixed yellow
          // `primary`, so its glyphs stay ink in both themes.
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        tooltip: AppLocalizations.of(context)!.backButton,
        onPressed: _returnToAdminDashboard,
      ),
    );
  }

  /// Build search bar
  Widget _buildSearchBar() {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(
              left: BauhausDesign.space4,
              top: BauhausDesign.space4,
              bottom: BauhausDesign.space4,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: 1.5,
              ),
              boxShadow: const [BauhausDesign.shadowSoft],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _filterClients,
              decoration: InputDecoration(
                hintText: AppLocalizations.of(context)!.searchClientsHint,
                hintStyle: TerminalTheme.textTheme(context).bodyLarge
                    ?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                filled: false,
                fillColor: Colors.transparent,
                prefixIcon: Icon(
                  Icons.search,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                suffixIcon: _isSearching
                    ? IconButton(
                        icon: Icon(
                          Icons.clear,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        tooltip: AppLocalizations.of(context)!.clearSearch,
                        onPressed: () {
                          _searchController.clear();
                          _filterClients('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: BauhausDesign.space4,
                  vertical: BauhausDesign.space4,
                ),
              ),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.only(
            left: BauhausDesign.space2,
            right: BauhausDesign.space4,
            top: BauhausDesign.space4,
            bottom: BauhausDesign.space4,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline,
              width: 1.5,
            ),
            boxShadow: const [BauhausDesign.shadowSoft],
          ),
          child: IconButton(
            icon: const Icon(Icons.sort_by_alpha),
            color: Theme.of(context).colorScheme.onSurface,
            tooltip: _sortAscending ? l10n.sortAZ : l10n.sortZA,
            onPressed: () => setState(() => _sortAscending = !_sortAscending),
          ),
        ),
      ],
    );
  }

  /// Re-run the client fetch without touching the current search.
  Future<void> _retryLoad() async {
    try {
      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final future = apiMethod.fetchClientData();
      setState(() {
        futureClientsData = future;
      });
      await future;
    } catch (_) {}
  }

  /// Reload client data from the backend (pull-to-refresh).
  Future<void> _refreshClients() async {
    try {
      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final future = apiMethod.fetchClientData();
      setState(() {
        futureClientsData = future;
        _searchController.clear();
        _filteredClients = [];
        _isSearching = false;
      });
      await future;
    } catch (_) {}
  }

  /// Build clients list
  Widget _buildClientsList(List<Patient> clients) {
    return RefreshIndicator(
      onRefresh: _refreshClients,
      color: TerminalTheme.primary,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: BauhausDesign.space4),
        itemCount: clients.length,
        itemBuilder: (context, index) {
          Patient client = clients[index];
          return _buildClientCard(client, index);
        },
      ),
    );
  }

  /// Build individual client card
  Widget _buildClientCard(Patient client, int index) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 300 + (index * 100)),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 50 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              margin: const EdgeInsets.only(bottom: BauhausDesign.space3),
              decoration: BoxDecoration(
                // The card is a themed surface, so it must use `surface` rather
                // than `onPrimary` (near-black in light mode, which rendered a
                // black card with black text).
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                boxShadow: const [BauhausDesign.shadowSoft],
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: 1,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                  onTap: () => _showConfirmationDialog(client),
                  child: Padding(
                    padding: const EdgeInsets.all(BauhausDesign.space4),
                    child: Row(
                      children: [
                        // Avatar
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: TerminalTheme.primary.withValues(alpha: 0.1),
                            border: Border.all(
                              color: TerminalTheme.primary,
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              client.displayName.substring(0, 1).toUpperCase(),
                              style: TerminalTheme.textTheme(context)
                                  .headlineSmall
                                  ?.copyWith(
                                    color: TerminalTheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(width: BauhausDesign.space4),
                        // Client info
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                client.displayName,
                                style: TerminalTheme.textTheme(context)
                                    .bodyLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                              const SizedBox(height: BauhausDesign.space1),
                              Text(
                                client.clientEmail,
                                style: TerminalTheme.textTheme(context)
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        // Arrow icon
                        Icon(
                          Icons.arrow_forward_ios,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Show confirmation dialog
  void _showConfirmationDialog(Patient client) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return ConfirmationAlertDialog(
          title: 'Confirm Assignment',
          content:
              'Are you sure you want to assign ${client.displayName} to ${widget.userName}?',
          confirmAction: () {
            Navigator.of(dialogContext).pop();
            // Add a small delay to ensure dialog is fully closed before navigation
            Future.delayed(const Duration(milliseconds: 100), () {
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => ScheduleAssignment(
                    userEmail: widget.userEmail,
                    userFullName: widget.userName,
                    clientEmail: client.clientEmail,
                    clientFullName: client.displayName,
                    clientId:
                        (client.id != null && client.id!.trim().isNotEmpty)
                        ? client.id
                        : client.clientEmail,
                    silContext: widget.silContext,
                  ),
                ),
              );
            });
          },
        );
      },
    );
  }

  /// Build loading state
  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(TerminalTheme.primary),
          ),
          const SizedBox(height: BauhausDesign.space4),
          Text(
            AppLocalizations.of(context)!.loadingClients,
            style: TerminalTheme.textTheme(context).bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  /// Build error state
  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: TerminalTheme.error),
          const SizedBox(height: BauhausDesign.space4),
          Text(
            AppLocalizations.of(context)!.errorLoadingClients(error),
            style: TerminalTheme.textTheme(context).headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            error,
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: BauhausDesign.space6),
          BauhausButton(
            text: AppLocalizations.of(context)!.retryButton,
            icon: Icons.refresh,
            onPressed: _retryLoad,
          ),
        ],
      ),
    );
  }

  /// Build empty state
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: BauhausDesign.space4),
          Text(
            AppLocalizations.of(context)!.noClientsFound,
            style: TerminalTheme.textTheme(context).headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            AppLocalizations.of(context)!.noClientsAvailable,
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: BauhausDesign.space6),
          BauhausButton(
            text: AppLocalizations.of(context)!.addClient,
            icon: Icons.person_add_outlined,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddClientDetails(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Build no search results state
  Widget _buildNoSearchResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: BauhausDesign.space4),
          Text(
            AppLocalizations.of(context)!.noResultsFound,
            style: TerminalTheme.textTheme(context).headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            AppLocalizations.of(context)!.adjustSearchTerms,
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: BauhausDesign.space6),
          BauhausButton(
            text: AppLocalizations.of(context)!.clearSearch,
            icon: Icons.clear,
            onPressed: () {
              _searchController.clear();
              _filterClients('');
            },
          ),
        ],
      ),
    );
  }
}
