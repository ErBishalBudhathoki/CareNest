import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:carenest/app/features/training_compliance/models/compliance_checklist.dart';
import 'package:carenest/app/features/training_compliance/repositories/training_compliance_repository.dart';

part 'compliance_viewmodel.freezed.dart';

@freezed
abstract class ComplianceState with _$ComplianceState {
  const factory ComplianceState({
    @Default(false) bool isLoading,
    @Default([]) List<ComplianceChecklist> checklists,
    String? errorMessage,
  }) = _ComplianceState;
}

class ComplianceViewModel extends Notifier<ComplianceState> {
  // NOTE: never cache providers in `late final` fields here — build() can
  // re-run on the same notifier instance and reassigning a late final
  // throws LateInitializationError.
  TrainingComplianceRepository get _repository =>
      ref.read(trainingComplianceRepositoryProvider);

  @override
  ComplianceState build() {
    ref.watch(trainingComplianceRepositoryProvider);
    return const ComplianceState();
  }

  Future<void> loadChecklists() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final lists = await _repository.getChecklists();
      state = state.copyWith(isLoading: false, checklists: lists);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> createChecklist(Map<String, dynamic> data) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _repository.createChecklist(data);
      await loadChecklists();
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  /// Returns true when the server saved the progress, so the screen can confirm it (B47).
  Future<bool> updateChecklistStatus(
    String checklistId,
    Map<String, bool> itemsStatus,
    bool isCompleted,
  ) async {
    try {
      await _repository.updateChecklistStatus(
        checklistId,
        itemsStatus,
        isCompleted,
      );
      await loadChecklists();
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<void> updateChecklist(
    String checklistId,
    Map<String, dynamic> data,
  ) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _repository.updateChecklist(checklistId, data);
      await loadChecklists();
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<void> deleteChecklist(String checklistId) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _repository.deleteChecklist(checklistId);
      await loadChecklists();
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }
}
