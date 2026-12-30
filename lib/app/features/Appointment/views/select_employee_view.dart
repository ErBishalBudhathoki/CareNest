import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/Appointment/views/select_client_for_assignmnet.dart';
import 'package:carenest/app/features/auth/models/user_model.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/profile_image_widget.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  String _safeEmployeeName(String rawName) {
    final cleaned = rawName.trim();
    if (cleaned.isEmpty || cleaned.contains('@')) {
      return 'Employee';
    }
    return cleaned;
  }

  @override
  void initState() {
    super.initState();
    _apiMethod = ref.read(app_providers.apiMethodProvider);
    futureUserData = _apiMethod.fetchUserData();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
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
    final needle = query.trim().toLowerCase();
    setState(() {
      if (needle.isEmpty) {
        _filteredUsers = _allUsers;
        _isSearching = false;
      } else {
        _isSearching = true;
        _filteredUsers = _allUsers
            .where(
              (user) =>
                  user.name.toLowerCase().contains(needle) ||
                  (user.jobRole?.toLowerCase().contains(needle) ?? false) ||
                  (user.employmentType?.toLowerCase().contains(needle) ??
                      false) ||
                  user.email.toLowerCase().contains(needle),
            )
            .toList();
      }
    });
  }

  void _openClientSelection(User user) {
    final displayName = _safeEmployeeName(user.name);
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            SelectClientForAssignment(
              userName: displayName,
              userEmail: user.email,
              silContext: widget.silContext,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;
          final tween = Tween(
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
  }

  Widget _buildRoleTabs(BuildContext context, AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    final totalCount = _allUsers.length;
    final adminCount = _allUsers.where((u) => u.role == UserRole.admin).length;
    final employeeCount = _allUsers
        .where((u) => u.role == UserRole.employee)
        .length;

    final tabs = <(String, String)>[
      (
        'all',
        totalCount > 0 ? '${l10n.statusAll} ($totalCount)' : l10n.statusAll,
      ),
      (
        'admin',
        adminCount > 0 ? '${l10n.roleAdmin} ($adminCount)' : l10n.roleAdmin,
      ),
      (
        'employee',
        employeeCount > 0
            ? '${l10n.roleEmployee} ($employeeCount)'
            : l10n.roleEmployee,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            if (i > 0) Container(width: 1, height: 38, color: t.line),
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _roleFilter = tabs[i].$1),
                child: Container(
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _roleFilter == tabs[i].$1 ? t.lime : t.panel,
                  ),
                  child: Text(
                    tabs[i].$2.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: _roleFilter == tabs[i].$1
                          ? terminalInkOn(t.lime)
                          : t.muted,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    return Container(
      color: t.bg,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: BauhausTextField(
                  controller: _searchController,
                  onChanged: _filterUsers,
                  hintText: l10n.searchEmployeesHint.toUpperCase(),
                  prefixIcon: Icon(Icons.search, color: t.muted, size: 18),
                  suffixIcon: _isSearching
                      ? IconButton(
                          icon: Icon(Icons.clear, color: t.muted, size: 18),
                          tooltip: l10n.clearSearch,
                          onPressed: () {
                            _searchController.clear();
                            _filterUsers('');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: t.card,
                child: InkWell(
                  onTap: () => setState(() => _sortAscending = !_sortAscending),
                  child: Tooltip(
                    message: _sortAscending ? l10n.sortAZ : l10n.sortZA,
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(color: t.line, width: 1.5),
                      ),
                      child: Icon(Icons.sort_by_alpha, color: t.text, size: 20),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildRoleTabs(context, l10n),
        ],
      ),
    );
  }

  Widget _buildEmployeeCard(BuildContext context, User user, int index) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final displayName = _safeEmployeeName(user.name);
    final isAdmin = user.role == UserRole.admin;
    final roleLabel = isAdmin ? l10n.roleAdmin : l10n.roleEmployee;
    final accent = isAdmin ? t.cobalt : t.lime;

    final metaParts = <String>[roleLabel.toUpperCase()];
    final jobRole = user.jobRole?.trim();
    if (jobRole != null && jobRole.isNotEmpty) {
      metaParts.add(jobRole.toUpperCase());
    }
    final empType = user.employmentType?.trim();
    if (empType != null && empType.isNotEmpty) {
      metaParts.add(empType.toUpperCase());
    }

    final tags = <(String, Color)>[
      (roleLabel, accent),
      if (user.classificationLevel != null &&
          user.classificationLevel!.trim().isNotEmpty)
        (user.classificationLevel!.trim(), t.cobalt),
      if (user.payType != null && user.payType!.trim().isNotEmpty)
        (user.payType!.trim(), t.orange),
      for (final allowance in user.activeAllowances.take(2))
        if (allowance.trim().isNotEmpty) (allowance.trim(), t.cobalt),
    ];

    final hasProfilePic =
        user.profilePic != null && user.profilePic!.trim().isNotEmpty;

    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 18 * (1 - _fadeAnimation.value)),
          child: Opacity(opacity: _fadeAnimation.value, child: child),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _openClientSelection(user),
            child: TerminalPanel(
              color: t.panel,
              borderColor: t.line,
              borderWidth: 1,
              stripeColor: accent,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (hasProfilePic)
                        ProfileImageWidget(
                          imageUrl: user.profilePic,
                          size: 46,
                          shape: BoxShape.rectangle,
                          borderRadius: BorderRadius.zero,
                          borderWidth: 1.5,
                          borderColor: accent,
                          elevation: 0,
                          showLoading: true,
                          errorBuilder: (_, _) => TerminalMonogramTile(
                            name: displayName,
                            accent: accent,
                            size: 46,
                          ),
                        )
                      else
                        TerminalMonogramTile(
                          name: displayName,
                          accent: accent,
                          size: 46,
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.display(
                                size: 15,
                                weight: FontWeight.w800,
                                color: t.text,
                                letterSpacing: 0.4,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              metaParts.join(' • '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w700,
                                color: accent,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      TerminalActionButton(
                        label: 'SELECT',
                        expand: false,
                        height: 34,
                        background: t.lime,
                        foreground: terminalInkOn(t.lime),
                        borderColor: t.line,
                        onPressed: () => _openClientSelection(user),
                      ),
                    ],
                  ),
                  if (tags.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final tag in tags)
                          TerminalStatusChip(
                            label: tag.$1,
                            color: tag.$2,
                            fontSize: 9.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (user.standardHoursPerDay != null &&
                      user.standardHoursPerDay! > 0) ...[
                    const SizedBox(height: 10),
                    Divider(color: t.line, height: 1, thickness: 1),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'STANDARD SHIFT CAP',
                          style: t.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                        Text(
                          '${user.standardHoursPerDay} HRS / DAY',
                          style: t
                              .mono(
                                size: 10,
                                weight: FontWeight.w800,
                                color: t.text,
                                letterSpacing: 0.6,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final hasFilter = _isSearching || _roleFilter != 'all';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1.5,
          stripeColor: t.orange,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.card,
                  border: Border.all(color: t.line, width: 1.5),
                ),
                child: Icon(
                  hasFilter ? Icons.search_off : Icons.people_outline,
                  size: 24,
                  color: t.muted,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                (hasFilter ? l10n.noEmployeesFound : l10n.noEmployeesYet)
                    .toUpperCase(),
                textAlign: TextAlign.center,
                style: t.display(size: 16, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                hasFilter ? l10n.adjustSearchTerms : l10n.addEmployeesToStart,
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              TerminalActionButton(
                label: hasFilter ? l10n.clearSearch : l10n.retryButton,
                icon: hasFilter ? Icons.clear : Icons.refresh,
                onPressed: () {
                  if (hasFilter) {
                    _searchController.clear();
                    setState(() {
                      _roleFilter = 'all';
                      _filteredUsers = _allUsers;
                      _isSearching = false;
                    });
                  } else {
                    _refreshUsers();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String error) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.error,
          borderWidth: 1.5,
          stripeColor: t.error,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TerminalStatusChip(label: 'LOAD ERROR', color: t.error),
              const SizedBox(height: 12),
              Text(
                l10n.errorLoadingEmployees.toUpperCase(),
                textAlign: TextAlign.center,
                style: t.display(size: 16, weight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                error,
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              TerminalActionButton(
                label: l10n.retryButton,
                icon: Icons.refresh,
                background: t.error,
                foreground: terminalInkOn(t.error),
                onPressed: () {
                  setState(() {
                    futureUserData = _apiMethod.fetchUserData();
                  });
                },
              ),
            ],
          ),
        ),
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
    final l10n = AppLocalizations.of(context)!;
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final isSil = widget.silContext != null;
          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: 'SELECT WORKER',
              subtitle: isSil ? 'SIL SHIFT ASSIGNMENT' : 'SHIFT ASSIGNMENT',
              centerTitle: false,
              actions: [
                Center(
                  heightFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: t.onPrimary, width: 1.2),
                      ),
                      child: Text(
                        isSil ? 'SIL // ROSTER' : 'NDIS // STAFF',
                        style: t.mono(
                          size: 9.5,
                          weight: FontWeight.w800,
                          color: t.onPrimary,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            body: Column(
              children: [
                _buildSearchBar(context, l10n),
                Divider(color: t.line, height: 1, thickness: 1),
                Expanded(
                  child: FutureBuilder<List<User>>(
                    future: futureUserData,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 32,
                                height: 32,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: t.lime,
                                ),
                              ),
                              const SizedBox(height: BauhausDesign.space3),
                              Text(
                                'LOADING STAFF DIRECTORY...',
                                style: t.mono(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: t.muted,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return _buildErrorState(
                          context,
                          snapshot.error.toString(),
                        );
                      }

                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return _buildEmptyState(context);
                      }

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
                              (_roleFilter == 'admin' &&
                                  u.role == UserRole.admin) ||
                              (_roleFilter == 'employee' &&
                                  u.role == UserRole.employee),
                        )
                        ..sort((a, b) {
                          final nameA = _safeEmployeeName(a.name).toLowerCase();
                          final nameB = _safeEmployeeName(b.name).toLowerCase();
                          return _sortAscending
                              ? nameA.compareTo(nameB)
                              : nameB.compareTo(nameA);
                        });

                      if (usersToShow.isEmpty) {
                        return _buildEmptyState(context);
                      }

                      return RefreshIndicator(
                        onRefresh: _refreshUsers,
                        color: t.lime,
                        backgroundColor: t.panel,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                          itemCount: usersToShow.length + 1,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: TerminalSectionBar(
                                  title: '01 // ASSIGNABLE STAFF',
                                  trailing:
                                      '${usersToShow.length} ${usersToShow.length == 1 ? 'RECORD' : 'RECORDS'}',
                                  accent: t.lime,
                                ),
                              );
                            }
                            return _buildEmployeeCard(
                              context,
                              usersToShow[index - 1],
                              index - 1,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
