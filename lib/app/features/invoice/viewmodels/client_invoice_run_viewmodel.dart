import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/timesheet/utils/payroll_export_period.dart';
import '../models/client_invoice_run_models.dart';

class ClientInvoiceRunState {
  final ClientInvoiceRunResult? result;
  final bool isLoading;
  final String? error;

  const ClientInvoiceRunState({
    this.result,
    this.isLoading = false,
    this.error,
  });

  ClientInvoiceRunState copyWith({
    ClientInvoiceRunResult? result,
    bool? isLoading,
    String? error,
  }) {
    return ClientInvoiceRunState(
      result: result ?? this.result,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

final clientInvoiceRunViewModelProvider =
    AsyncNotifierProvider<ClientInvoiceRunViewModel, ClientInvoiceRunState>(
      ClientInvoiceRunViewModel.new,
    );

class ClientInvoiceRunViewModel extends AsyncNotifier<ClientInvoiceRunState> {
  late ApiMethod _apiMethod;

  @override
  Future<ClientInvoiceRunState> build() async {
    _apiMethod = ref.watch(app_providers.apiMethodProvider);
    return const ClientInvoiceRunState();
  }

  Future<bool> run({
    required String organizationId,
    required DateTime from,
    required DateTime to,
    required bool persist,
    bool allowBlockedItems = false,
    String? overrideReason,
  }) async {
    final current = state.value ?? const ClientInvoiceRunState();
    state = AsyncValue.data(current.copyWith(isLoading: true));
    try {
      final response = await _apiMethod.generateClientPeriodInvoices(
        organizationId: organizationId,
        from: formatDateKey(from),
        to: formatDateKey(to),
        persist: persist,
        allowBlockedItems: allowBlockedItems,
        overrideReason: overrideReason,
      );
      final parsed = ClientInvoiceRunResult.fromJson(response);
      if (parsed.success) {
        state = AsyncValue.data(
          ClientInvoiceRunState(result: parsed, isLoading: false),
        );
        return true;
      }
      state = AsyncValue.data(
        current.copyWith(
          isLoading: false,
          error: parsed.error ?? 'Invoice run failed',
        ),
      );
      return false;
    } catch (e) {
      state = AsyncValue.data(
        current.copyWith(isLoading: false, error: e.toString()),
      );
      return false;
    }
  }
}
