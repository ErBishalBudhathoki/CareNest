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
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/utils/shared_preferences_utils.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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

class _ExpenseManagementViewState
    extends ConsumerState<_ExpenseManagementViewBody>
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
      await ref
          .read(expenseProvider.notifier)
          .loadDashboard(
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
    await ref
        .read(expenseProvider.notifier)
        .fetchAnalytics(widget.organizationId!, startDate: start, endDate: end);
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
    final t = TerminalTheme.forContext(context);
    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.expensesTitle,
        subtitle: widget.organizationName?.trim().isNotEmpty == true
            ? widget.organizationName!.trim()
            : 'FINANCE // LEDGER',
        centerTitle: false,
        onBack: () => Navigator.pop(context),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Center(
              child: Material(
                color: t.onPrimary,
                child: InkWell(
                  onTap: _refreshExpenseData,
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: t.line, width: 1),
                    ),
                    child: Icon(Icons.refresh, size: 18, color: t.lime),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTabBar(context),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: _buildTabViews(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 2)),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        dividerColor: Colors.transparent,
        labelColor: t.onPrimary,
        unselectedLabelColor: t.muted,
        labelStyle: t.mono(
          size: 11,
          weight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
        unselectedLabelStyle: t.mono(
          size: 11,
          weight: FontWeight.w700,
          letterSpacing: 0.7,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(color: t.lime),
        indicatorPadding: EdgeInsets.zero,
        labelPadding: const EdgeInsets.symmetric(horizontal: 14),
        tabs: _tabs.map((tab) {
          String label = tab;
          if (tab == 'Dashboard') label = l10n.expensesTabDashboard;
          if (tab == 'Expense List') label = l10n.expensesTabList;
          if (tab == 'Add Expense') label = l10n.expensesTabAdd;
          if (tab == 'Approvals') label = l10n.expensesTabApprovals;
          if (tab == 'Recurring') label = l10n.expensesTabRecurring;
          if (tab == 'Reports') label = l10n.expensesTabReports;
          return Tab(height: 40, text: label.toUpperCase());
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
    final t = TerminalTheme.forContext(context);
    const List<String> quickCategories = [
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
      children: [
        TerminalContextBanner(
          label: 'LEDGER // CREATE CLAIM',
          title: 'Add Expense',
          subtitle:
              'Create a new expense entry with details, receipts, and optional recurring settings.',
          accent: t.lime,
          trailing: Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.lime.withValues(alpha: 0.14),
              border: Border.all(color: t.lime, width: 1.5),
            ),
            child: Icon(Icons.add_box_outlined, color: t.lime, size: 22),
          ),
        ),
        const SizedBox(height: 16),
        TerminalSectionBar(
          title: 'Quick Categories',
          trailing: '${quickCategories.length} PRESETS',
          accent: t.cobalt,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: quickCategories
              .map(
                (cat) => _buildQuickCategoryButton(
                  label: cat,
                  onTap: () => openAddExpense(initialCategory: cat),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: TerminalActionButton(
                label: 'Scan Receipt',
                icon: Icons.photo_camera_outlined,
                outlined: true,
                borderColor: t.lime,
                foreground: t.lime,
                uppercase: false,
                onPressed: openQuickCapture,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TerminalActionButton(
                label: 'Add New',
                icon: Icons.add,
                uppercase: false,
                onPressed: () => openAddExpense(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const TerminalNoticeBanner(
          label: 'TIP',
          message:
              'Pro tip: Attaching a receipt speeds up approvals and reduces back-and-forth.',
          isError: false,
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Approvals tab (admin only)
  // -------------------------------------------------------------------------

  Widget _buildApprovalsTab() {
    final t = TerminalTheme.forContext(context);
    final expenseState = ref.watch(expenseProvider);
    final expenses = expenseState.expenses;
    final pendingExpenses = expenses.filterByStatus('pending');
    final isLoading = expenseState.isLoading || _isLoadingExpenses;

    if (isLoading) {
      return Center(child: CircularProgressIndicator(color: t.lime));
    }

    if (pendingExpenses.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(14),
        child: Center(
          child: TerminalPanel(
            color: t.card,
            borderColor: t.line,
            stripeColor: t.lime,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.approval_rounded, size: 42, color: t.lime),
                const SizedBox(height: 12),
                Text(
                  'No Pending Approvals',
                  style: t.display(
                    size: 16,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'All expenses have been reviewed',
                  style: t.mono(
                    size: 11.5,
                    weight: FontWeight.w500,
                    color: t.muted,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TerminalActionButton(
                  label: 'Refresh',
                  icon: Icons.refresh,
                  expand: false,
                  uppercase: false,
                  onPressed: _fetchExpenses,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TerminalSectionBar(
            title: 'Pending Approvals',
            trailing: '${pendingExpenses.length} WAITING',
            accent: t.orange,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: RefreshIndicator(
              color: t.lime,
              backgroundColor: t.panel,
              onRefresh: _fetchExpenses,
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: pendingExpenses.length,
                itemBuilder: (context, index) {
                  final expense = pendingExpenses[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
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
    final t = TerminalTheme.forContext(context);
    final currencyFormat = NumberFormat.currency(symbol: '\$');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openDetail(expense),
        child: TerminalPanel(
          color: t.card,
          borderColor: t.line,
          stripeColor: t.orange,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: TerminalStatusChip(
                      label: 'PENDING APPROVAL',
                      color: t.orange,
                      showLed: true,
                      fontSize: 9,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    currencyFormat.format(expense.amount),
                    style: t
                        .mono(size: 16, weight: FontWeight.w800, color: t.lime)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                expense.title,
                style: t.display(
                  size: 15,
                  weight: FontWeight.w800,
                  color: t.text,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  TerminalStatusChip(
                    label: expense.category,
                    color: t.muted,
                    fontSize: 9,
                  ),
                  TerminalStatusChip(
                    label: dateFormat.format(expense.date),
                    color: t.muted,
                    fontSize: 9,
                  ),
                ],
              ),
              if (expense.description != null &&
                  expense.description!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: t.bg,
                    border: Border.all(color: t.line),
                  ),
                  child: Text(
                    expense.description!,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w500,
                      color: t.muted,
                      height: 1.35,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.person_outline, size: 14, color: t.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Submitted by ${expense.submittedBy}',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w600,
                        color: t.muted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    dateFormat.format(expense.createdAt),
                    style: t
                        .mono(size: 10, weight: FontWeight.w600, color: t.muted)
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: 'Approve',
                      icon: Icons.check,
                      height: 40,
                      background: t.lime,
                      uppercase: false,
                      onPressed: () => _quickApprove(expense),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalActionButton(
                      label: 'Reject',
                      icon: Icons.close,
                      height: 40,
                      outlined: true,
                      borderColor: t.error,
                      foreground: t.error,
                      uppercase: false,
                      onPressed: () => _quickReject(expense),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: l10n.viewAction,
                    child: Material(
                      color: t.bg,
                      child: InkWell(
                        onTap: () => _openDetail(expense),
                        child: Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            border: Border.all(color: t.line, width: 1.5),
                          ),
                          child: Icon(
                            Icons.visibility_rounded,
                            size: 18,
                            color: t.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickCategoryButton({
    required String label,
    required VoidCallback onTap,
  }) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: t.line, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.local_offer_outlined, size: 14, color: t.lime),
              const SizedBox(width: 7),
              Text(
                label.toUpperCase(),
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: t.text,
                  letterSpacing: 0.7,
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
      await ref
          .read(expenseProvider.notifier)
          .fetchRecurring(widget.organizationId!);
    }
    if (mounted) _showSnackBar('Expense data refreshed');
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final t = TerminalTheme.forContext(context);
    final bg = isError ? t.error : t.lime;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(
            size: 12,
            weight: FontWeight.w700,
            color: terminalInkOn(bg),
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: bg,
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

  const ExpenseManagementView({
    super.key,
    required this.adminEmail,
    this.organizationId,
    this.organizationName,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _ExpenseManagementViewBody(
        adminEmail: adminEmail,
        organizationId: organizationId,
        organizationName: organizationName,
      ),
    );
  }
}
