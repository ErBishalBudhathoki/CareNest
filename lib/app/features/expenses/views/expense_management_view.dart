import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:carenest/app/features/auth/models/user_role.dart';
import 'package:carenest/app/features/expenses/models/expense_model.dart';
import 'package:carenest/app/features/expenses/providers/expense_provider.dart';
import 'package:carenest/app/features/expenses/views/add_expense_view.dart';
import 'package:carenest/app/features/expenses/views/expense_detail_view.dart';
import 'package:carenest/app/features/expenses/views/quick_expense_capture_view.dart';
import 'package:carenest/app/features/expenses/views/widgets/expense_dashboard_tab.dart';
import 'package:carenest/app/features/expenses/views/widgets/expense_list_tab.dart';
import 'package:carenest/app/features/expenses/views/widgets/expense_recurring_tab.dart';
import 'package:carenest/app/features/expenses/views/widgets/expense_reports_tab.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
class _ExpenseManagementViewBody extends ConsumerStatefulWidget {
  final String adminEmail;
  final String? organizationId;
  final String? organizationName;

  const _ExpenseManagementViewBody({
    required this.adminEmail,
    this.organizationId,
    this.organizationName,
  });

  @override
  ConsumerState<_ExpenseManagementViewBody> createState() =>
      _ExpenseManagementViewState();
}

class _ExpenseManagementViewState extends ConsumerState<_ExpenseManagementViewBody>
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoadingExpenses = false;

  final SharedPreferencesUtils _sharedPrefs = SharedPreferencesUtils();
  UserRole? _userRole;
  List<String> _tabs = [];

  ExpensePeriod _period = ExpensePeriod.thisMonth;

  final List<String> _allTabs = [
    'Dashboard',
    'Expense List',
    'Add Expense',
    'Approvals',
    'Recurring',
    'Reports',
  ];

  final List<String> _normalUserTabs = [
    'Dashboard',
    'Expense List',
    'Add Expense',
    'Recurring',
    'Reports',
  ];

  AppLocalizations get l10n => AppLocalizations.of(context)!;
  bool get _isAdmin => _userRole == UserRole.admin;

  @override
  void initState() {
    super.initState();

    _tabs = _normalUserTabs;
    _tabController = TabController(length: _tabs.length, vsync: this);

    _initializeUserRole();

    if (widget.organizationId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fetchExpenses();
      });
    }
  }

  Future<void> _initializeUserRole() async {
    await _sharedPrefs.init();
    _userRole = _sharedPrefs.getRole();
    if (!mounted) return;

    setState(() {
      final newTabs = _isAdmin ? _allTabs : _normalUserTabs;

      if (_tabs.length != newTabs.length ||
          !_tabs.every((tab) => newTabs.contains(tab))) {
        _tabs = newTabs;
        _tabController.dispose();
        _tabController = TabController(length: _tabs.length, vsync: this);
      }
    });
  }

  Future<void> _fetchExpenses() async {
    if (widget.organizationId == null) return;
    setState(() => _isLoadingExpenses = true);
    try {
      final (start, end) = _period.range();
      await ref.read(expenseProvider.notifier).loadDashboard(
        widget.organizationId!,
        startDate: start,
        endDate: end,
      );
      if (!mounted) return;
      setState(() => _isLoadingExpenses = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingExpenses = false);
      _showSnackBar('Failed to load expenses: $e', isError: true);
    }
  }

  Future<void> _changePeriod(ExpensePeriod period) async {
    setState(() => _period = period);
    if (widget.organizationId == null) return;
    final (start, end) = period.range();
    await ref.read(expenseProvider.notifier).fetchAnalytics(
      widget.organizationId!,
      startDate: start,
      endDate: end,
    );
  }

  void _openDetail(ExpenseModel expense) {
    if (widget.organizationId == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ExpenseDetailView(
          expense: expense,
          adminEmail: widget.adminEmail,
          organizationId: widget.organizationId!,
          organizationName: widget.organizationName,
        ),
      ),
    ).then((value) {
      if (value == true) _fetchExpenses();
    });
  }

  Future<void> _quickApprove(ExpenseModel expense) async {
    try {
      await ref
          .read(expenseProvider.notifier)
          .approveExpense(expense.id, widget.adminEmail);
      _showSnackBar('Expense approved');
      await _fetchExpenses();
    } catch (e) {
      _showSnackBar('Failed to approve expense: $e', isError: true);
    }
  }

  Future<void> _quickReject(ExpenseModel expense) async {
    try {
      await ref
          .read(expenseProvider.notifier)
          .rejectExpense(expense.id, widget.adminEmail);
      _showSnackBar('Expense rejected');
      await _fetchExpenses();
    } catch (e) {
      _showSnackBar('Failed to reject expense: $e', isError: true);
    }
  }

  void _goToTab(String tabName) {
    final index = _tabs.indexOf(tabName);
    if (index >= 0) _tabController.animateTo(index);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            _buildTabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: _buildTabViews(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: TerminalTheme.primary,
        border: Border(bottom: BorderSide(color: scheme.onSurface, width: 2)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          _buildSquareIconButton(
            icon: Icons.arrow_back,
            onTap: () => Navigator.pop(context),
          ),
          Expanded(
            child: Text(
              l10n.expensesTitle,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TerminalTheme.textTheme(context).headlineMedium?.copyWith(
                color: scheme.onPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 22,
              ),
            ),
          ),
          _buildSquareIconButton(
            icon: Icons.refresh,
            onTap: _refreshExpenseData,
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: TerminalTheme.secondary,
        border: Border(bottom: BorderSide(color: scheme.onSurface, width: 2)),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        labelColor: scheme.onSecondary,
        unselectedLabelColor: scheme.onSecondary.withValues(alpha: 0.75),
        labelStyle: TerminalTheme.textTheme(
          context,
        ).labelLarge?.copyWith(fontWeight: FontWeight.w900),
        unselectedLabelStyle: TerminalTheme.textTheme(
          context,
        ).labelLarge?.copyWith(fontWeight: FontWeight.w700),
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(color: TerminalTheme.accent),
        indicatorPadding: EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        labelPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        tabs: _tabs.map((tab) {
          String label = tab;
          if (tab == 'Dashboard') label = l10n.expensesTabDashboard;
          if (tab == 'Expense List') label = l10n.expensesTabList;
          if (tab == 'Add Expense') label = l10n.expensesTabAdd;
          if (tab == 'Approvals') label = l10n.expensesTabApprovals;
          if (tab == 'Recurring') label = l10n.expensesTabRecurring;
          if (tab == 'Reports') label = l10n.expensesTabReports;
          return Tab(text: label);
        }).toList(),
      ),
    );
  }

  List<Widget> _buildTabViews() {
    final orgId = widget.organizationId ?? '';
    final tabViews = <Widget>[];
    for (final tab in _tabs) {
      switch (tab) {
        case 'Dashboard':
          tabViews.add(
            ExpenseDashboardTab(
              organizationId: orgId,
              isAdmin: _isAdmin,
              period: _period,
              onPeriodChanged: _changePeriod,
              onRefresh: _fetchExpenses,
              onOpenAdd: () => _goToTab('Add Expense'),
              onOpenList: () => _goToTab('Expense List'),
              onOpenApprovals: () => _goToTab('Approvals'),
              onOpenReports: () => _goToTab('Reports'),
              onOpenDetail: _openDetail,
              onApprove: _quickApprove,
              onReject: _quickReject,
            ),
          );
          break;
        case 'Expense List':
          tabViews.add(
            ExpenseListTab(
              organizationId: orgId,
              isAdmin: _isAdmin,
              onAdd: () => _goToTab('Add Expense'),
              onOpenDetail: _openDetail,
            ),
          );
          break;
        case 'Add Expense':
          tabViews.add(_buildAddExpenseTab());
          break;
        case 'Approvals':
          if (_isAdmin) tabViews.add(_buildApprovalsTab());
          break;
        case 'Recurring':
          tabViews.add(
            ExpenseRecurringTab(
              organizationId: orgId,
              isAdmin: _isAdmin,
              userEmail: widget.adminEmail,
              onDataChanged: _fetchExpenses,
            ),
          );
          break;
        case 'Reports':
          tabViews.add(
            ExpenseReportsTab(
              organizationId: orgId,
              isAdmin: _isAdmin,
              period: _period,
              onPeriodChanged: _changePeriod,
            ),
          );
          break;
      }
    }
    return tabViews;
  }

  // -------------------------------------------------------------------------
  // Add Expense tab
  // -------------------------------------------------------------------------

  Widget _buildAddExpenseTab() {
    final List<String> quickCategories = const [
      'Travel',
      'Meals',
      'Office',
      'Software',
      'Hardware',
      'Marketing',
    ];

    void openAddExpense({String? initialCategory}) {
      if (widget.organizationId == null) {
        _showSnackBar('Organization ID is required', isError: true);
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AddExpenseView(
            adminEmail: widget.adminEmail,
            organizationId: widget.organizationId!,
            organizationName: widget.organizationName,
            initialCategory: initialCategory,
          ),
        ),
      ).then((value) {
        if (value == true) {
          _fetchExpenses();
          _goToTab('Expense List');
          _showSnackBar('Expense added successfully');
        }
      });
    }

    void openQuickCapture() {
      if (widget.organizationId == null) {
        _showSnackBar('Organization ID is required', isError: true);
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => QuickExpenseCaptureView(
            adminEmail: widget.adminEmail,
            organizationId: widget.organizationId!,
          ),
        ),
      ).then((value) {
        if (value == true) _fetchExpenses();
      });
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _squareCard(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: TerminalTheme.primary.withValues(alpha: 0.1),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  child: Icon(
                    Icons.add_circle_outline_rounded,
                    size: 64,
                    color: TerminalTheme.primary,
                  ),
                ),
                const SizedBox(height: 16.0),
                Text(
                  'Add Expense',
                  style: TerminalTheme.textTheme(context).headlineMedium,
                ),
                const SizedBox(height: 8.0),
                Text(
                  'Create a new expense entry with details, receipts, and optional recurring settings.',
                  style: TerminalTheme.textTheme(context).bodyMedium
                      ?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20.0),
          Text(
            'Quick Categories',
            style: TerminalTheme.textTheme(context).headlineMedium,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: quickCategories
                .map(
                  (cat) => _buildQuickCategoryButton(
                    label: cat,
                    onTap: () => openAddExpense(initialCategory: cat),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 24.0),
          Row(
            children: [
              Expanded(
                child: BauhausActionButton(
                  text: 'Scan Receipt',
                  icon: Icons.photo_camera_outlined,
                  onPressed: () => openQuickCapture(),
                ),
              ),
              const SizedBox(width: 16.0),
              Expanded(
                child: BauhausActionButton(
                  text: 'Add New',
                  icon: Icons.add_circle_outline,
                  onPressed: () => openAddExpense(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20.0),
          _squareCard(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: TerminalTheme.info),
                const SizedBox(width: 12.0),
                Expanded(
                  child: Text(
                    'Pro tip: Attaching a receipt speeds up approvals and reduces back-and-forth.',
                    style: TerminalTheme.textTheme(context).bodyMedium
                        ?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Approvals tab (admin only)
  // -------------------------------------------------------------------------

  Widget _buildApprovalsTab() {
    final expenseState = ref.watch(expenseProvider);
    final expenses = expenseState.expenses;
    final pendingExpenses = expenses.filterByStatus('pending');
    final isLoading = expenseState.isLoading || _isLoadingExpenses;

    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: TerminalTheme.primary),
      );
    }

    if (pendingExpenses.isEmpty) {
      return BauhausEmptyState(
        title: 'No Pending Approvals',
        message: 'All expenses have been reviewed',
        icon: Icons.approval_rounded,
        action: BauhausActionButton(text: 'Refresh', onPressed: _fetchExpenses),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pending Approvals',
            style: TerminalTheme.textTheme(context).headlineMedium,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchExpenses,
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: pendingExpenses.length,
                itemBuilder: (context, index) {
                  final expense = pendingExpenses[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _buildApprovalCard(expense),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildApprovalCard(ExpenseModel expense) {
    final scheme = Theme.of(context).colorScheme;
    final currencyFormat = NumberFormat.currency(symbol: '\$');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return _squareCard(
      onTap: () => _openDetail(expense),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTag(
                label: 'PENDING APPROVAL',
                icon: Icons.schedule,
                background: TerminalTheme.warning.withValues(alpha: 0.2),
                textColor: scheme.onSurface,
              ),
              Text(
                currencyFormat.format(expense.amount),
                style: TerminalTheme.textTheme(
                  context,
                ).headlineMedium?.copyWith(color: TerminalTheme.success),
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          Text(
            expense.title,
            style: TerminalTheme.textTheme(context).headlineMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12.0),
          Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            children: [
              _buildTag(label: expense.category, icon: Icons.category_outlined),
              _buildTag(
                label: dateFormat.format(expense.date),
                icon: Icons.calendar_today_outlined,
              ),
            ],
          ),
          if (expense.description != null &&
              expense.description!.isNotEmpty) ...[
            const SizedBox(height: 12.0),
            Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                border: Border.all(color: scheme.outline),
              ),
              child: Text(
                expense.description!,
                style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const SizedBox(height: 12.0),
          Row(
            children: [
              Icon(Icons.person_outline, size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 6.0),
              Expanded(
                child: Text(
                  'Submitted by ${expense.submittedBy}',
                  style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.access_time_outlined, size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 4.0),
              Text(
                dateFormat.format(expense.createdAt),
                style: TerminalTheme.textTheme(context).bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14.0),
          Row(
            children: [
              Expanded(
                child: BauhausActionButton(
                  text: 'Approve',
                  icon: Icons.check_circle_outline,
                  variant: BauhausActionVariant.success,
                  onPressed: () => _quickApprove(expense),
                ),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: BauhausActionButton(
                  text: 'Reject',
                  icon: Icons.cancel_outlined,
                  variant: BauhausActionVariant.danger,
                  onPressed: () => _quickReject(expense),
                ),
              ),
              const SizedBox(width: 8.0),
              Container(
                decoration: BoxDecoration(
                  color: scheme.surface,
                  border: Border.all(color: scheme.outline, width: 1.5),
                ),
                child: IconButton(
                  onPressed: () => _openDetail(expense),
                  icon: Icon(Icons.visibility_rounded, size: 18, color: scheme.onSurface),
                  tooltip: AppLocalizations.of(context)!.viewAction,
                  padding: const EdgeInsets.all(8.0),
                  constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Shared helpers
  // -------------------------------------------------------------------------

  Widget _squareCard({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(16),
    EdgeInsets? margin,
    VoidCallback? onTap,
    Color? backgroundColor,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final card = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? scheme.surface,
        border: Border.all(color: scheme.outline, width: 2),
        boxShadow: [
          BoxShadow(color: scheme.outline.withValues(alpha: 0.35), offset: const Offset(4, 4)),
        ],
      ),
      child: child,
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.zero,
        child: card,
      ),
    );
  }

  Widget _buildSquareIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.zero,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(color: scheme.onSurface, width: 2),
            boxShadow: const [BauhausDesign.shadowHardXs],
          ),
          child: Icon(icon, size: 18, color: scheme.onSurface),
        ),
      ),
    );
  }

  Widget _buildTag({
    required String label,
    IconData? icon,
    Color? background,
    Color? textColor,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final resolvedBackground = background ?? scheme.surface;
    final resolvedTextColor = textColor ?? scheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: resolvedBackground,
        border: Border.all(color: scheme.onSurface, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: resolvedTextColor),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
              color: resolvedTextColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickCategoryButton({
    required String label,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.zero,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(color: scheme.onSurface, width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.local_offer_outlined, size: 14, color: TerminalTheme.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TerminalTheme.textTheme(context).labelSmall?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refreshExpenseData() async {
    if (widget.organizationId == null) {
      _showSnackBar('No organization selected', isError: true);
      return;
    }
    await _fetchExpenses();
    if (_tabs.contains('Recurring')) {
      await ref.read(expenseProvider.notifier).fetchRecurring(widget.organizationId!);
    }
    if (mounted) _showSnackBar('Expense data refreshed');
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? TerminalTheme.error : TerminalTheme.success,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
    );
  }
}


/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [ExpenseManagementView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class ExpenseManagementView extends StatelessWidget {
  final String adminEmail;
  final String? organizationId;
  final String? organizationName;

  const ExpenseManagementView({super.key, required this.adminEmail, this.organizationId, this.organizationName});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ExpenseManagementViewBody(adminEmail: adminEmail, organizationId: organizationId, organizationName: organizationName),
    );
  }
}
