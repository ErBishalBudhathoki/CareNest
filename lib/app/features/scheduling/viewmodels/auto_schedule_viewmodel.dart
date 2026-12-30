import 'package:carenest/app/features/scheduling/models/auto_schedule_models.dart';
import 'package:carenest/app/features/scheduling/repositories/auto_schedule_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AutoScheduleState {
  final bool isLoading;
  final bool isGenerating;
  final bool isApproving;
  final String? error;
  final DemandPreview? demand;
  final AutoScheduleDraftModel? draft;
  final List<AutoScheduleDraftModel> recentDrafts;
  final ApprovalResult? approvalResult;

  const AutoScheduleState({
    this.isLoading = false,
    this.isGenerating = false,
    this.isApproving = false,
    this.error,
    this.demand,
    this.draft,
    this.recentDrafts = const [],
    this.approvalResult,
  });

  AutoScheduleState copyWith({
    bool? isLoading,
    bool? isGenerating,
    bool? isApproving,
    String? error,
    bool clearError = false,
    DemandPreview? demand,
    bool clearDemand = false,
    AutoScheduleDraftModel? draft,
    bool clearDraft = false,
    List<AutoScheduleDraftModel>? recentDrafts,
    ApprovalResult? approvalResult,
    bool clearApprovalResult = false,
  }) {
    return AutoScheduleState(
      isLoading: isLoading ?? this.isLoading,
      isGenerating: isGenerating ?? this.isGenerating,
      isApproving: isApproving ?? this.isApproving,
      error: clearError ? null : (error ?? this.error),
      demand: clearDemand ? null : (demand ?? this.demand),
      draft: clearDraft ? null : (draft ?? this.draft),
      recentDrafts: recentDrafts ?? this.recentDrafts,
      approvalResult: clearApprovalResult
          ? null
          : (approvalResult ?? this.approvalResult),
    );
  }
}

class AutoScheduleViewModel extends Notifier<AutoScheduleState> {
  AutoScheduleRepository get _repository =>
      ref.read(autoScheduleRepositoryProvider);

  @override
  AutoScheduleState build() {
    ref.watch(autoScheduleRepositoryProvider);
    return const AutoScheduleState();
  }

  Future<void> loadRecentDrafts() async {
    try {
      final drafts = await _repository.listDrafts();
      state = state.copyWith(recentDrafts: drafts);
    } catch (e) {
      debugPrint('Error loading drafts: $e');
    }
  }

  Future<void> previewDemand({
    required DateTime from,
    required DateTime to,
    bool includeSil = true,
    bool includeNonSil = true,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearDemand: true,
    );
    try {
      final demand = await _repository.previewDemand(
        from: from,
        to: to,
        includeSil: includeSil,
        includeNonSil: includeNonSil,
      );
      state = state.copyWith(isLoading: false, demand: demand);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _clean(e));
    }
  }

  Future<AutoScheduleDraftModel?> generateDraft({
    required DateTime from,
    required DateTime to,
    bool includeSil = true,
    bool includeNonSil = true,
  }) async {
    state = state.copyWith(
      isGenerating: true,
      clearError: true,
      clearApprovalResult: true,
    );
    try {
      final draft = await _repository.createDraft(
        from: from,
        to: to,
        options: {'includeSil': includeSil, 'includeNonSil': includeNonSil},
      );
      state = state.copyWith(
        isGenerating: false,
        draft: draft,
        clearDemand: true,
      );
      await loadRecentDrafts();
      return draft;
    } catch (e) {
      state = state.copyWith(isGenerating: false, error: _clean(e));
      return null;
    }
  }

  Future<void> openDraft(String draftId) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearApprovalResult: true,
    );
    try {
      final draft = await _repository.getDraft(draftId);
      state = state.copyWith(isLoading: false, draft: draft);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _clean(e));
    }
  }

  void closeDraft() {
    state = state.copyWith(clearDraft: true, clearApprovalResult: true);
  }

  Future<SlotCandidatesResult> loadCandidates(String slotId) async {
    final draft = state.draft;
    if (draft == null) {
      return const SlotCandidatesResult(candidates: []);
    }
    return _repository.getSlotCandidates(draftId: draft.id, slotId: slotId);
  }

  Future<String?> updateSlot(String slotId, String? employeeEmail) async {
    final draft = state.draft;
    if (draft == null) return 'No draft open';
    try {
      final updated = await _repository.updateSlot(
        draftId: draft.id,
        slotId: slotId,
        employeeEmail: employeeEmail,
      );
      state = state.copyWith(draft: updated, clearError: true);
      return null;
    } catch (e) {
      return _clean(e);
    }
  }

  Future<ApprovalResult?> approve({List<String>? slotIds}) async {
    final draft = state.draft;
    if (draft == null) return null;
    state = state.copyWith(isApproving: true, clearError: true);
    try {
      final result = await _repository.approve(
        draftId: draft.id,
        slotIds: slotIds,
      );
      state = state.copyWith(
        isApproving: false,
        approvalResult: result,
        draft: result.draft ?? draft,
      );
      await loadRecentDrafts();
      return result;
    } catch (e) {
      state = state.copyWith(isApproving: false, error: _clean(e));
      return null;
    }
  }

  Future<String?> discard() async {
    final draft = state.draft;
    if (draft == null) return 'No draft open';
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repository.discard(draft.id);
      state = state.copyWith(
        isLoading: false,
        clearDraft: true,
        clearApprovalResult: true,
      );
      await loadRecentDrafts();
      return null;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _clean(e));
      return _clean(e);
    }
  }

  String _clean(Object error) {
    var message = error.toString().trim();
    while (message.startsWith('Exception: ')) {
      message = message.substring('Exception: '.length).trim();
    }
    return message;
  }
}

final autoScheduleViewModelProvider =
    NotifierProvider<AutoScheduleViewModel, AutoScheduleState>(
      AutoScheduleViewModel.new,
    );
