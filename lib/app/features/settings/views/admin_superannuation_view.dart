import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/settings/widgets/superannuation_details_form.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Admin: choose an employee (or themselves) to view/update superannuation
/// details used on payslips.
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
        _error =
            response['message']?.toString() ?? 'Could not load employees';
      });
      return;
    }
    final raw = response['employees'];
    final list = (raw is List)
        ? raw
              .whereType<Map>()
              .map((e) => e.cast<String, dynamic>())
              .toList()
        : <Map<String, dynamic>>[];
    setState(() {
      _employees = list;
      _loading = false;
    });
  }

  String _displayName(Map<String, dynamic> employee) {
    final name =
        '${employee['firstName'] ?? ''} ${employee['lastName'] ?? ''}'.trim();
    return name.isNotEmpty ? name : (employee['email']?.toString() ?? 'Employee');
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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'SUPERANNUATION',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: colorScheme.onSurface, width: 2)),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? ListView(
                padding: const EdgeInsets.all(BauhausDesign.space6),
                children: [
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TerminalTheme.textTheme(context).bodyMedium,
                  ),
                  const SizedBox(height: BauhausDesign.space4),
                  BauhausActionButton(
                    text: 'RETRY',
                    icon: Icons.refresh_rounded,
                    onPressed: _load,
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(BauhausDesign.space5),
                children: [
                  Text(
                    'Employee superannuation',
                    style: TerminalTheme.textTheme(context).headlineMedium,
                  ),
                  const SizedBox(height: BauhausDesign.space2),
                  Text(
                    'View or update the super fund and member number shown on '
                    'each person\'s payslip. Includes your own details.',
                    style: TerminalTheme.textTheme(context).bodyMedium,
                  ),
                  const SizedBox(height: BauhausDesign.space4),
                  TextField(
                    key: const Key('admin-super-search'),
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: const InputDecoration(
                      hintText: 'Search by name or email',
                      prefixIcon: Icon(Icons.search_rounded),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: BauhausDesign.space4),
                  if (_filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No employees match this search.',
                        textAlign: TextAlign.center,
                        style: TerminalTheme.textTheme(context).bodyMedium,
                      ),
                    )
                  else
                    for (final employee in _filtered) ...[
                      _buildEmployeeCard(context, employee),
                      const SizedBox(height: BauhausDesign.space3),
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
    final colorScheme = Theme.of(context).colorScheme;
    final email = (employee['email'] ?? '').toString();
    final isSelf =
        widget.adminEmail.isNotEmpty &&
        email.toLowerCase() == widget.adminEmail.toLowerCase();
    final name = _displayName(employee);
    final role = (employee['role'] ?? '').toString();
    final roleLower = role.toLowerCase();
    final isAdminRole = roleLower == 'admin' || roleLower == 'owner';
    final accent = isAdminRole ? TerminalTheme.info : TerminalTheme.secondary;
    final accentInk = BauhausDesign.readableOnColor(accent);
    final userId = (employee['_id'] ?? employee['id'] ?? '').toString();

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
        boxShadow: const [BauhausDesign.shadowHardSm],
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
          child: Padding(
            padding: const EdgeInsets.all(BauhausDesign.space3),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent,
                    border: Border.all(
                      color: colorScheme.outline,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'E',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: accentInk,
                    ),
                  ),
                ),
                const SizedBox(width: BauhausDesign.space3),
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
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ),
                          if (isSelf) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: TerminalTheme.info,
                                border: Border.all(
                                  color: colorScheme.outline,
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                'YOU',
                                style: GoogleFonts.inter(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                  color: BauhausDesign.readableOnColor(
                                    TerminalTheme.info,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (role.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accent,
                            border: Border.all(
                              color: colorScheme.outline,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            role.toUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                              color: accentInk,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: BauhausDesign.space2),
                Icon(Icons.chevron_right_rounded, color: colorScheme.onSurface),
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
    final data = (response['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final superannuation = data['superannuation'];
    _superStep = superannuation is Map
        ? superannuation.cast<String, dynamic>()
        : const {};
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final api = ref.read(app_providers.apiMethodProvider);
    final displayName = widget.employeeName.isNotEmpty
        ? widget.employeeName
        : widget.employeeEmail;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'EMPLOYEE SUPER',
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: colorScheme.onPrimary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.0,
          ),
        ),
        centerTitle: true,
        backgroundColor: TerminalTheme.primary,
        foregroundColor: colorScheme.onPrimary,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(bottom: BorderSide(color: colorScheme.onSurface, width: 2)),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back, color: colorScheme.onPrimary),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(BauhausDesign.space6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _loadError!,
                      textAlign: TextAlign.center,
                      style: TerminalTheme.textTheme(context).bodyMedium,
                    ),
                    const SizedBox(height: BauhausDesign.space4),
                    BauhausActionButton(
                      text: 'RETRY',
                      icon: Icons.refresh_rounded,
                      onPressed: _load,
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(BauhausDesign.space5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: TerminalTheme.textTheme(context).headlineMedium,
                  ),
                  if (widget.employeeEmail.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      widget.employeeEmail,
                      style: TerminalTheme.textTheme(context).bodyMedium,
                    ),
                  ],
                  const SizedBox(height: BauhausDesign.space4),
                  SuperannuationDetailsForm(
                    initialData: _superStep,
                    onSave: (data) =>
                        api.updateEmployeeSuperannuation(widget.userId, data),
                  ),
                  const SizedBox(height: BauhausDesign.space6),
                ],
              ),
            ),
    );
  }
}
