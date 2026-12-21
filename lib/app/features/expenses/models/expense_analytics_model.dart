// Typed models for the expense analytics endpoint and recurring templates.

double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0;
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

DateTime? _date(dynamic v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  return DateTime.tryParse('$v')?.toLocal();
}

class ExpenseSummary {
  final double totalAmount;
  final double averageAmount;
  final double reimbursableAmount;
  final double approvedAmount;
  final double pendingAmount;
  final double rejectedAmount;
  final int totalCount;
  final int approvedCount;
  final int pendingCount;
  final int rejectedCount;
  final int withReceiptsCount;
  final int missingReceiptsCount;
  final int recurringCount;

  const ExpenseSummary({
    this.totalAmount = 0,
    this.averageAmount = 0,
    this.reimbursableAmount = 0,
    this.approvedAmount = 0,
    this.pendingAmount = 0,
    this.rejectedAmount = 0,
    this.totalCount = 0,
    this.approvedCount = 0,
    this.pendingCount = 0,
    this.rejectedCount = 0,
    this.withReceiptsCount = 0,
    this.missingReceiptsCount = 0,
    this.recurringCount = 0,
  });

  factory ExpenseSummary.fromJson(Map<String, dynamic> j) => ExpenseSummary(
    totalAmount: _d(j['totalAmount']),
    averageAmount: _d(j['averageAmount']),
    reimbursableAmount: _d(j['reimbursableAmount']),
    approvedAmount: _d(j['approvedAmount']),
    pendingAmount: _d(j['pendingAmount']),
    rejectedAmount: _d(j['rejectedAmount']),
    totalCount: _i(j['totalCount']),
    approvedCount: _i(j['approvedCount']),
    pendingCount: _i(j['pendingCount']),
    rejectedCount: _i(j['rejectedCount']),
    withReceiptsCount: _i(j['withReceiptsCount']),
    missingReceiptsCount: _i(j['missingReceiptsCount']),
    recurringCount: _i(j['recurringCount']),
  );
}

class CategorySpend {
  final String category;
  final double amount;
  final int count;

  const CategorySpend({
    required this.category,
    required this.amount,
    required this.count,
  });

  factory CategorySpend.fromJson(Map<String, dynamic> j) => CategorySpend(
    category: (j['category'] ?? 'Other').toString(),
    amount: _d(j['amount']),
    count: _i(j['count']),
  );
}

class MonthlySpend {
  final String month; // YYYY-MM
  final double amount;
  final int count;

  const MonthlySpend({
    required this.month,
    required this.amount,
    required this.count,
  });

  factory MonthlySpend.fromJson(Map<String, dynamic> j) => MonthlySpend(
    month: (j['month'] ?? '').toString(),
    amount: _d(j['amount']),
    count: _i(j['count']),
  );

  DateTime get date {
    final parts = month.split('-');
    if (parts.length != 2) return DateTime.now();
    return DateTime(
      int.tryParse(parts[0]) ?? DateTime.now().year,
      int.tryParse(parts[1]) ?? 1,
    );
  }
}

class SubmitterSpend {
  final String email;
  final double amount;
  final int count;

  const SubmitterSpend({
    required this.email,
    required this.amount,
    required this.count,
  });

  factory SubmitterSpend.fromJson(Map<String, dynamic> j) => SubmitterSpend(
    email: (j['email'] ?? '').toString(),
    amount: _d(j['amount']),
    count: _i(j['count']),
  );
}

class ClientSpend {
  final String clientId;
  final String clientName;
  final double amount;
  final int count;

  const ClientSpend({
    required this.clientId,
    required this.clientName,
    required this.amount,
    required this.count,
  });

  factory ClientSpend.fromJson(Map<String, dynamic> j) => ClientSpend(
    clientId: (j['clientId'] ?? '').toString(),
    clientName: (j['clientName'] ?? 'Client').toString(),
    amount: _d(j['amount']),
    count: _i(j['count']),
  );
}

class OldestPendingExpense {
  final String id;
  final String description;
  final double amount;
  final String submittedBy;
  final String category;
  final DateTime? expenseDate;

  const OldestPendingExpense({
    required this.id,
    required this.description,
    required this.amount,
    required this.submittedBy,
    required this.category,
    this.expenseDate,
  });

  factory OldestPendingExpense.fromJson(Map<String, dynamic> j) =>
      OldestPendingExpense(
        id: (j['id'] ?? '').toString(),
        description: (j['description'] ?? '').toString(),
        amount: _d(j['amount']),
        submittedBy: (j['submittedBy'] ?? '').toString(),
        category: (j['category'] ?? '').toString(),
        expenseDate: _date(j['expenseDate']),
      );
}

class ApprovalsSnapshot {
  final int pendingCount;
  final double pendingAmount;
  final OldestPendingExpense? oldestPending;

  const ApprovalsSnapshot({
    this.pendingCount = 0,
    this.pendingAmount = 0,
    this.oldestPending,
  });

  factory ApprovalsSnapshot.fromJson(Map<String, dynamic> j) =>
      ApprovalsSnapshot(
        pendingCount: _i(j['pendingCount']),
        pendingAmount: _d(j['pendingAmount']),
        oldestPending: j['oldestPending'] is Map<String, dynamic>
            ? OldestPendingExpense.fromJson(
                j['oldestPending'] as Map<String, dynamic>,
              )
            : null,
      );
}

class RecurringOverview {
  final int active;
  final int paused;
  final double monthlyAmount;
  final DateTime? nextRunDate;

  const RecurringOverview({
    this.active = 0,
    this.paused = 0,
    this.monthlyAmount = 0,
    this.nextRunDate,
  });

  factory RecurringOverview.fromJson(Map<String, dynamic> j) =>
      RecurringOverview(
        active: _i(j['active']),
        paused: _i(j['paused']),
        monthlyAmount: _d(j['monthlyAmount']),
        nextRunDate: _date(j['nextRunDate']),
      );
}

class ExpenseAnalytics {
  final String scope; // 'self' or 'organization'
  final ExpenseSummary summary;
  final List<CategorySpend> categories;
  final List<MonthlySpend> trend;
  final List<SubmitterSpend> topSubmitters;
  final List<ClientSpend> clients;
  final ApprovalsSnapshot approvals;
  final RecurringOverview recurring;

  const ExpenseAnalytics({
    this.scope = 'organization',
    this.summary = const ExpenseSummary(),
    this.categories = const [],
    this.trend = const [],
    this.topSubmitters = const [],
    this.clients = const [],
    this.approvals = const ApprovalsSnapshot(),
    this.recurring = const RecurringOverview(),
  });

  factory ExpenseAnalytics.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(dynamic raw, T Function(Map<String, dynamic>) parse) {
      if (raw is! List) return <T>[];
      return raw
          .whereType<Map>()
          .map((e) => parse(Map<String, dynamic>.from(e)))
          .toList();
    }

    return ExpenseAnalytics(
      scope: (j['scope'] ?? 'organization').toString(),
      summary: j['summary'] is Map<String, dynamic>
          ? ExpenseSummary.fromJson(j['summary'] as Map<String, dynamic>)
          : const ExpenseSummary(),
      categories: list(j['categories'], CategorySpend.fromJson),
      trend: list(j['trend'], MonthlySpend.fromJson),
      topSubmitters: list(j['topSubmitters'], SubmitterSpend.fromJson),
      clients: list(j['clients'], ClientSpend.fromJson),
      approvals: j['approvals'] is Map<String, dynamic>
          ? ApprovalsSnapshot.fromJson(j['approvals'] as Map<String, dynamic>)
          : const ApprovalsSnapshot(),
      recurring: j['recurring'] is Map<String, dynamic>
          ? RecurringOverview.fromJson(j['recurring'] as Map<String, dynamic>)
          : const RecurringOverview(),
    );
  }
}

class RecurringTemplate {
  final String id;
  final String description;
  final double amount;
  final String category;
  final String frequency;
  final String status;
  final String submittedBy;
  final bool requiresApproval;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? nextRunDate;
  final DateTime? lastRunDate;

  const RecurringTemplate({
    required this.id,
    required this.description,
    required this.amount,
    required this.category,
    required this.frequency,
    required this.status,
    required this.submittedBy,
    required this.requiresApproval,
    this.startDate,
    this.endDate,
    this.nextRunDate,
    this.lastRunDate,
  });

  factory RecurringTemplate.fromJson(Map<String, dynamic> j) {
    final id = j['id'] ?? (j['_id'] is Map ? j['_id']['\$oid'] : j['_id']);
    return RecurringTemplate(
      id: (id ?? '').toString(),
      description: (j['description'] ?? j['name'] ?? 'Recurring expense')
          .toString(),
      amount: _d(j['amount']),
      category: (j['category'] ?? 'Other').toString(),
      frequency: (j['frequency'] ?? 'monthly').toString(),
      status: (j['status'] ?? 'active').toString(),
      submittedBy: (j['submittedBy'] ?? '').toString(),
      requiresApproval: j['requiresApproval'] == true,
      startDate: _date(j['startDate']),
      endDate: _date(j['endDate']),
      nextRunDate: _date(j['nextRunDate']),
      lastRunDate: _date(j['lastRunDate']),
    );
  }
}

class RecurringStats {
  final int total;
  final int active;
  final int paused;
  final int cancelled;
  final double activeAmount;
  final double monthlyEquivalent;
  final DateTime? nextRunDate;

  const RecurringStats({
    this.total = 0,
    this.active = 0,
    this.paused = 0,
    this.cancelled = 0,
    this.activeAmount = 0,
    this.monthlyEquivalent = 0,
    this.nextRunDate,
  });

  factory RecurringStats.fromJson(Map<String, dynamic> j) => RecurringStats(
    total: _i(j['total']),
    active: _i(j['active']),
    paused: _i(j['paused']),
    cancelled: _i(j['cancelled']),
    activeAmount: _d(j['activeAmount']),
    monthlyEquivalent: _d(j['monthlyEquivalent']),
    nextRunDate: _date(j['nextRunDate']),
  );
}

class ExpensePage {
  final List<dynamic> items;
  final Map<String, dynamic> summary;
  final int currentPage;
  final int totalPages;
  final int totalRecords;
  final bool hasNext;

  const ExpensePage({
    required this.items,
    required this.summary,
    required this.currentPage,
    required this.totalPages,
    required this.totalRecords,
    required this.hasNext,
  });
}
