import 'package:carenest/app/features/Appointment/views/select_client_for_assignmnet.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/profile_image_widget.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carenest/app/features/auth/models/user_model.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class AssignC2E extends ConsumerStatefulWidget {
  /// SIL context (propertyId / rosterOfCareId / clientId) carried through the
  /// assignment chain so SIL shifts land in the Shift store. Null for the
  /// general (non-SIL) assignment flow.
  final Map<String, dynamic>? silContext;

  const AssignC2E({super.key, this.silContext});

  @override
  ConsumerState<AssignC2E> createState() => _AssignC2EState();
}

class _AssignC2EState extends ConsumerState<AssignC2E>
    with TickerProviderStateMixin {
  late final ApiMethod _apiMethod;
  late Future<List<User>> futureUserData;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  final TextEditingController _searchController = TextEditingController();
  List<User> _filteredUsers = [];
  List<User> _allUsers = [];
  bool _isSearching = false;
  bool _sortAscending = true;
  String _roleFilter = 'all';

  /// Keep assignable staff in picker; exclude only client accounts.
  List<User> _extractEmployeeUsers(List<User> users) {
    return users.where((user) {
      if (user.email.trim().isEmpty) return false;
      return user.role != UserRole.client;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(app_providers.apiMethodProvider);
    futureUserData = _apiMethod.fetchUserData();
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

  /// Function to filter users based on search query
  void _filterUsers(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredUsers = _allUsers;
        _isSearching = false;
      } else {
        _isSearching = true;
        _filteredUsers = _allUsers
            .where(
              (user) =>
                  user.name.toLowerCase().contains(query.toLowerCase()) ||
                  user.email.toLowerCase().contains(query.toLowerCase()),
            )
            .toList();
      }
    });
  }

  /// Build modern employee card widget
  Widget _buildEmployeeCard(User user, int index) {
    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 50 * (1 - _fadeAnimation.value)),
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                  width: 1.5,
                ),
                boxShadow: const [BauhausDesign.shadowHard],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
                  onTap: () {
                    Navigator.push(
                      context,
                      PageRouteBuilder(
                        pageBuilder: (context, animation, secondaryAnimation) =>
                            SelectClientForAssignment(
                              userName: user.name,
                              userEmail: user.email,
                              silContext: widget.silContext,
                            ),
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              const begin = Offset(1.0, 0.0);
                              const end = Offset.zero;
                              const curve = Curves.easeInOut;
                              var tween = Tween(
                                begin: begin,
                                end: end,
                              ).chain(CurveTween(curve: curve));
                              return SlideTransition(
                                position: animation.drive(tween),
                                child: child,
                              );
                            },
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(BauhausDesign.space5),
                    child: Row(
                      children: [
                        // Avatar
                        ProfileImageWidget(
                          imageUrl: user.profilePic,
                          size: 56,
                          shape: BoxShape.rectangle,
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusMd,
                          ),
                          borderWidth: 1.5,
                          borderColor: Theme.of(context).colorScheme.outline,
                          elevation: 0,
                          showLoading: true,
                        ),
                        const SizedBox(width: BauhausDesign.space4),
                        // User Info
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.name,
                                style: TerminalTheme.textTheme(context)
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                              ),
                              const SizedBox(height: BauhausDesign.space1),
                              Text(
                                user.email,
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
                        // Arrow Icon
                        Container(
                          padding: const EdgeInsets.all(BauhausDesign.space2),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.onSecondary,
                            borderRadius: BorderRadius.circular(
                              BauhausDesign.radiusSm,
                            ),
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                              width: 1,
                            ),
                          ),
                          child: Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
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

  /// Build search bar widget
  Widget _buildSearchBar() {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(
                  left: BauhausDesign.space4,
                  top: BauhausDesign.space4,
                  bottom: BauhausDesign.space2,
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
                  onChanged: _filterUsers,
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context)!.searchEmployeesHint,
                    hintStyle: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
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
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                            tooltip: l10n.clearSearch,
                            onPressed: () {
                              _searchController.clear();
                              _filterUsers('');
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
                bottom: BauhausDesign.space2,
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
                onPressed: () =>
                    setState(() => _sortAscending = !_sortAscending),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: BauhausDesign.space4,
            vertical: BauhausDesign.space2,
          ),
          child: Row(
            children: [
              _buildRoleChip('all', l10n.statusAll),
              const SizedBox(width: BauhausDesign.space2),
              _buildRoleChip('admin', l10n.roleAdmin),
              const SizedBox(width: BauhausDesign.space2),
              _buildRoleChip('employee', l10n.roleEmployee),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRoleChip(String value, String label) {
    final selected = _roleFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _roleFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: BauhausDesign.space3,
          vertical: BauhausDesign.space2,
        ),
        decoration: BoxDecoration(
          // Selected uses the primary yellow so the active filter reads as
          // clearly picked in both themes; a fixed `outline` fill would put
          // dark-on-dark text in dark mode.
          color: selected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 1.5,
          ),
          boxShadow: selected ? const [BauhausDesign.shadowHardSm] : [],
        ),
        child: Text(
          label.toUpperCase(),
          style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
            color: selected
                ? BauhausDesign.readableOnColor(
                    Theme.of(context).colorScheme.primary,
                  )
                : Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  /// Build empty state widget
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _isSearching ? Icons.search_off : Icons.people_outline,
            size: 64,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          const SizedBox(height: BauhausDesign.space4),
          Text(
            _isSearching
                ? AppLocalizations.of(context)!.noEmployeesFound
                : AppLocalizations.of(context)!.noEmployeesYet,
            style: TerminalTheme.textTheme(context).titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            _isSearching
                ? AppLocalizations.of(context)!.adjustSearchTerms
                : AppLocalizations.of(context)!.addEmployeesToStart,
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: BauhausDesign.space6),
          BauhausButton(
            text: _isSearching
                ? AppLocalizations.of(context)!.clearSearch
                : AppLocalizations.of(context)!.retryButton,
            icon: _isSearching ? Icons.clear : Icons.refresh,
            onPressed: () {
              if (_isSearching) {
                _searchController.clear();
                _filterUsers('');
              } else {
                _refreshUsers();
              }
            },
          ),
        ],
      ),
    );
  }

  /// Build error state widget
  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: TerminalTheme.error),
          const SizedBox(height: BauhausDesign.space4),
          Text(
            AppLocalizations.of(context)!.errorLoadingEmployees,
            style: TerminalTheme.textTheme(context).titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w500,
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
            onPressed: () {
              setState(() {
                futureUserData = _apiMethod.fetchUserData();
              });
            },
          ),
        ],
      ),
    );
  }

  /// Reload employee data from the backend (pull-to-refresh).
  Future<void> _refreshUsers() async {
    try {
      final future = _apiMethod.fetchUserData();
      setState(() {
        futureUserData = future;
        _searchController.clear();
        _allUsers = [];
        _filteredUsers = [];
        _isSearching = false;
      });
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        centerTitle: true,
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
          ),
          tooltip: AppLocalizations.of(context)!.backButton,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Employee List',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: FutureBuilder<List<User>>(
              future: futureUserData,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        TerminalTheme.primary,
                      ),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return _buildErrorState(snapshot.error.toString());
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyState();
                }

                // Update the user lists when data is available
                if (_allUsers.isEmpty) {
                  _allUsers = _extractEmployeeUsers(snapshot.data!);
                  _filteredUsers = _allUsers;
                }

                final base = _filteredUsers.isEmpty && !_isSearching
                    ? _allUsers
                    : _filteredUsers;
                final usersToShow = [...base]
                  ..retainWhere(
                    (u) =>
                        _roleFilter == 'all' ||
                        (_roleFilter == 'admin' && u.role == UserRole.admin) ||
                        (_roleFilter == 'employee' &&
                            u.role == UserRole.employee),
                  )
                  ..sort(
                    (a, b) => _sortAscending
                        ? a.name.toLowerCase().compareTo(b.name.toLowerCase())
                        : b.name.toLowerCase().compareTo(a.name.toLowerCase()),
                  );

                if (usersToShow.isEmpty && _isSearching) {
                  return _buildEmptyState();
                }

                return RefreshIndicator(
                  onRefresh: _refreshUsers,
                  color: TerminalTheme.primary,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(
                      bottom: BauhausDesign.space4,
                    ),
                    itemCount: usersToShow.length,
                    itemBuilder: (context, index) {
                      return _buildEmployeeCard(usersToShow[index], index);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
