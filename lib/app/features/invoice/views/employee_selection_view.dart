import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/models/employee_selection_model.dart';
import 'package:carenest/app/features/invoice/viewmodels/employee_selection_viewmodel.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Dark Kinetic Terminal Employee & Client Selection View (dual-mode).
/// Preserves Riverpod selection state, lazy client loading, and handoff to
/// [Routes.enhancedInvoiceGeneration].
class EmployeeSelectionView extends ConsumerStatefulWidget {
  final String email;
  final String? organizationId;
  final String? organizationName;

  const EmployeeSelectionView({
    super.key,
    required this.email,
    this.organizationId,
    this.organizationName,
  });

  @override
  ConsumerState<EmployeeSelectionView> createState() =>
      _EmployeeSelectionViewState();
}

class _EmployeeSelectionViewState extends ConsumerState<EmployeeSelectionView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    if (widget.organizationId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(
              employeeSelectionViewModelProvider(
                widget.organizationId!,
              ).notifier,
            )
            .fetchEmployees();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _safePersonName(String? raw, {required String fallback}) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return fallback;
    if (value.contains('@')) return fallback;
    if (RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(value)) return fallback;
    return value;
  }

  void _toggleEmployee(EmployeeSelectionModel employee) {
    final notifier = ref.read(
      employeeSelectionViewModelProvider(widget.organizationId ?? '').notifier,
    );
    notifier.toggleEmployeeSelection(employee.id);

    if (!employee.isSelected &&
        !employee.hasLoadedClients &&
        !employee.isLoadingClients) {
      notifier.fetchClientsForEmployee(employee.email);
    }
  }

  void _selectAllVisible(List<EmployeeSelectionModel> visible) {
    final notifier = ref.read(
      employeeSelectionViewModelProvider(widget.organizationId ?? '').notifier,
    );
    for (final emp in visible) {
      if (!emp.isSelected) {
        notifier.toggleEmployeeSelection(emp.id);
        if (!emp.hasLoadedClients && !emp.isLoadingClients) {
          notifier.fetchClientsForEmployee(emp.email);
        }
      }
    }
  }

  void _clearAllSelections(List<EmployeeSelectionModel> all) {
    final notifier = ref.read(
      employeeSelectionViewModelProvider(widget.organizationId ?? '').notifier,
    );
    for (final emp in all) {
      if (emp.isSelected) {
        notifier.toggleEmployeeSelection(emp.id);
      }
    }
  }

  void _setAllClientsForEmployee(
    EmployeeSelectionModel employee,
    bool targetSelected,
  ) {
    final notifier = ref.read(
      employeeSelectionViewModelProvider(widget.organizationId ?? '').notifier,
    );
    for (final client in employee.clients) {
      if (client.isSelected != targetSelected) {
        notifier.toggleClientSelection(employee.email, client.id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(
      employeeSelectionViewModelProvider(widget.organizationId ?? ''),
    );

    if (state.errorMessage.isNotEmpty && state.employees.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              state.errorMessage,
              style: t.mono(
                size: 11.5,
                weight: FontWeight.w700,
                color: terminalInkOn(t.error),
              ),
            ),
            backgroundColor: t.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.zero,
              side: BorderSide(color: t.line, width: 1.5),
            ),
            margin: const EdgeInsets.all(14),
          ),
        );
        ref
            .read(
              employeeSelectionViewModelProvider(
                widget.organizationId ?? '',
              ).notifier,
            )
            .clearErrorMessage();
      });
    }

    final query = _searchQuery.trim().toLowerCase();
    final filteredEmployees = query.isEmpty
        ? state.employees
        : state.employees.where((emp) {
            final safeName = _safePersonName(emp.name, fallback: 'Employee');
            return safeName.toLowerCase().contains(query);
          }).toList();

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'SELECT EMPLOYEES',
        subtitle: l10n.chooseEmpAndClientsDesc,
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Align(
              alignment: Alignment.center,
              child: Text(
                'NDIS // INV',
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w800,
                  color: t.onPrimary,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
      body: _buildBody(t, state, filteredEmployees, l10n),
      bottomNavigationBar: _buildBottomBar(t, state, l10n),
    );
  }

  Widget _buildBody(
    TerminalThemeContext t,
    EmployeeSelectionState state,
    List<EmployeeSelectionModel> filteredEmployees,
    AppLocalizations l10n,
  ) {
    if (state.isLoading && state.employees.isEmpty) {
      return _buildLoadingState(t, l10n);
    }

    if (state.errorMessage.isNotEmpty && state.employees.isEmpty) {
      return _buildErrorState(t, state.errorMessage, l10n);
    }

    if (state.employees.isEmpty) {
      return _buildEmptyState(t, l10n);
    }

    final selectedCount = state.employees.where((e) => e.isSelected).length;

    return Column(
      children: [
        _buildSearchAndBulkBar(
          t: t,
          totalCount: state.employees.length,
          selectedCount: selectedCount,
          visibleEmployees: filteredEmployees,
          allEmployees: state.employees,
        ),
        Expanded(
          child: filteredEmployees.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: TerminalPanel(
                      color: t.panel,
                      borderColor: t.line,
                      stripeColor: t.muted,
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'NO MATCHING EMPLOYEES',
                        style: t.mono(
                          size: 11.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                  itemCount: filteredEmployees.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    return _buildEmployeeCard(t, filteredEmployees[index], l10n);
                  },
                ),
        ),
      ],
    );
  }

  /// Section 1 (Stitch2): Search input + SELECT ALL / CLEAR + counter.
  Widget _buildSearchAndBulkBar({
    required TerminalThemeContext t,
    required int totalCount,
    required int selectedCount,
    required List<EmployeeSelectionModel> visibleEmployees,
    required List<EmployeeSelectionModel> allEmployees,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: t.bg,
        border: Border(bottom: BorderSide(color: t.line, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BauhausTextField(
            controller: _searchController,
            hintText: 'SEARCH EMPLOYEES...',
            prefixIcon: Icon(Icons.search, color: t.muted, size: 18),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close, color: t.muted, size: 18),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildBulkActionButton(
                t: t,
                label: 'SELECT ALL',
                onTap: () => _selectAllVisible(visibleEmployees),
              ),
              const SizedBox(width: 8),
              _buildBulkActionButton(
                t: t,
                label: 'CLEAR',
                muted: true,
                onTap: selectedCount > 0
                    ? () => _clearAllSelections(allEmployees)
                    : null,
              ),
              const Spacer(),
              Text(
                '$selectedCount / $totalCount SELECTED',
                style: t
                    .mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: selectedCount > 0 ? t.lime : t.muted,
                      letterSpacing: 0.6,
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

  Widget _buildBulkActionButton({
    required TerminalThemeContext t,
    required String label,
    required VoidCallback? onTap,
    bool muted = false,
  }) {
    final enabled = onTap != null;
    final fg = !enabled ? t.muted.withValues(alpha: 0.5) : (muted ? t.muted : t.text);
    return Material(
      color: t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1),
          ),
          child: Text(
            label,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: fg,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(TerminalThemeContext t, AppLocalizations l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          stripeColor: t.lime,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: t.lime, strokeWidth: 2.5),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.loadingEmployeesAndClients.toUpperCase(),
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: t.text,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(
    TerminalThemeContext t,
    String errorMessage,
    AppLocalizations l10n,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.error,
          borderWidth: 1.5,
          stripeColor: t.error,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  TerminalStatusChip(
                    label: 'ERROR',
                    color: t.error,
                    filled: true,
                    fontSize: 9,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.errorLoadingEmployees.toUpperCase(),
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                errorMessage,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              TerminalActionButton(
                label: l10n.retryButton,
                icon: Icons.refresh_rounded,
                background: t.lime,
                foreground: terminalInkOn(t.lime),
                onPressed: () {
                  ref
                      .read(
                        employeeSelectionViewModelProvider(
                          widget.organizationId ?? '',
                        ).notifier,
                      )
                      .fetchEmployees();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(TerminalThemeContext t, AppLocalizations l10n) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          stripeColor: t.cobalt,
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.people_outline_rounded, color: t.cobalt, size: 32),
              const SizedBox(height: 12),
              Text(
                l10n.noEmployeesFound.toUpperCase(),
                textAlign: TextAlign.center,
                style: t.display(
                  size: 16,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.noEmployeesAvailableDesc,
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Section 2 (Stitch2): Stacked sharp employee card with left stripe,
  /// square checkbox, square monogram tile, and expandable participant list.
  Widget _buildEmployeeCard(
    TerminalThemeContext t,
    EmployeeSelectionModel employee,
    AppLocalizations l10n,
  ) {
    final isSelected = employee.isSelected;
    final displayName = _safePersonName(employee.name, fallback: 'Employee');
    final selectedClientCount = employee.clients
        .where((c) => c.isSelected)
        .length;

    final String subtitleMeta;
    if (employee.isLoadingClients) {
      subtitleMeta = 'LOADING CLIENTS...';
    } else if (employee.hasLoadedClients) {
      subtitleMeta =
          '${employee.clients.length} CLIENT${employee.clients.length == 1 ? '' : 'S'} • $selectedClientCount SELECTED';
    } else {
      subtitleMeta = 'TAP TO LOAD CLIENTS';
    }

    final borderColor = isSelected ? t.lime : t.line;
    final bgColor = isSelected ? t.card : t.panel;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border.all(
          color: borderColor,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => _toggleEmployee(employee),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 4,
                    color: isSelected ? t.lime : Colors.transparent,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 10, 12, 10),
                      child: Row(
                        children: [
                          BauhausCheckbox(
                            value: isSelected,
                            activeColor: t.lime,
                            checkColor: terminalInkOn(t.lime),
                            onChanged: (_) => _toggleEmployee(employee),
                          ),
                          const SizedBox(width: 6),
                          _buildMonogramSquare(
                            t: t,
                            name: displayName,
                            selected: isSelected,
                            size: 38,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  displayName,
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
                                  subtitleMeta,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t
                                      .mono(
                                        size: 9.5,
                                        weight: FontWeight.w600,
                                        color: isSelected ? t.lime : t.muted,
                                        letterSpacing: 0.4,
                                      )
                                      .copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (employee.hasLoadedClients)
                            Text(
                              '$selectedClientCount/${employee.clients.length}',
                              style: t
                                  .mono(
                                    size: 12,
                                    weight: FontWeight.w800,
                                    color: selectedClientCount > 0
                                        ? t.lime
                                        : t.muted,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            )
                          else
                            Icon(
                              isSelected
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              color: isSelected ? t.lime : t.muted,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isSelected) ...[
            Divider(color: t.line, height: 1, thickness: 1),
            _buildClientList(t, employee, l10n),
          ],
        ],
      ),
    );
  }

  Widget _buildMonogramSquare({
    required TerminalThemeContext t,
    required String name,
    required bool selected,
    required double size,
  }) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final initials = parts.length >= 2
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : (name.isNotEmpty
              ? name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase()
              : '?');

    final bg = selected ? t.primaryContainer : t.bg;
    final fg = selected ? t.onPrimaryContainer : t.muted;
    final border = selected ? t.lime : t.line;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border, width: 1.5),
      ),
      child: Text(
        initials,
        style: t.mono(
          size: size * 0.34,
          weight: FontWeight.w800,
          color: fg,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _buildClientList(
    TerminalThemeContext t,
    EmployeeSelectionModel employee,
    AppLocalizations l10n,
  ) {
    if (employee.isLoadingClients) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(color: t.lime, strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text(
              l10n.loadingClientsText.toUpperCase(),
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      );
    }

    if (employee.hasLoadedClients && employee.clients.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: t.panel,
            border: Border.all(color: t.line, width: 1),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: t.muted, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.noClientsAssignedText,
                  style: t.mono(size: 10.5, weight: FontWeight.w600, color: t.muted),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final allSelected =
        employee.clients.isNotEmpty &&
        employee.clients.every((c) => c.isSelected);

    return Container(
      color: t.panel,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.selectClientsHeader.toUpperCase(),
                  style: t.mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: t.muted,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              InkWell(
                onTap: () => _setAllClientsForEmployee(employee, !allSelected),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: t.card,
                    border: Border.all(color: t.line, width: 1),
                  ),
                  child: Text(
                    allSelected ? 'NONE' : 'ALL',
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...employee.clients.asMap().entries.map((entry) {
            final idx = entry.key;
            final client = entry.value;
            return Padding(
              padding: EdgeInsets.only(
                bottom: idx < employee.clients.length - 1 ? 6 : 0,
              ),
              child: _buildClientTile(t, employee, client),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildClientTile(
    TerminalThemeContext t,
    EmployeeSelectionModel employee,
    ClientModel client,
  ) {
    final isSelected = client.isSelected;
    final displayName = _safePersonName(client.name, fallback: 'Participant');
    final bg = isSelected ? t.primaryContainer : t.bg;
    final fg = isSelected ? t.onPrimaryContainer : t.text;
    final subFg = isSelected ? t.onPrimaryContainer.withValues(alpha: 0.8) : t.muted;

    void toggle() {
      ref
          .read(
            employeeSelectionViewModelProvider(
              widget.organizationId ?? '',
            ).notifier,
          )
          .toggleClientSelection(employee.email, client.id);
    }

    return InkWell(
      onTap: toggle,
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(
            color: isSelected ? t.lime : t.line,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 3,
                color: isSelected ? t.lime : Colors.transparent,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 10, 6),
                  child: Row(
                    children: [
                      BauhausCheckbox(
                        value: isSelected,
                        activeColor: t.lime,
                        checkColor: terminalInkOn(t.lime),
                        onChanged: (_) => toggle(),
                      ),
                      const SizedBox(width: 4),
                      _buildMonogramSquare(
                        t: t,
                        name: displayName,
                        selected: isSelected,
                        size: 32,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.display(
                                size: 13.5,
                                weight: FontWeight.w700,
                                color: fg,
                              ),
                            ),
                            Text(
                              isSelected
                                  ? 'SELECTED FOR INVOICE'
                                  : 'NDIS PARTICIPANT',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 9,
                                weight: FontWeight.w700,
                                color: subFg,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Section 3 (Stitch2): Sticky Bottom CTA Bar (no unconstrained Center).
  Widget _buildBottomBar(
    TerminalThemeContext t,
    EmployeeSelectionState state,
    AppLocalizations l10n,
  ) {
    final hasSelectedClients = state.employees.any(
      (employee) =>
          employee.isSelected &&
          employee.clients.any((client) => client.isSelected),
    );

    final selectedEmployeesCount = state.employees
        .where((e) => e.isSelected)
        .length;
    final selectedClientsCount = state.employees
        .where((e) => e.isSelected)
        .expand((e) => e.clients.where((c) => c.isSelected))
        .length;

    return TerminalBottomActionBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$selectedEmployeesCount ${l10n.employeeCount(selectedEmployeesCount).toUpperCase()} • $selectedClientsCount ${l10n.clientCount(selectedClientsCount).toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.5,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 8,
                height: 8,
                color: hasSelectedClients ? t.lime : t.muted,
              ),
              const SizedBox(width: 6),
              Text(
                hasSelectedClients
                    ? l10n.readyToGenerateInvoiceText.toUpperCase()
                    : 'SELECT CLIENT',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.mono(
                  size: 9.5,
                  weight: FontWeight.w800,
                  color: hasSelectedClients ? t.lime : t.muted,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TerminalActionButton(
            label: hasSelectedClients
                ? '${l10n.continueButton.toUpperCase()} ($selectedClientsCount SELECTED) →'
                : l10n.continueButton.toUpperCase(),
            background: t.lime,
            foreground: terminalInkOn(t.lime),
            onPressed: hasSelectedClients ? _navigateToInvoiceGeneration : null,
            height: 48,
          ),
        ],
      ),
    );
  }

  void _navigateToInvoiceGeneration() {
    final viewModel = ref.read(
      employeeSelectionViewModelProvider(widget.organizationId ?? '').notifier,
    );
    final selectedData = viewModel.getSelectedEmployeesAndClients();

    Navigator.of(context).pushNamed(
      Routes.enhancedInvoiceGeneration,
      arguments: {
        'userEmail': widget.email,
        'organizationId': widget.organizationId,
        'organizationName': widget.organizationName,
        'selectedEmployeesAndClients': selectedData,
      },
    );
  }
}
