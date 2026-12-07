import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/backend/api_method.dart';
import '../models/payroll_adjustment_state.dart';

/// Admin viewmodel for the org-scoped payroll adjustment surface:
/// audit-trailed bulk pay changes + NDIA cost-model benchmarking.
///
/// All calls go through ApiMethod, which attaches the caller's auth token,
/// x-organization-id header and App Check token automatically; the backend
/// enforces org scoping and the admin role independently.
class PayrollAdjustmentViewModel extends Notifier<PayrollAdjustmentState> {
  ApiMethod get _api => ApiMethod();

  @override
  PayrollAdjustmentState build() {
    // Defer the first load: _loadAdjustments writes `state` synchronously,
    // and reading `state` inside build() hits Riverpod's uninitialized-provider
    // state (throws). A microtask runs after build() returns, so the state
    // exists by then. Start in loading so consumers never flash an empty
    // state before the first fetch lands.
    Future.microtask(_loadAdjustments);
    return const PayrollAdjustmentState(isLoading: true);
  }

  Future<void> _loadAdjustments() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final res = await _api.getPayrollAdjustments();
      if (res['success'] == true) {
        final data = res['data'] as Map<String, dynamic>? ?? const {};
        final items = (data['items'] is List)
            ? (data['items'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(PayrollAdjustmentItem.fromMap)
                  .toList()
            : const <PayrollAdjustmentItem>[];
        state = state.copyWith(adjustments: items, isLoading: false);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: res['message']?.toString() ?? 'Failed to load adjustments',
        );
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadAdjustments() => _loadAdjustments();

  Future<void> loadBenchmark({String? supportItemNumber}) async {
    state = state.copyWith(benchmarkLoading: true, error: null);
    try {
      final res = await _api.getPayrollBenchmarkSummary(
        supportItemNumber: supportItemNumber,
      );
      if (res['success'] == true) {
        final summary = PayrollBenchmarkSummary.fromMap(
          res['data'] as Map<String, dynamic>? ?? const {},
        );
        state = state.copyWith(benchmark: summary, benchmarkLoading: false);
      } else {
        state = state.copyWith(
          benchmarkLoading: false,
          error: res['message']?.toString() ?? 'Benchmark failed',
        );
      }
    } catch (e) {
      state = state.copyWith(benchmarkLoading: false, error: e.toString());
    }
  }

  /// No-write preview of who a raise would affect.
  Future<bool> previewAdjustment({
    required double percentRaise,
    String scopeMode = 'all',
    List<String> levels = const [],
  }) async {
    if (percentRaise <= 0 || percentRaise > 100) {
      state = state.copyWith(error: 'Enter a raise between 0.01% and 100%');
      return false;
    }
    state = state.copyWith(
      previewLoading: true,
      error: null,
      previewRows: const [],
    );
    try {
      final scope = scopeMode == 'levels'
          ? {'mode': 'levels', 'levels': levels}
          : {'mode': 'all'};
      final res = await _api.previewPayrollAdjustment(
        percentRaise: percentRaise,
        scope: scope,
      );
      if (res['success'] == true) {
        final data = res['data'] as Map<String, dynamic>? ?? const {};
        final rows = (data['employees'] is List)
            ? (data['employees'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(PayrollPreviewRow.fromMap)
                  .toList()
            : const <PayrollPreviewRow>[];
        state = state.copyWith(previewRows: rows, previewLoading: false);
        return true;
      }
      state = state.copyWith(
        previewLoading: false,
        error: res['message']?.toString() ?? 'Preview failed',
      );
      return false;
    } catch (e) {
      state = state.copyWith(previewLoading: false, error: e.toString());
      return false;
    }
  }

  /// Creates a draft adjustment. Returns the new adjustment's id on success,
  /// or null on failure (the error message lands in [PayrollAdjustmentState.error]
  /// for display).
  Future<String?> createDraft({
    required String name,
    required double percentRaise,
    required DateTime effectiveDate,
    required String reason,
    String source = 'business_decision',
    String scopeMode = 'all',
    List<String> levels = const [],
  }) async {
    state = state.copyWith(isMutating: true, error: null);
    try {
      final scope = scopeMode == 'levels'
          ? {'mode': 'levels', 'levels': levels}
          : {'mode': 'all'};
      final res = await _api.createPayrollAdjustment(
        name: name,
        percentRaise: percentRaise,
        effectiveDate: effectiveDate.toUtc().toIso8601String(),
        reason: reason,
        source: source,
        scope: scope,
      );
      state = state.copyWith(isMutating: false);
      if (res['success'] == true) {
        await _loadAdjustments();
        final data = res['data'];
        if (data is Map) {
          return (data['_id'] ?? data['id'])?.toString();
        }
        return null;
      }
      state = state.copyWith(
        error: res['message']?.toString() ?? 'Could not create adjustment',
      );
      return null;
    } catch (e) {
      state = state.copyWith(isMutating: false, error: e.toString());
      return null;
    }
  }

  /// Applies a draft. All-or-nothing on the backend; rolls back on partial
  /// failure. Returns an error message, or null on success.
  Future<String?> applyAdjustment(String id) async {
    state = state.copyWith(isMutating: true, error: null);
    try {
      final res = await _api.applyPayrollAdjustment(id);
      state = state.copyWith(isMutating: false);
      if (res['success'] == true) {
        await _loadAdjustments();
        return null;
      }
      return res['message']?.toString() ?? 'Could not apply adjustment';
    } catch (e) {
      state = state.copyWith(isMutating: false, error: e.toString());
      return e.toString();
    }
  }

  /// Reverts an applied adjustment, restoring exact before-snapshots.
  /// Returns an error message, or null on success.
  Future<String?> revertAdjustment(String id, String reason) async {
    state = state.copyWith(isMutating: true, error: null);
    try {
      final res = await _api.revertPayrollAdjustment(id, reason);
      state = state.copyWith(isMutating: false);
      if (res['success'] == true) {
        await _loadAdjustments();
        return null;
      }
      return res['message']?.toString() ?? 'Could not revert adjustment';
    } catch (e) {
      state = state.copyWith(isMutating: false, error: e.toString());
      return e.toString();
    }
  }

  void clearError() => state = state.copyWith(error: null);
}

final payrollAdjustmentViewModelProvider =
    NotifierProvider<PayrollAdjustmentViewModel, PayrollAdjustmentState>(
      PayrollAdjustmentViewModel.new,
    );
