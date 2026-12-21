import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/features/expenses/models/expense_model.dart';
import 'package:carenest/app/features/expenses/models/expense_analytics_model.dart';
import 'package:carenest/app/features/expenses/data/expense_repository.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;

/// State class for expense management.
class ExpenseState {
  final List<ExpenseModel> expenses;
  final bool isLoading;
  final String? error;

  // Dashboard analytics (server-side, role scoped).
  final ExpenseAnalytics? analytics;
  final bool analyticsLoading;
  final String? analyticsError;

  // List paging + filters.
  final int page;
  final int totalRecords;
  final bool hasNextPage;
  final bool loadingMore;
  final String statusFilter;
  final String categoryFilter;
  final String searchQuery;

  /// True when the last added expense was queued offline (id starts with
  /// `offline-`) and will sync later.
  final bool lastAddQueuedOffline;

  // Recurring templates.
  final List<RecurringTemplate> recurringTemplates;
  final RecurringStats? recurringStats;
  final bool recurringLoading;

  ExpenseState({
    required this.expenses,
    required this.isLoading,
    this.error,
    this.analytics,
    this.analyticsLoading = false,
    this.analyticsError,
    this.page = 1,
    this.totalRecords = 0,
    this.hasNextPage = false,
    this.loadingMore = false,
    this.statusFilter = 'all',
    this.categoryFilter = 'all',
    this.searchQuery = '',
    this.lastAddQueuedOffline = false,
    this.recurringTemplates = const [],
    this.recurringStats,
    this.recurringLoading = false,
  });

  ExpenseState copyWith({
    List<ExpenseModel>? expenses,
    bool? isLoading,
    String? error,
    ExpenseAnalytics? analytics,
    bool? analyticsLoading,
    String? analyticsError,
    int? page,
    int? totalRecords,
    bool? hasNextPage,
    bool? loadingMore,
    String? statusFilter,
    String? categoryFilter,
    String? searchQuery,
    bool? lastAddQueuedOffline,
    List<RecurringTemplate>? recurringTemplates,
    RecurringStats? recurringStats,
    bool? recurringLoading,
    bool clearError = false,
    bool clearAnalyticsError = false,
  }) {
    return ExpenseState(
      expenses: expenses ?? this.expenses,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      analytics: analytics ?? this.analytics,
      analyticsLoading: analyticsLoading ?? this.analyticsLoading,
      analyticsError: clearAnalyticsError
          ? null
          : (analyticsError ?? this.analyticsError),
      page: page ?? this.page,
      totalRecords: totalRecords ?? this.totalRecords,
      hasNextPage: hasNextPage ?? this.hasNextPage,
      loadingMore: loadingMore ?? this.loadingMore,
      statusFilter: statusFilter ?? this.statusFilter,
      categoryFilter: categoryFilter ?? this.categoryFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      lastAddQueuedOffline: lastAddQueuedOffline ?? this.lastAddQueuedOffline,
      recurringTemplates: recurringTemplates ?? this.recurringTemplates,
      recurringStats: recurringStats ?? this.recurringStats,
      recurringLoading: recurringLoading ?? this.recurringLoading,
    );
  }
}

// Expense notifier class
class ExpenseNotifier extends Notifier<ExpenseState> {
  // NOTE: never cache providers in `late final` fields here — build() can
  // re-run on the same notifier instance and reassigning a late final
  // throws LateInitializationError.
  ExpenseRepository get _repository => ref.read(expenseRepositoryProvider);

  @override
  ExpenseState build() {
    ref.watch(expenseRepositoryProvider);
    return ExpenseState(expenses: [], isLoading: false);
  }

  String? _normalizeFilter(String? value) =>
      (value == null || value.isEmpty || value == 'all') ? null : value;

  /// Fetch the first page of expenses for an organization.
  Future<void> fetchExpenses(String organizationId) async {
    try {
      state = state.copyWith(isLoading: true, clearError: true);
      final page = await _repository.getExpensesPage(
        organizationId,
        page: 1,
        status: _normalizeFilter(state.statusFilter),
        category: _normalizeFilter(state.categoryFilter),
        search: state.searchQuery,
      );
      state = state.copyWith(
        expenses: page.items.cast<ExpenseModel>(),
        isLoading: false,
        page: page.currentPage,
        totalRecords: page.totalRecords,
        hasNextPage: page.hasNext,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to fetch expenses: ${e.toString()}',
      );
    }
  }

  /// Load the next page and append it to the current list.
  Future<void> loadMore(String organizationId) async {
    if (state.loadingMore || !state.hasNextPage) return;
    try {
      state = state.copyWith(loadingMore: true);
      final page = await _repository.getExpensesPage(
        organizationId,
        page: state.page + 1,
        status: _normalizeFilter(state.statusFilter),
        category: _normalizeFilter(state.categoryFilter),
        search: state.searchQuery,
      );
      state = state.copyWith(
        expenses: [...state.expenses, ...page.items.cast<ExpenseModel>()],
        loadingMore: false,
        page: page.currentPage,
        totalRecords: page.totalRecords,
        hasNextPage: page.hasNext,
      );
    } catch (e) {
      state = state.copyWith(
        loadingMore: false,
        error: 'Failed to load more expenses: ${e.toString()}',
      );
    }
  }

  /// Update the list filters and reload the first page.
  Future<void> applyFilters(
    String organizationId, {
    String? status,
    String? category,
    String? search,
  }) async {
    state = state.copyWith(
      statusFilter: status ?? state.statusFilter,
      categoryFilter: category ?? state.categoryFilter,
      searchQuery: search ?? state.searchQuery,
    );
    await fetchExpenses(organizationId);
  }

  /// Load the server-side dashboard analytics for a period.
  Future<void> fetchAnalytics(
    String organizationId, {
    DateTime? startDate,
    DateTime? endDate,
    int trendMonths = 6,
  }) async {
    try {
      state = state.copyWith(analyticsLoading: true, clearAnalyticsError: true);
      final analytics = await _repository.getExpenseAnalytics(
        organizationId,
        startDate: startDate,
        endDate: endDate,
        trendMonths: trendMonths,
      );
      state = state.copyWith(analytics: analytics, analyticsLoading: false);
    } catch (e) {
      state = state.copyWith(
        analyticsLoading: false,
        analyticsError: 'Failed to load analytics: ${e.toString()}',
      );
    }
  }

  /// Dashboard refresh: analytics + first page of expenses.
  Future<void> loadDashboard(
    String organizationId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    await Future.wait([
      fetchAnalytics(organizationId, startDate: startDate, endDate: endDate),
      fetchExpenses(organizationId),
    ]);
  }

  // Add a new expense
  Future<void> addExpense(ExpenseModel expense) async {
    try {
      state = state.copyWith(isLoading: true, clearError: true);
      final createdExpense = await _repository.createExpense(expense);
      state = state.copyWith(
        expenses: [createdExpense, ...state.expenses],
        isLoading: false,
        lastAddQueuedOffline: createdExpense.id.startsWith('offline-'),
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to add expense: ${e.toString()}',
      );
      rethrow;
    }
  }

  // Update an existing expense
  Future<void> updateExpense(ExpenseModel updatedExpense) async {
    try {
      state = state.copyWith(isLoading: true, clearError: true);
      final result = await _repository.updateExpense(updatedExpense);
      final updatedExpenses = state.expenses.map((expense) {
        if (expense.id == result.id) return result;
        return expense;
      }).toList();
      state = state.copyWith(expenses: updatedExpenses, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to update expense: ${e.toString()}',
      );
    }
  }

  // Delete an expense
  Future<void> deleteExpense(String expenseId) async {
    try {
      state = state.copyWith(isLoading: true, clearError: true);
      await _repository.deleteExpense(expenseId);
      final updatedExpenses = state.expenses
          .where((expense) => expense.id != expenseId)
          .toList();
      state = state.copyWith(expenses: updatedExpenses, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to delete expense: ${e.toString()}',
      );
    }
  }

  // Approve an expense
  Future<void> approveExpense(String expenseId, String approverEmail) async {
    try {
      state = state.copyWith(isLoading: true, clearError: true);
      final success = await _repository.approveExpense(
        expenseId,
        approverEmail,
      );
      if (success) {
        final updatedExpenses = state.expenses.map((expense) {
          if (expense.id == expenseId) {
            return expense.copyWith(
              status: 'approved',
              approvedBy: approverEmail,
              updatedAt: DateTime.now(),
            );
          }
          return expense;
        }).toList();
        state = state.copyWith(expenses: updatedExpenses, isLoading: false);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to approve expense',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to approve expense: ${e.toString()}',
      );
      rethrow;
    }
  }

  // Reject an expense
  Future<void> rejectExpense(String expenseId, String approverEmail) async {
    try {
      state = state.copyWith(isLoading: true, clearError: true);
      final success = await _repository.rejectExpense(expenseId, approverEmail);
      if (success) {
        final updatedExpenses = state.expenses.map((expense) {
          if (expense.id == expenseId) {
            return expense.copyWith(
              status: 'rejected',
              approvedBy: approverEmail,
              updatedAt: DateTime.now(),
            );
          }
          return expense;
        }).toList();
        state = state.copyWith(expenses: updatedExpenses, isLoading: false);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: 'Failed to reject expense',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to reject expense: ${e.toString()}',
      );
      rethrow;
    }
  }

  // Get expense categories
  Future<List<String>> getExpenseCategories() async {
    try {
      return await _repository.getExpenseCategories();
    } catch (e) {
      state = state.copyWith(
        error: 'Failed to fetch expense categories: ${e.toString()}',
      );
      return [];
    }
  }

  /// Load recurring templates + stats for the Recurring tab.
  Future<void> fetchRecurring(String organizationId) async {
    try {
      state = state.copyWith(recurringLoading: true);
      final results = await Future.wait([
        _repository.getRecurringTemplates(organizationId),
        _repository.getRecurringStats(organizationId),
      ]);
      state = state.copyWith(
        recurringTemplates: results[0] as List<RecurringTemplate>,
        recurringStats: results[1] as RecurringStats,
        recurringLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        recurringLoading: false,
        error: 'Failed to fetch recurring expenses: ${e.toString()}',
      );
    }
  }

  Future<bool> createRecurringTemplate(Map<String, dynamic> payload) async {
    try {
      final template = await _repository.createRecurringTemplate(payload);
      state = state.copyWith(
        recurringTemplates: [...state.recurringTemplates, template],
      );
      return true;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<bool> cancelRecurringTemplate(String templateId) async {
    try {
      final ok = await _repository.cancelRecurringTemplate(templateId);
      if (ok) {
        state = state.copyWith(
          recurringTemplates: state.recurringTemplates
              .where((t) => t.id != templateId)
              .toList(),
        );
      }
      return ok;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }

  Future<Map<String, dynamic>> processRecurringExpenses(
    String organizationId,
  ) async {
    try {
      return await _repository.processRecurringExpenses(organizationId);
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return {'success': false, 'message': e.toString()};
    }
  }

  // Legacy helper kept for callers that still pull recurring into the list.
  Future<void> fetchRecurringExpenses(String organizationId) async {
    await fetchRecurring(organizationId);
  }
}

// Provider for expense repository
final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepository(ref.read(app_providers.apiMethodProvider));
});

// Provider for expense state
final expenseProvider = NotifierProvider<ExpenseNotifier, ExpenseState>(
  ExpenseNotifier.new,
);
