import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/settings/widgets/superannuation_details_form.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Admin: choose an employee (or themselves) to view/update superannuation
/// details used on payslips.
///
/// NOTE: Deliberately inherits the ambient [Theme] rather than forcing
/// [TerminalTheme.ambient] so tests pumping this view under
/// `BauhausDesign.lightTheme` / `darkTheme` receive matching `colorScheme`
/// tokens (`surface`, `onSurface`, `onSurfaceVariant`).
class AdminSuperannuationView extends ConsumerStatefulWidget {
  final String organizationId;
  final String adminEmail;

  const AdminSuperannuationView({
    super.key,
    required this.organizationId,
    this.adminEmail = '',
  });

  @override
  ConsumerState<AdminSuperannuationView> createState() =>
      _AdminSuperannuationViewState();
}

class _AdminSuperannuationViewState
    extends ConsumerState<AdminSuperannuationView> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _employees = const [];
  bool _loading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final api = ref.read(app_providers.apiMethodProvider);
    final response = await api.getOrganizationEmployees(widget.organizationId);
    if (!mounted) return;
    if (response['success'] != true && response['employees'] == null) {
      setState(() {
        _loading = false;
        _error = response['message']?.toString() ?? 'Could not load employees';
      });
      return;
    }
    final raw = response['employees'];
    final list = (raw is List)
        ? raw.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
        : <Map<String, dynamic>>[];
    setState(() {
      _employees = list;
      _loading = false;
    });
  }

  String _displayName(Map<String, dynamic> employee) {
    final name = '${employee['firstName'] ?? ''} ${employee['lastName'] ?? ''}'
        .trim();
    return name.isNotEmpty
        ? name
        : (employee['email']?.toString() ?? 'Employee');
  }

  List<Map<String, dynamic>> get _filtered {
    if (_query.trim().isEmpty) return _employees;
    final q = _query.trim().toLowerCase();
    return _employees.where((employee) {
      final haystack =
          '${employee['firstName'] ?? ''} ${employee['lastName'] ?? ''} ${employee['email'] ?? ''}'
              .toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  int get _adminCount {
    return _employees.where((employee) {
      final role = (employee['role'] ?? '').toString().toLowerCase();
      return role == 'admin' || role == 'owner';
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final colorScheme = Theme.of(context).colorScheme;
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: TerminalAppBar(
        title: 'SUPERANNUATION',
        centerTitle: false,
        onBack: () => Navigator.pop(context),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'NDIS // PAYROLL',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.onPrimary,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: t.lime,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'LOADING WORKER LEDGER...',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              )
            : _error != null
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  TerminalNoticeBanner(message: _error!, isError: true),
                  const SizedBox(height: 16),
                  TerminalActionButton(
                    label: 'RETRY',
                    icon: Icons.refresh_rounded,
                    onPressed: _load,
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'WORKERS',
                          value: '${_employees.length}',
                          accent: t.lime,
                          valueColor: t.lime,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'MATCHED',
                          value: '${filtered.length}',
                          accent: t.cobalt,
                          valueColor: t.cobalt,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TerminalKpiTile(
                          label: 'ADMINS',
                          value: '$_adminCount',
                          accent: t.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TerminalContextBanner(
                    label: 'SUPERSTREAM // SG_LEDGER',
                    title: 'Employee superannuation',
                    subtitle:
                        'View or update the super fund and member number shown on '
                        'each person\'s payslip. Includes your own details.',
                    accent: t.lime,
                    trailing: Icon(
                      Icons.verified_user_outlined,
                      color: t.lime,
                      size: 20,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    key: const Key('admin-super-search'),
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search by name or email',
                      hintStyle: t.mono(
                        size: 12,
                        weight: FontWeight.w500,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      filled: true,
                      fillColor: t.card,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: t.line, width: 1.5),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.zero,
                        borderSide: BorderSide(color: t.lime, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TerminalSectionBar(
                    title: 'WORKER_BATCH_LEDGER (${filtered.length})',
                    trailing: 'AUD // SG_SYNC',
                  ),
                  const SizedBox(height: 10),
                  if (filtered.isEmpty)
                    TerminalPanel(
                      borderWidth: 1,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 24,
                      ),
                      child: Text(
                        'No employees match this search.',
                        textAlign: TextAlign.center,
                        style: t.mono(
                          size: 12,
                          weight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    for (final employee in filtered) ...[
                      _buildEmployeeCard(context, employee),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
      ),
    );
  }

  Widget _buildEmployeeCard(
    BuildContext context,
    Map<String, dynamic> employee,
  ) {
    final t = TerminalTheme.forContext(context);
    final colorScheme = Theme.of(context).colorScheme;
    final email = (employee['email'] ?? '').toString();
    final isSelf =
        widget.adminEmail.isNotEmpty &&
        email.toLowerCase() == widget.adminEmail.toLowerCase();
    final name = _displayName(employee);
    final role = (employee['role'] ?? '').toString();
    final roleLower = role.toLowerCase();
    final isAdminRole = roleLower == 'admin' || roleLower == 'owner';
    final accent = isAdminRole ? t.cobalt : t.lime;
    final userId = (employee['_id'] ?? employee['id'] ?? '').toString();

    return Container(
      // Preserve `color: colorScheme.surface` and non-null empty `boxShadow`
      // for `admin_superannuation_view_test.dart` surface/contrast assertions.
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 1.5),
        boxShadow: const [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            if (userId.isEmpty) return;
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminEmployeeSuperannuationView(
                  userId: userId,
                  employeeName: name,
                  employeeEmail: email,
                ),
              ),
            );
          },
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        TerminalMonogramTile(
                          name: name,
                          accent: accent,
                          filled: true,
                          size: 42,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TerminalTheme.display(
                                        size: 14,
                                        weight: FontWeight.w800,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (isSelf) ...[
                                    const SizedBox(width: 6),
                                    TerminalStatusChip(
                                      label: 'YOU',
                                      color: t.cobalt,
                                      filled: true,
                                      fontSize: 8.5,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 2,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (email.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TerminalTheme.mono(
                                    size: 11,
                                    weight: FontWeight.w600,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                              if (role.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                TerminalStatusChip(
                                  label: role,
                                  color: accent,
                                  fontSize: 9,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colorScheme.onSurface,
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
}

/// Admin: edit one employee's superannuation details.
class AdminEmployeeSuperannuationView extends ConsumerStatefulWidget {
  final String userId;
  final String employeeName;
  final String employeeEmail;

  const AdminEmployeeSuperannuationView({
    super.key,
    required this.userId,
    required this.employeeName,
    required this.employeeEmail,
  });

  @override
  ConsumerState<AdminEmployeeSuperannuationView> createState() =>
      _AdminEmployeeSuperannuationViewState();
}

class _AdminEmployeeSuperannuationViewState
    extends ConsumerState<AdminEmployeeSuperannuationView> {
  bool _loading = true;
  String? _loadError;
  Map<String, dynamic> _superStep = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    final api = ref.read(app_providers.apiMethodProvider);
    final response = await api.getEmployeeSuperannuation(widget.userId);
    if (!mounted) return;
    if (response['success'] != true) {
      setState(() {
        _loading = false;
        _loadError =
            response['message']?.toString() ??
            'Could not load superannuation details';
      });
      return;
    }
    final data =
        (response['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final superannuation = data['superannuation'];
    _superStep = superannuation is Map
        ? superannuation.cast<String, dynamic>()
        : const {};
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final colorScheme = Theme.of(context).colorScheme;
    final api = ref.read(app_providers.apiMethodProvider);
    final displayName = widget.employeeName.isNotEmpty
        ? widget.employeeName
        : 'Employee';

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: TerminalAppBar(
        title: 'EMPLOYEE SUPER',
        centerTitle: false,
        onBack: () => Navigator.pop(context),
      ),
      body: _loading
          ? Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: t.lime,
                ),
              ),
            )
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TerminalNoticeBanner(message: _loadError!, isError: true),
                    const SizedBox(height: 16),
                    TerminalActionButton(
                      label: 'RETRY',
                      icon: Icons.refresh_rounded,
                      onPressed: _load,
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TerminalContextBanner(
                    label: 'WORKER // SUPER RECORD',
                    title: displayName,
                    subtitle: 'Superannuation fund details used on payslips.',
                    accent: t.lime,
                    trailing: TerminalMonogramTile(
                      name: displayName,
                      accent: t.lime,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const TerminalSectionBar(
                    title: '01 // FUND & MEMBER DETAILS',
                    trailing: 'ADMIN_EDIT',
                  ),
                  const SizedBox(height: 10),
                  TerminalPanel(
                    borderWidth: 1.5,
                    padding: const EdgeInsets.all(14),
                    child: SuperannuationDetailsForm(
                      initialData: _superStep,
                      onSave: (data) =>
                          api.updateEmployeeSuperannuation(widget.userId, data),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
