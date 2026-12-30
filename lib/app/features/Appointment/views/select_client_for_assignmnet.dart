import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/Appointment/views/schedule_assignment.dart';
import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/client/models/client_model.dart';
import 'package:carenest/app/features/client/views/add_client_details_view.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  String _segmentFilter = 'all';

  @override
  void initState() {
    super.initState();
    final apiMethod = ref.read(app_providers.apiMethodProvider);
    futureClientsData = apiMethod.fetchClientData();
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

  String _safeClientName(Patient client) {
    final first = client.clientFirstName?.trim() ?? '';
    final last = client.clientLastName?.trim() ?? '';
    final combined = '$first $last'.trim();
    if (combined.isNotEmpty) return combined;
    final name = client.clientName?.trim() ?? '';
    if (name.isNotEmpty && !name.contains('@')) return name;
    return 'Participant';
  }

  String _safeWorkerName(String raw) {
    final cleaned = raw.trim();
    if (cleaned.isEmpty || cleaned.contains('@')) return 'Employee';
    return cleaned;
  }

  bool _isSilClient(Patient client) {
    final sil = client.sil;
    if (sil == null) return false;
    return (sil.propertyId?.trim().isNotEmpty ?? false) ||
        (sil.rosterOfCareId?.trim().isNotEmpty ?? false) ||
        (sil.roomId?.trim().isNotEmpty ?? false);
  }

  String _formatFundingType(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'ndia_managed':
        return 'NDIA MANAGED';
      case 'self_managed':
        return 'SELF MANAGED';
      case 'combination':
        return 'COMBINATION';
      case 'plan_managed':
      default:
        return 'PLAN MANAGED';
    }
  }

  void _filterClients(String query) {
    final needle = query.trim().toLowerCase();
    setState(() {
      if (needle.isEmpty) {
        _filteredClients = _allClients;
        _isSearching = false;
      } else {
        _isSearching = true;
        _filteredClients = _allClients.where((client) {
          final name = _safeClientName(client).toLowerCase();
          final city = (client.clientCity ?? '').toLowerCase();
          final funding = _formatFundingType(client.fundingType).toLowerCase();
          final business = (client.businessName ?? '').toLowerCase();
          return name.contains(needle) ||
              city.contains(needle) ||
              funding.contains(needle) ||
              business.contains(needle) ||
              client.clientEmail.toLowerCase().contains(needle);
        }).toList();
      }
    });
  }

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

  Future<void> _refreshClients() async {
    try {
      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final future = apiMethod.fetchClientData();
      setState(() {
        futureClientsData = future;
        _searchController.clear();
        _allClients = [];
        _filteredClients = [];
        _isSearching = false;
      });
      await future;
    } catch (_) {}
  }

  List<Patient> _applyFiltersAndSort(List<Patient> source) {
    final filtered = source.where((client) {
      if (_segmentFilter == 'active') return client.isActive;
      if (_segmentFilter == 'sil') return _isSilClient(client);
      return true;
    }).toList();

    filtered.sort((a, b) {
      final nameA = _safeClientName(a).toLowerCase();
      final nameB = _safeClientName(b).toLowerCase();
      return _sortAscending ? nameA.compareTo(nameB) : nameB.compareTo(nameA);
    });
    return filtered;
  }

  void _showConfirmationDialog(BuildContext context, Patient client) {
    final clientName = _safeClientName(client);
    final workerName = _safeWorkerName(widget.userName);
    final ambient = TerminalTheme.ambient(context);

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return Theme(
          data: ambient,
          child: Builder(
            builder: (innerContext) {
              final t = TerminalTheme.forContext(innerContext);
              return BauhausDialog(
                tone: BauhausDialogTone.primary,
                icon: Icons.assignment_ind_outlined,
                title: Text('CONFIRM ASSIGNMENT'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Assign $clientName to $workerName?',
                      style: t.display(
                        size: 16,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TerminalPanel(
                      color: t.card,
                      borderColor: t.line,
                      stripeColor: t.cobalt,
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          TerminalMonogramTile(
                            name: clientName,
                            accent: t.cobalt,
                            size: 36,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  clientName.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.display(
                                    size: 13,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _formatFundingType(client.fundingType),
                                  style: t.mono(
                                    size: 10,
                                    weight: FontWeight.w700,
                                    color: t.muted,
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
                actions: [
                  TerminalActionButton(
                    label: 'CANCEL',
                    outlined: true,
                    expand: false,
                    height: 40,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                  TerminalActionButton(
                    label: 'CONFIRM',
                    expand: false,
                    height: 40,
                    background: t.lime,
                    foreground: terminalInkOn(t.lime),
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      Future.delayed(const Duration(milliseconds: 100), () {
                        if (!mounted) return;
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ScheduleAssignment(
                              userEmail: widget.userEmail,
                              userFullName: workerName,
                              clientEmail: client.clientEmail,
                              clientFullName: clientName,
                              clientId:
                                  (client.id != null &&
                                      client.id!.trim().isNotEmpty)
                                  ? client.id
                                  : client.clientEmail,
                              silContext: widget.silContext,
                            ),
                          ),
                        );
                      });
                    },
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildSearchAndFilters(
    BuildContext context,
    AppLocalizations l10n,
    int displayedCount,
  ) {
    final t = TerminalTheme.forContext(context);
    final segments = <(String, String)>[
      ('all', l10n.statusAll),
      ('active', 'ACTIVE'),
      ('sil', 'SIL'),
    ];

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
                  onChanged: _filterClients,
                  hintText: l10n.searchClientsHint.toUpperCase(),
                  prefixIcon: Icon(Icons.search, color: t.muted, size: 18),
                  suffixIcon: _isSearching
                      ? IconButton(
                          icon: Icon(Icons.clear, color: t.muted, size: 18),
                          tooltip: l10n.clearSearch,
                          onPressed: () {
                            _searchController.clear();
                            _filterClients('');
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
          Row(
            children: [
              for (var i = 0; i < segments.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                InkWell(
                  onTap: () => setState(() => _segmentFilter = segments[i].$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _segmentFilter == segments[i].$1
                          ? t.lime
                          : t.panel,
                      border: Border.all(
                        color: _segmentFilter == segments[i].$1
                            ? t.lime
                            : t.line,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      segments[i].$2.toUpperCase(),
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w800,
                        color: _segmentFilter == segments[i].$1
                            ? terminalInkOn(t.lime)
                            : t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Text(
                '$displayedCount ${displayedCount == 1 ? 'RECORD' : 'RECORDS'}',
                style: t
                    .mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 0.7,
                    )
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

  Widget _buildClientCard(BuildContext context, Patient client, int index) {
    final t = TerminalTheme.forContext(context);
    final displayName = _safeClientName(client);
    final isSil = _isSilClient(client);
    final accent = index.isEven ? t.cobalt : t.lime;

    final metaParts = <String>[
      _formatFundingType(client.fundingType),
      if (isSil) 'SIL',
      if ((client.clientCity ?? '').trim().isNotEmpty)
        client.clientCity!.trim().toUpperCase(),
    ];

    final planStatus = client.plan?.status.trim().toLowerCase() ?? '';
    final statusBadgeLabel = !client.isActive
        ? 'INACTIVE'
        : isSil
        ? 'SIL PARTICIPANT'
        : planStatus == 'active'
        ? 'PLAN ACTIVE'
        : client.activationPending
        ? 'PENDING SETUP'
        : 'ACTIVE CLIENT';
    final statusBadgeColor = !client.isActive
        ? t.error
        : isSil
        ? t.cobalt
        : client.activationPending
        ? t.orange
        : t.lime;

    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 220 + (index.clamp(0, 6) * 40)),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 14 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _showConfirmationDialog(context, client),
            child: TerminalPanel(
              color: t.panel,
              borderColor: t.line,
              borderWidth: 1,
              stripeColor: accent,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              child: Row(
                children: [
                  TerminalMonogramTile(
                    name: displayName,
                    accent: t.text,
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.display(
                            size: 16,
                            weight: FontWeight.w800,
                            color: t.text,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          metaParts.join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w600,
                            color: t.muted,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            TerminalStatusChip(
                              label: statusBadgeLabel,
                              color: statusBadgeColor,
                              fontSize: 9.5,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                            ),
                            if (client.businessName != null &&
                                client.businessName!.trim().isNotEmpty)
                              TerminalStatusChip(
                                label: client.businessName!.trim(),
                                color: t.cobalt,
                                fontSize: 9.5,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.chevron_right, color: t.muted, size: 22),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context, AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(strokeWidth: 3, color: t.lime),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.loadingClients.toUpperCase(),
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

  Widget _buildErrorState(
    BuildContext context,
    AppLocalizations l10n,
    String error,
  ) {
    final t = TerminalTheme.forContext(context);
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
                l10n.errorLoadingClients(error).toUpperCase(),
                textAlign: TextAlign.center,
                style: t.display(size: 15, weight: FontWeight.w800),
              ),
              const SizedBox(height: 18),
              TerminalActionButton(
                label: l10n.retryButton,
                icon: Icons.refresh,
                background: t.error,
                foreground: terminalInkOn(t.error),
                onPressed: _retryLoad,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, AppLocalizations l10n) {
    final t = TerminalTheme.forContext(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          borderWidth: 1.5,
          stripeColor: t.cobalt,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.people_outline, size: 34, color: t.muted),
              const SizedBox(height: 12),
              Text(
                l10n.noClientsFound.toUpperCase(),
                textAlign: TextAlign.center,
                style: t.display(size: 16, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.noClientsAvailable,
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
              const SizedBox(height: 18),
              TerminalActionButton(
                label: l10n.addClient,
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
        ),
      ),
    );
  }

  Widget _buildNoSearchResultsState(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final t = TerminalTheme.forContext(context);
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
              Icon(Icons.search_off, size: 34, color: t.muted),
              const SizedBox(height: 12),
              Text(
                l10n.noResultsFound.toUpperCase(),
                textAlign: TextAlign.center,
                style: t.display(size: 16, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.adjustSearchTerms,
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
              const SizedBox(height: 18),
              TerminalActionButton(
                label: l10n.clearSearch,
                icon: Icons.clear,
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _segmentFilter = 'all';
                    _filteredClients = _allClients;
                    _isSearching = false;
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final workerName = _safeWorkerName(widget.userName);

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) async {
              if (didPop) return;
              await _returnToAdminDashboard();
            },
            child: Scaffold(
              backgroundColor: t.bg,
              appBar: TerminalAppBar(
                title: 'SELECT CLIENT',
                subtitle: 'FOR $workerName',
                centerTitle: false,
                onBack: _returnToAdminDashboard,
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
                          widget.silContext != null
                              ? 'SIL // ASSIGN'
                              : 'NDIS // ASSIGN',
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
              body: FadeTransition(
                opacity: _fadeAnimation,
                child: FutureBuilder<List<Patient>>(
                  future: futureClientsData,
                  builder: (context, snapshot) {
                    final isLoaded =
                        snapshot.connectionState != ConnectionState.waiting &&
                        !snapshot.hasError &&
                        snapshot.hasData &&
                        snapshot.data!.isNotEmpty;

                    if (isLoaded && _allClients.isEmpty) {
                      _allClients = snapshot.data!;
                      if (!_isSearching) {
                        _filteredClients = _allClients;
                      }
                    }

                    final base = _isSearching ? _filteredClients : _allClients;
                    final clientsToShow = isLoaded
                        ? _applyFiltersAndSort(base)
                        : <Patient>[];

                    return Column(
                      children: [
                        _buildSearchAndFilters(
                          context,
                          l10n,
                          clientsToShow.length,
                        ),
                        Divider(color: t.line, height: 1, thickness: 1),
                        Expanded(
                          child: () {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return _buildLoadingState(context, l10n);
                            }
                            if (snapshot.hasError) {
                              return _buildErrorState(
                                context,
                                l10n,
                                snapshot.error.toString(),
                              );
                            }
                            if (!snapshot.hasData || snapshot.data!.isEmpty) {
                              return _buildEmptyState(context, l10n);
                            }
                            if (clientsToShow.isEmpty) {
                              return _buildNoSearchResultsState(context, l10n);
                            }
                            return RefreshIndicator(
                              onRefresh: _refreshClients,
                              color: t.lime,
                              backgroundColor: t.panel,
                              child: ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  12,
                                  14,
                                  24,
                                ),
                                itemCount: clientsToShow.length,
                                itemBuilder: (context, index) =>
                                    _buildClientCard(
                                      context,
                                      clientsToShow[index],
                                      index,
                                    ),
                              ),
                            );
                          }(),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
