import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/auth/models/user_model.dart';
import 'package:carenest/app/features/bulk_actions/models/bulk_action_models.dart';
import 'package:carenest/app/features/bulk_actions/repositories/bulk_actions_repository.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/schedule/models/shift_model.dart';
import 'package:carenest/app/features/timesheet/models/timesheet_model.dart';
import 'package:carenest/app/features/timesheet/repositories/timesheet_repository.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ensures person/entity display labels never expose raw IDs or emails.
String _displayName(String? raw, {required String fallback}) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return fallback;
  if (value.contains('@')) return fallback;
  if (RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(value)) return fallback;
  return value;
}

String _resolveEmailToName(
  String? email,
  Map<String, String> namesByEmail, {
  required String fallback,
}) {
  final key = (email ?? '').trim().toLowerCase();
  if (key.isEmpty) return fallback;
  return _displayName(namesByEmail[key], fallback: fallback);
}

/// Bulk Actions View - Tabbed interface for all bulk operations.
/// Every tab loads live data and calls the real bulk endpoints; there are
/// no mock lists or simulated results anywhere in this screen.
class BulkActionsView extends ConsumerStatefulWidget {
  final String organizationId;
  final String userEmail;

  const BulkActionsView({
    super.key,
    required this.organizationId,
    required this.userEmail,
  });

  @override
  ConsumerState<BulkActionsView> createState() => _BulkActionsViewState();
}

class _BulkActionsViewState extends ConsumerState<BulkActionsView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: l10n.bulkActions,
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: t.onPrimary, width: 1.5),
                      ),
                      child: Text(
                        'NDIS // OPS',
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
                Container(
                  decoration: BoxDecoration(
                    color: t.panel,
                    border: Border(bottom: BorderSide(color: t.line, width: 2)),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: false,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(color: t.lime),
                    dividerColor: Colors.transparent,
                    labelColor: t.onPrimary,
                    unselectedLabelColor: t.muted,
                    labelStyle: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                    unselectedLabelStyle: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                    tabs: const [
                      Tab(text: 'TIMESHEETS'),
                      Tab(text: 'INVOICES'),
                      Tab(text: 'ASSIGNMENTS'),
                      Tab(text: 'MESSAGES'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _BulkTimesheetTab(
                        organizationId: widget.organizationId,
                        userEmail: widget.userEmail,
                      ),
                      _BulkInvoiceTab(organizationId: widget.organizationId),
                      _BulkAssignmentTab(organizationId: widget.organizationId),
                      _BulkMessagingTab(organizationId: widget.organizationId),
                    ],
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

// ============================================================================
// Shared list-state helpers
// ============================================================================

Widget _buildTabError(
  BuildContext context,
  String message,
  VoidCallback onRetry,
) {
  final l10n = AppLocalizations.of(context)!;
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          TerminalNoticeBanner(label: 'ERROR', message: message, isError: true),
          const SizedBox(height: 14),
          TerminalActionButton(
            label: l10n.retryCaps,
            icon: Icons.refresh,
            onPressed: onRetry,
            expand: false,
            uppercase: false,
          ),
        ],
      ),
    ),
  );
}

class _MatrixActionTile extends StatelessWidget {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final bool enabled;
  final VoidCallback? onTap;

  const _MatrixActionTile({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final activeAccent = enabled ? accent : t.line;
    final fg = enabled ? t.text : t.muted;

    return Material(
      color: enabled ? accent.withValues(alpha: 0.1) : t.panel,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(
              color: enabled ? accent : t.line,
              width: enabled ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(width: 3, height: 44, color: activeAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(icon, size: 18, color: activeAccent),
                        Text(
                          enabled ? 'READY' : 'LOCKED',
                          style: t.mono(
                            size: 8.5,
                            weight: FontWeight.w800,
                            color: enabled ? accent : t.muted,
                            letterSpacing: 0.7,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.mono(
                        size: 9,
                        weight: FontWeight.w600,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionBanner extends StatelessWidget {
  final String label;
  final String title;
  final String subtitle;
  final bool hasSelection;
  final VoidCallback onClear;

  const _SelectionBanner({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.hasSelection,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return TerminalContextBanner(
      label: label,
      title: title,
      subtitle: subtitle,
      accent: t.lime,
      trailing: hasSelection
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onClear,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: t.lime, width: 1.5),
                  ),
                  child: Text(
                    'CLEAR',
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

// ============================================================================
// Bulk Timesheet Tab
// ============================================================================

class _BulkTimesheetTab extends ConsumerStatefulWidget {
  final String organizationId;
  final String userEmail;

  const _BulkTimesheetTab({
    required this.organizationId,
    required this.userEmail,
  });

  @override
  ConsumerState<_BulkTimesheetTab> createState() => _BulkTimesheetTabState();
}

class _BulkTimesheetTabState extends ConsumerState<_BulkTimesheetTab> {
  final Set<String> _selectedTimesheets = {};
  Map<String, String> _namesByEmail = {};
  bool _isLoading = true;
  bool _isActing = false;
  String? _error;
  List<TimesheetEntry> _timesheets = [];

  @override
  void initState() {
    super.initState();
    _loadTimesheets();
  }

  Future<void> _loadTimesheets() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final now = DateTime.now();
      final items = await TimesheetRepository(apiMethod)
          .fetchOrganizationTimesheets(
            organizationId: widget.organizationId,
            startDate: now.subtract(const Duration(days: 30)),
            endDate: now,
            status: 'submitted',
          );
      final names = <String, String>{};
      try {
        final users = await apiMethod.fetchUserData();
        for (final u in users) {
          final emailKey = u.email.trim().toLowerCase();
          final cleanName = _displayName(u.name, fallback: '');
          if (emailKey.isNotEmpty && cleanName.isNotEmpty) {
            names[emailKey] = cleanName;
          }
        }
      } catch (_) {
        // Secondary lookup failure falls back to neutral label.
      }
      if (!mounted) return;
      setState(() {
        _timesheets = items;
        _namesByEmail = names;
        _selectedTimesheets.removeWhere((id) => items.every((t) => t.id != id));
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  BulkActionsRepository get _repo =>
      BulkActionsRepository(ref.read(app_providers.apiMethodProvider));

  Future<void> _approveTimesheets() async {
    final ids = _selectedTimesheets.toList();
    setState(() => _isActing = true);
    try {
      final result = await _repo.approveTimesheets(
        timesheetIds: ids,
        organizationId: widget.organizationId,
        approvedBy: widget.userEmail,
      );
      if (!mounted) return;
      final t = TerminalTheme.forContext(context);
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.bulkApproved(
              result.approvedCount.toString(),
              result.totalRequested.toString(),
            ),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.lime),
            ),
          ),
          backgroundColor: t.lime,
        ),
      );
      setState(() => _selectedTimesheets.clear());
      await _loadTimesheets();
    } catch (e) {
      if (!mounted) return;
      final t = TerminalTheme.forContext(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _rejectTimesheets() async {
    final reason = await _showRejectDialog();
    if (reason == null) return;
    final ids = _selectedTimesheets.toList();
    setState(() => _isActing = true);
    try {
      final result = await _repo.rejectTimesheets(
        timesheetIds: ids,
        organizationId: widget.organizationId,
        rejectedBy: widget.userEmail,
        reason: reason.isEmpty ? 'Rejected by admin' : reason,
      );
      if (!mounted) return;
      final t = TerminalTheme.forContext(context);
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.bulkRejected(
              result.rejectedCount.toString(),
              result.totalRequested.toString(),
            ),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
        ),
      );
      setState(() => _selectedTimesheets.clear());
      await _loadTimesheets();
    } catch (e) {
      if (!mounted) return;
      final t = TerminalTheme.forContext(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<String?> _showRejectDialog() async {
    final controller = TextEditingController();
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: t.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: t.error, width: 1.5),
        ),
        title: Text(
          l10n.bulkRejectTitle.toUpperCase(),
          style: t.display(size: 17, weight: FontWeight.w800, color: t.text),
        ),
        content: TextField(
          controller: controller,
          style: t.mono(size: 12, weight: FontWeight.w500, color: t.text),
          decoration: InputDecoration(
            hintText: l10n.bulkRejectReasonHint,
            filled: true,
            fillColor: t.card,
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel),
          ),
          TerminalActionButton(
            label: l10n.rejectAction,
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            background: t.error,
            expand: false,
            height: 38,
            uppercase: false,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final canAct = _selectedTimesheets.isNotEmpty && !_isActing && !_isLoading;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SelectionBanner(
                label: 'TIMESHEETS QUEUE',
                title: '${_selectedTimesheets.length} selected',
                subtitle: '${_timesheets.length} submitted items',
                hasSelection: _selectedTimesheets.isNotEmpty,
                onClear: () => setState(() => _selectedTimesheets.clear()),
              ),
              const SizedBox(height: 12),
              TerminalSectionBar(
                title: 'EXECUTION MATRIX',
                trailing: 'SELECT ACTION',
                accent: t.lime,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _MatrixActionTile(
                      label: l10n.approve,
                      subtitle: 'Verify & lock',
                      icon: Icons.check_circle,
                      accent: t.lime,
                      enabled: canAct,
                      onTap: () => _approveTimesheets(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MatrixActionTile(
                      label: l10n.reject,
                      subtitle: 'Return with note',
                      icon: Icons.cancel,
                      accent: t.error,
                      enabled: canAct,
                      onTap: () => _rejectTimesheets(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TerminalSectionBar(
                title: 'SUBMITTED QUEUE',
                trailing:
                    'SHOWING ${_selectedTimesheets.length} OF ${_timesheets.length}',
                accent: t.cobalt,
              ),
            ],
          ),
        ),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    final t = TerminalTheme.forContext(context);
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }
    if (_error != null) {
      return _buildTabError(context, _error!, _loadTimesheets);
    }
    if (_timesheets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            child: Text(
              AppLocalizations.of(context)!.noSubmittedTimesheets,
              style: t.mono(size: 12, weight: FontWeight.w600, color: t.muted),
            ),
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: t.lime,
      onRefresh: _loadTimesheets,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
        itemCount: _timesheets.length,
        itemBuilder: (context, index) {
          final entry = _timesheets[index];
          final isSelected = _selectedTimesheets.contains(entry.id);
          final hours = entry.totalHours?.toString() ?? entry.timeWorked ?? '';
          final date =
              entry.shiftDate ??
              entry.workDate?.toString().split(' ').first ??
              '';
          final workerName = _resolveEmailToName(
            entry.userEmail,
            _namesByEmail,
            fallback: 'Employee',
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: t.card,
              child: InkWell(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedTimesheets.remove(entry.id);
                    } else {
                      _selectedTimesheets.add(entry.id);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isSelected ? t.lime : t.line,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: isSelected,
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selectedTimesheets.add(entry.id);
                            } else {
                              _selectedTimesheets.remove(entry.id);
                            }
                          });
                        },
                      ),
                      TerminalMonogramTile(
                        name: workerName,
                        accent: isSelected ? t.lime : t.cobalt,
                        size: 38,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              workerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.display(
                                size: 14,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$date • $hours hours',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 10.5,
                                weight: FontWeight.w600,
                                color: t.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TerminalStatusChip(
                        label: (entry.status ?? 'SUBMITTED').toUpperCase(),
                        color: t.lime,
                        fontSize: 9,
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

// ============================================================================
// Bulk Invoice Tab
// ============================================================================

class _BulkInvoiceTab extends ConsumerStatefulWidget {
  final String organizationId;

  const _BulkInvoiceTab({required this.organizationId});

  @override
  ConsumerState<_BulkInvoiceTab> createState() => _BulkInvoiceTabState();
}

class _BulkInvoiceTabState extends ConsumerState<_BulkInvoiceTab> {
  final Set<String> _selectedAppointments = {};
  Map<String, String> _namesByEmail = {};
  bool _groupByClient = true;
  bool _isLoading = true;
  bool _isActing = false;
  String? _error;
  List<Map<String, dynamic>> _appointments = [];

  @override
  void initState() {
    super.initState();
    _loadAppointments();
  }

  static String _stringId(Map<String, dynamic> item) {
    final raw = item['_id'] ?? item['id'] ?? '';
    return raw.toString();
  }

  Future<void> _loadAppointments() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final response = await apiMethod.getAssignmentsByStatus(
        organizationId: widget.organizationId,
        status: 'completed',
      );
      if (!mounted) return;
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to load appointments');
      }
      final all = (response['assignments'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((a) => a['invoiced'] != true)
          .toList();
      final names = <String, String>{};
      try {
        final users = await apiMethod.fetchUserData();
        for (final u in users) {
          final emailKey = u.email.trim().toLowerCase();
          final cleanName = _displayName(u.name, fallback: '');
          if (emailKey.isNotEmpty && cleanName.isNotEmpty) {
            names[emailKey] = cleanName;
          }
        }
      } catch (_) {
        // Fallback to neutral label.
      }
      if (!mounted) return;
      setState(() {
        _appointments = all;
        _namesByEmail = names;
        _selectedAppointments.removeWhere(
          (id) => all.every((a) => _stringId(a) != id),
        );
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  BulkActionsRepository get _repo =>
      BulkActionsRepository(ref.read(app_providers.apiMethodProvider));

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final canAct =
        _selectedAppointments.isNotEmpty && !_isActing && !_isLoading;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SelectionBanner(
                label: 'INVOICES QUEUE',
                title: '${_selectedAppointments.length} selected',
                subtitle: '${_appointments.length} invoiceable appointments',
                hasSelection: _selectedAppointments.isNotEmpty,
                onClear: () => setState(() => _selectedAppointments.clear()),
              ),
              const SizedBox(height: 10),
              TerminalPanel(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: CheckboxListTile(
                  value: _groupByClient,
                  onChanged: (value) {
                    setState(() => _groupByClient = value ?? true);
                  },
                  title: Text(
                    l10n.groupByClient,
                    style: t.mono(
                      size: 11.5,
                      weight: FontWeight.w700,
                      color: t.text,
                    ),
                  ),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: l10n.preview,
                      icon: Icons.preview,
                      background: t.cobalt,
                      onPressed: canAct ? () => _previewInvoices() : null,
                      uppercase: false,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalActionButton(
                      label: l10n.generateCaps,
                      icon: Icons.receipt_long,
                      background: t.lime,
                      onPressed: canAct ? () => _generateInvoices() : null,
                      uppercase: false,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TerminalSectionBar(
                title: 'READY TO INVOICE',
                trailing: '${_appointments.length} ITEMS',
                accent: t.lime,
              ),
            ],
          ),
        ),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    final t = TerminalTheme.forContext(context);
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }
    if (_error != null) {
      return _buildTabError(context, _error!, _loadAppointments);
    }
    if (_appointments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            child: Text(
              AppLocalizations.of(context)!.noInvoiceableAppointments,
              style: t.mono(size: 12, weight: FontWeight.w600, color: t.muted),
            ),
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: t.lime,
      onRefresh: _loadAppointments,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
        itemCount: _appointments.length,
        itemBuilder: (context, index) {
          final apt = _appointments[index];
          final id = _stringId(apt);
          final isSelected = _selectedAppointments.contains(id);
          final clientRaw = apt['clientName']?.toString();
          final clientName = _displayName(clientRaw, fallback: '').isNotEmpty
              ? _displayName(clientRaw, fallback: 'Client')
              : _resolveEmailToName(
                  apt['clientEmail']?.toString(),
                  _namesByEmail,
                  fallback: 'Client',
                );
          final workerName =
              _displayName(
                apt['workerName']?.toString() ??
                    apt['employeeName']?.toString(),
                fallback: '',
              ).isNotEmpty
              ? _displayName(
                  apt['workerName']?.toString() ??
                      apt['employeeName']?.toString(),
                  fallback: 'Employee',
                )
              : _resolveEmailToName(
                  apt['userEmail']?.toString(),
                  _namesByEmail,
                  fallback: 'Employee',
                );

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: t.card,
              child: InkWell(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedAppointments.remove(id);
                    } else {
                      _selectedAppointments.add(id);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isSelected ? t.lime : t.line,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: isSelected,
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selectedAppointments.add(id);
                            } else {
                              _selectedAppointments.remove(id);
                            }
                          });
                        },
                      ),
                      TerminalMonogramTile(
                        name: clientName,
                        accent: isSelected ? t.lime : t.cobalt,
                        size: 38,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              clientName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.display(
                                size: 14,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              workerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 10.5,
                                weight: FontWeight.w600,
                                color: t.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TerminalStatusChip(
                        label: 'READY',
                        color: t.cobalt,
                        fontSize: 9,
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

  Future<void> _previewInvoices() async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    setState(() => _isActing = true);
    try {
      final preview = await _repo.previewInvoices(
        appointmentIds: _selectedAppointments.toList(),
        organizationId: widget.organizationId,
        groupByClient: _groupByClient,
      );
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: t.panel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: t.lime, width: 1.5),
          ),
          title: Text(
            l10n.invoicePreviewTitle.toUpperCase(),
            style: t.display(size: 17, weight: FontWeight.w800, color: t.text),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TerminalPanel(
                  stripeColor: t.lime,
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    '${preview.invoiceCount} invoices • '
                    '${preview.totalAppointments} appointments • '
                    '\$${preview.totalAmount.toStringAsFixed(2)}',
                    style: t.mono(
                      size: 11.5,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                for (final item in preview.invoices) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _displayName(item.clientName, fallback: 'Client'),
                            style: t.display(
                              size: 13,
                              weight: FontWeight.w700,
                              color: t.text,
                            ),
                          ),
                        ),
                        Text(
                          '\$${item.totalAmount.toStringAsFixed(2)}',
                          style: t.mono(
                            size: 12,
                            weight: FontWeight.w800,
                            color: t.lime,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TerminalActionButton(
              label: l10n.closeButton,
              onPressed: () => Navigator.pop(dialogContext),
              outlined: true,
              expand: false,
              height: 38,
              uppercase: false,
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _generateInvoices() async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    setState(() => _isActing = true);
    try {
      final result = await _repo.generateInvoices(
        appointmentIds: _selectedAppointments.toList(),
        organizationId: widget.organizationId,
        groupByClient: _groupByClient,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.bulkInvoicesGenerated(
              result.invoiceCount.toString(),
              result.appointmentCount.toString(),
            ),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.lime),
            ),
          ),
          backgroundColor: t.lime,
        ),
      );
      setState(() => _selectedAppointments.clear());
      await _loadAppointments();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }
}

// ============================================================================
// Bulk Assignment Tab
// ============================================================================

class _BulkAssignmentTab extends ConsumerStatefulWidget {
  final String organizationId;

  const _BulkAssignmentTab({required this.organizationId});

  @override
  ConsumerState<_BulkAssignmentTab> createState() => _BulkAssignmentTabState();
}

class _BulkAssignmentTabState extends ConsumerState<_BulkAssignmentTab> {
  final Set<String> _selectedShifts = {};
  final Map<String, String> _suggestedWorkers = {};
  final Map<String, String> _suggestedWorkerNames = {};
  bool _isLoading = true;
  bool _isActing = false;
  String? _error;
  List<ShiftModel> _shifts = [];

  @override
  void initState() {
    super.initState();
    _loadShifts();
  }

  Future<void> _loadShifts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final now = DateTime.now();
      final response = await apiMethod.getScheduleShifts(
        organizationId: widget.organizationId,
        startDate: now.subtract(const Duration(days: 7)),
        endDate: now.add(const Duration(days: 30)),
      );
      if (!mounted) return;
      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to load shifts');
      }
      final all = ((response['data'] ?? response['shifts']) as List? ?? [])
          .map((e) => ShiftModel.fromJson(e as Map<String, dynamic>))
          .where((s) => (s.employeeEmail == null || s.employeeEmail!.isEmpty))
          .toList();
      setState(() {
        _shifts = all;
        _selectedShifts.removeWhere((id) => all.every((s) => s.id != id));
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  BulkActionsRepository get _repo =>
      BulkActionsRepository(ref.read(app_providers.apiMethodProvider));

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final canAct = _selectedShifts.isNotEmpty && !_isActing && !_isLoading;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SelectionBanner(
                label: 'ASSIGNMENTS QUEUE',
                title: '${_selectedShifts.length} shifts to assign',
                subtitle: '${_shifts.length} unassigned shifts loaded',
                hasSelection: _selectedShifts.isNotEmpty,
                onClear: () => setState(() => _selectedShifts.clear()),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: l10n.suggest,
                      icon: Icons.lightbulb,
                      background: t.cobalt,
                      onPressed: canAct ? () => _getSuggestions() : null,
                      uppercase: false,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalActionButton(
                      label: l10n.assign,
                      icon: Icons.assignment_turned_in,
                      background: t.lime,
                      onPressed: canAct ? () => _assignShifts() : null,
                      uppercase: false,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TerminalSectionBar(
                title: 'UNASSIGNED SHIFTS',
                trailing: '${_shifts.length} ITEMS',
                accent: t.orange,
              ),
            ],
          ),
        ),
        Expanded(child: _buildBody()),
      ],
    );
  }

  Widget _buildBody() {
    final t = TerminalTheme.forContext(context);
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }
    if (_error != null) {
      return _buildTabError(context, _error!, _loadShifts);
    }
    if (_shifts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            child: Text(
              AppLocalizations.of(context)!.noUnassignedShifts,
              style: t.mono(size: 12, weight: FontWeight.w600, color: t.muted),
            ),
          ),
        ),
      );
    }
    return RefreshIndicator(
      color: t.lime,
      onRefresh: _loadShifts,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
        itemCount: _shifts.length,
        itemBuilder: (context, index) {
          final shift = _shifts[index];
          final isSelected = _selectedShifts.contains(shift.id);
          final suggested = _displayName(
            _suggestedWorkerNames[shift.id],
            fallback: '',
          );
          final clientName = _displayName(
            shift.clientName,
            fallback: 'Unassigned Shift',
          );
          final dateStr = shift.startTime.toString().split(' ').first;

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: t.card,
              child: InkWell(
                onTap: () {
                  setState(() {
                    if (isSelected) {
                      _selectedShifts.remove(shift.id);
                    } else {
                      _selectedShifts.add(shift.id);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isSelected ? t.lime : t.line,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Checkbox(
                        value: isSelected,
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              _selectedShifts.add(shift.id);
                            } else {
                              _selectedShifts.remove(shift.id);
                            }
                          });
                        },
                      ),
                      TerminalMonogramTile(
                        name: clientName,
                        accent: suggested.isNotEmpty ? t.lime : t.orange,
                        size: 38,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              clientName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.display(
                                size: 14,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$dateStr${suggested.isNotEmpty ? ' • $suggested' : ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 10.5,
                                weight: FontWeight.w600,
                                color: suggested.isNotEmpty ? t.lime : t.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TerminalStatusChip(
                        label: suggested.isNotEmpty ? 'MATCHED' : 'OPEN',
                        color: suggested.isNotEmpty ? t.lime : t.orange,
                        fontSize: 9,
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

  Future<void> _getSuggestions() async {
    final t = TerminalTheme.forContext(context);
    setState(() => _isActing = true);
    try {
      final suggestions = await _repo.suggestAssignments(
        shiftIds: _selectedShifts.toList(),
        organizationId: widget.organizationId,
      );
      if (!mounted) return;
      setState(() {
        for (final s in suggestions) {
          if (s.suggestedWorkers.isNotEmpty) {
            final best = s.suggestedWorkers.first;
            _suggestedWorkers[s.shiftId] = best.workerId;
            _suggestedWorkerNames[s.shiftId] = _displayName(
              best.workerName,
              fallback: 'Employee',
            );
          }
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.suggestionsLoaded,
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.lime),
            ),
          ),
          backgroundColor: t.lime,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _assignShifts() async {
    final t = TerminalTheme.forContext(context);
    final pairs = _selectedShifts
        .where((id) => _suggestedWorkers[id] != null)
        .map(
          (id) => ShiftAssignment(shiftId: id, workerId: _suggestedWorkers[id]),
        )
        .toList();
    if (pairs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.runSuggestFirstToPickWorkers,
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.orange),
            ),
          ),
          backgroundColor: t.orange,
        ),
      );
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isActing = true);
    try {
      final result = await _repo.assignShifts(
        assignments: pairs,
        organizationId: widget.organizationId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.bulkShiftsAssigned(
              result.successfulCount.toString(),
              result.failedCount.toString(),
            ),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.lime),
            ),
          ),
          backgroundColor: t.lime,
        ),
      );
      setState(() {
        _selectedShifts.clear();
        _suggestedWorkers.clear();
        _suggestedWorkerNames.clear();
      });
      await _loadShifts();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }
}

// ============================================================================
// Bulk Messaging Tab
// ============================================================================

class _BulkMessagingTab extends ConsumerStatefulWidget {
  final String organizationId;

  const _BulkMessagingTab({required this.organizationId});

  @override
  ConsumerState<_BulkMessagingTab> createState() => _BulkMessagingTabState();
}

class _BulkMessagingTabState extends ConsumerState<_BulkMessagingTab> {
  final Set<String> _selectedRecipients = {};
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  final Set<String> _selectedChannels = {'push'};
  bool _isLoading = true;
  bool _isActing = false;
  String? _error;
  List<User> _users = [];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final apiMethod = ref.read(app_providers.apiMethodProvider);
      final users = await apiMethod.fetchUserData();
      if (!mounted) return;
      setState(() {
        _users = users.where((u) => u.email.trim().isNotEmpty).toList();
        _selectedRecipients.removeWhere(
          (id) => _users.every((u) => u.id != id),
        );
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  BulkActionsRepository get _repo =>
      BulkActionsRepository(ref.read(app_providers.apiMethodProvider));

  List<MessageChannel> get _channels => _selectedChannels
      .map(
        (c) => MessageChannel.values.firstWhere(
          (m) => m.name == c,
          orElse: () => MessageChannel.push,
        ),
      )
      .toList();

  Widget _buildChannelButton({
    required TerminalThemeContext t,
    required String channelKey,
    required String label,
    required IconData icon,
  }) {
    final selected = _selectedChannels.contains(channelKey);
    return Expanded(
      child: Material(
        color: selected ? t.lime : t.card,
        child: InkWell(
          onTap: () {
            setState(() {
              if (selected) {
                _selectedChannels.remove(channelKey);
              } else {
                _selectedChannels.add(channelKey);
              }
            });
          },
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: selected ? t.lime : t.line, width: 1.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 14, color: selected ? t.onPrimary : t.muted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: selected ? t.onPrimary : t.text,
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

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TerminalSectionBar(
                  title: 'Recipients',
                  trailing: '${_selectedRecipients.length} SELECTED',
                  accent: t.lime,
                ),
                const SizedBox(height: 8),
                _buildRecipientSelector(),
                const SizedBox(height: 18),
                TerminalSectionBar(
                  title: 'Channels',
                  trailing: '${_selectedChannels.length} ACTIVE',
                  accent: t.cobalt,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildChannelButton(
                      t: t,
                      channelKey: 'push',
                      label: l10n.push,
                      icon: Icons.notifications_active,
                    ),
                    const SizedBox(width: 8),
                    _buildChannelButton(
                      t: t,
                      channelKey: 'sms',
                      label: l10n.sms,
                      icon: Icons.sms,
                    ),
                    const SizedBox(width: 8),
                    _buildChannelButton(
                      t: t,
                      channelKey: 'email',
                      label: l10n.emailLabel,
                      icon: Icons.email,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                TerminalSectionBar(title: 'Payload', accent: t.lime),
                const SizedBox(height: 8),
                TextField(
                  controller: _subjectController,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w600,
                    color: t.text,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Subject',
                    filled: true,
                    fillColor: t.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: t.line, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _messageController,
                  onChanged: (_) => setState(() {}),
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w500,
                    color: t.text,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Message',
                    filled: true,
                    fillColor: t.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.zero,
                      borderSide: BorderSide(color: t.line, width: 1.5),
                    ),
                  ),
                  maxLines: 5,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        TerminalBottomActionBar(
          child: Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: l10n.schedule,
                  icon: Icons.schedule,
                  outlined: true,
                  onPressed: (_canSend() && !_isActing)
                      ? () => _scheduleMessages()
                      : null,
                  uppercase: false,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TerminalActionButton(
                  label: l10n.sendNow,
                  icon: Icons.send,
                  background: t.lime,
                  onPressed: (_canSend() && !_isActing)
                      ? () => _sendMessages()
                      : null,
                  uppercase: false,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecipientSelector() {
    final t = TerminalTheme.forContext(context);
    if (_isLoading) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: CircularProgressIndicator(color: t.lime),
        ),
      );
    }
    if (_error != null) {
      return _buildTabError(context, _error!, _loadUsers);
    }
    if (_users.isEmpty) {
      return TerminalPanel(
        child: Center(
          child: Text(
            AppLocalizations.of(context)!.noTeamMembersFound,
            style: t.mono(size: 12, weight: FontWeight.w600, color: t.muted),
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line, width: 1),
      ),
      child: Column(
        children: [
          for (var i = 0; i < _users.length; i++) ...[
            if (i > 0) Divider(color: t.line, height: 1, thickness: 1),
            Builder(
              builder: (context) {
                final user = _users[i];
                final isSelected = _selectedRecipients.contains(user.id);
                final memberName = _displayName(
                  user.name,
                  fallback: 'Team member',
                );
                final roleLabel = (user.jobRole?.trim().isNotEmpty == true)
                    ? user.jobRole!.trim()
                    : user.role.name.toUpperCase();
                return Material(
                  color: isSelected
                      ? t.lime.withValues(alpha: 0.1)
                      : Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          _selectedRecipients.remove(user.id);
                        } else {
                          _selectedRecipients.add(user.id);
                        }
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            value: isSelected,
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  _selectedRecipients.add(user.id);
                                } else {
                                  _selectedRecipients.remove(user.id);
                                }
                              });
                            },
                          ),
                          TerminalMonogramTile(
                            name: memberName,
                            accent: isSelected ? t.lime : t.cobalt,
                            size: 36,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  memberName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.display(
                                    size: 13.5,
                                    weight: FontWeight.w800,
                                    color: t.text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  roleLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.mono(
                                    size: 9.5,
                                    weight: FontWeight.w600,
                                    color: t.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  bool _canSend() {
    return _selectedRecipients.isNotEmpty &&
        _messageController.text.isNotEmpty &&
        _selectedChannels.isNotEmpty;
  }

  Future<void> _sendMessages() async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    setState(() => _isActing = true);
    try {
      final result = await _repo.sendMessages(
        recipientIds: _selectedRecipients.toList(),
        organizationId: widget.organizationId,
        subject: _subjectController.text,
        message: _messageController.text,
        channels: _channels,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.bulkMessagesSent(result.sentCount.toString()),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.lime),
            ),
          ),
          backgroundColor: t.lime,
        ),
      );
      setState(() {
        _selectedRecipients.clear();
        _subjectController.clear();
        _messageController.clear();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _scheduleMessages() async {
    final date = await showBauhausDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null || !mounted) return;
    final scheduledFor = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    setState(() => _isActing = true);
    try {
      final result = await _repo.scheduleMessages(
        recipientIds: _selectedRecipients.toList(),
        organizationId: widget.organizationId,
        subject: _subjectController.text,
        message: _messageController.text,
        channels: _channels,
        scheduledFor: scheduledFor,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.bulkMessagesScheduled(result.scheduledCount.toString()),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.lime),
            ),
          ),
          backgroundColor: t.lime,
        ),
      );
      setState(() {
        _selectedRecipients.clear();
        _subjectController.clear();
        _messageController.clear();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString(),
            style: t.mono(
              size: 12,
              weight: FontWeight.w700,
              color: terminalInkOn(t.error),
            ),
          ),
          backgroundColor: t.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }
}
