import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/backend/api_method.dart';
import '../models/price_consent_state.dart';

/// Admin viewmodel for price-change consent tracking (NDIA participant
/// agreement). All calls go through ApiMethod (auth + x-organization-id
/// attached automatically; backend enforces org scope + admin role).
class PriceConsentViewModel extends Notifier<PriceConsentState> {
  ApiMethod get _api => ApiMethod();

  @override
  PriceConsentState build() {
    // Defer: _loadCampaigns writes `state` synchronously and reading `state`
    // inside build() hits Riverpod's uninitialized-provider state.
    Future.microtask(_loadCampaigns);
    return const PriceConsentState(isLoading: true);
  }

  Future<void> _loadCampaigns() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final res = await _api.getPriceChangeCampaigns();
      if (res['success'] == true) {
        final data = res['data'] as Map<String, dynamic>? ?? const {};
        final items = (data['items'] is List)
            ? (data['items'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(PriceChangeCampaignItem.fromMap)
                  .toList()
            : const <PriceChangeCampaignItem>[];
        state = state.copyWith(campaigns: items, isLoading: false);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: res['message']?.toString() ?? 'Failed to load campaigns',
        );
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadCampaigns() => _loadCampaigns();

  Future<void> loadDetail(String id) async {
    state = state.copyWith(detailLoading: true, error: null);
    try {
      final res = await _api.getPriceChangeCampaign(id);
      if (res['success'] == true) {
        final data = res['data'];
        final detail = data is Map<String, dynamic>
            ? CampaignDetail.fromMap(data)
            : null;
        state = state.copyWith(detail: detail, detailLoading: false);
      } else {
        state = state.copyWith(
          detailLoading: false,
          error: res['message']?.toString() ?? 'Failed to load campaign',
        );
      }
    } catch (e) {
      state = state.copyWith(detailLoading: false, error: e.toString());
    }
  }

  /// Creates a draft campaign. Returns the new id, or null on failure
  /// (message lands in [PriceConsentState.error]).
  Future<String?> createCampaign({
    required String title,
    required String description,
    required DateTime effectiveDate,
    List<String> supportItemNumbers = const [],
  }) async {
    state = state.copyWith(isMutating: true, error: null);
    try {
      final res = await _api.createPriceChangeCampaign(
        title: title,
        description: description,
        effectiveDate: effectiveDate.toUtc().toIso8601String(),
        supportItemNumbers: supportItemNumbers,
      );
      state = state.copyWith(isMutating: false);
      if (res['success'] == true) {
        await _loadCampaigns();
        final data = res['data'];
        if (data is Map) return (data['_id'] ?? data['id'])?.toString();
        return null;
      }
      state = state.copyWith(
        error: res['message']?.toString() ?? 'Could not create campaign',
      );
      return null;
    } catch (e) {
      state = state.copyWith(isMutating: false, error: e.toString());
      return null;
    }
  }

  Future<String?> send(String id) => _mutate(
    () => _api.sendPriceChangeCampaign(id),
    // Refresh BOTH: the open detail screen shows the campaign object and
    // would otherwise keep displaying the pre-send status chip.
    onDone: () async {
      await loadDetail(id);
      await _loadCampaigns();
    },
  );

  Future<String?> remind(String id) => _mutate(
    () => _api.remindPriceChangeCampaign(id),
    onDone: () async {
      await loadDetail(id);
      await _loadCampaigns();
    },
  );

  Future<String?> close(String id, String reason) => _mutate(
    () => _api.closePriceChangeCampaign(id, reason),
    onDone: () => _loadCampaigns(),
  );

  Future<String?> recordConsent({
    required String campaignId,
    required String clientId,
    required String status,
    required String method,
    String? evidenceNote,
  }) => _mutate(
    () => _api.recordPriceChangeConsent(
      campaignId: campaignId,
      clientId: clientId,
      status: status,
      method: method,
      evidenceNote: evidenceNote,
    ),
    // Refresh both: the detail rows AND the campaign-list tally.
    onDone: () async {
      await loadDetail(campaignId);
      await _loadCampaigns();
    },
  );

  Future<String?> _mutate(
    Future<Map<String, dynamic>> Function() call, {
    required Future<void> Function() onDone,
  }) async {
    state = state.copyWith(isMutating: true, error: null);
    try {
      final res = await call();
      state = state.copyWith(isMutating: false);
      if (res['success'] == true) {
        await onDone();
        return null;
      }
      return res['message']?.toString() ?? 'Action failed';
    } catch (e) {
      state = state.copyWith(isMutating: false, error: e.toString());
      return e.toString();
    }
  }

  void clearError() => state = state.copyWith(error: null);
}

final priceConsentViewModelProvider =
    NotifierProvider<PriceConsentViewModel, PriceConsentState>(
      PriceConsentViewModel.new,
    );

/// Participant-side viewmodel (client portal price changes).
class ClientPriceConsentViewModel extends Notifier<ClientPriceConsentState> {
  ApiMethod get _api => ApiMethod();

  @override
  ClientPriceConsentState build() {
    Future.microtask(_load);
    return const ClientPriceConsentState(isLoading: true);
  }

  Future<void> _load() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final res = await _api.getMyPriceChanges();
      if (res['success'] == true) {
        final data = res['data'] as Map<String, dynamic>? ?? const {};
        final items = (data['items'] is List)
            ? (data['items'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(MyPriceChange.fromMap)
                  .toList()
            : const <MyPriceChange>[];
        state = state.copyWith(myChanges: items, isLoading: false);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: res['message']?.toString() ?? 'Failed to load price changes',
        );
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> load() => _load();

  Future<String?> respond(String campaignId, bool consent) async {
    state = state.copyWith(isMutating: true, error: null);
    try {
      final res = await _api.respondToPriceChange(campaignId, consent);
      state = state.copyWith(isMutating: false);
      if (res['success'] == true) {
        await _load();
        return null;
      }
      return res['message']?.toString() ?? 'Could not record response';
    } catch (e) {
      state = state.copyWith(isMutating: false, error: e.toString());
      return e.toString();
    }
  }
}

final clientPriceConsentViewModelProvider =
    NotifierProvider<ClientPriceConsentViewModel, ClientPriceConsentState>(
      ClientPriceConsentViewModel.new,
    );
