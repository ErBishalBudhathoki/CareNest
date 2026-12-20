import 'package:carenest/app/core/providers/app_providers.dart';
import 'package:carenest/app/features/scheduling/models/auto_schedule_models.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final autoScheduleRepositoryProvider = Provider<AutoScheduleRepository>((ref) {
  return AutoScheduleRepository(ref.watch(apiMethodProvider));
});

class AutoScheduleRepository {
  final ApiMethod _api;

  AutoScheduleRepository(this._api);

  String _message(Map<String, dynamic> response, String fallback) =>
      response['message']?.toString() ?? fallback;

  Future<DemandPreview> previewDemand({
    required DateTime from,
    required DateTime to,
    bool includeSil = true,
    bool includeNonSil = true,
  }) async {
    final response = await _api.getAutoScheduleDemand(
      from: _isoDate(from),
      to: _isoDate(to),
      includeSil: includeSil,
      includeNonSil: includeNonSil,
    );
    if (response['success'] == true && response['data'] is Map) {
      return DemandPreview.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    }
    throw Exception(_message(response, 'Failed to preview demand'));
  }

  Future<AutoScheduleDraftModel> createDraft({
    required DateTime from,
    required DateTime to,
    Map<String, dynamic>? options,
  }) async {
    final response = await _api.createAutoScheduleDraft(
      from: _isoDate(from),
      to: _isoDate(to),
      options: options,
    );
    if (response['success'] == true && response['data'] is Map) {
      return AutoScheduleDraftModel.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    }
    throw Exception(_message(response, 'Failed to generate draft'));
  }

  Future<List<AutoScheduleDraftModel>> listDrafts({String? status}) async {
    final response = await _api.listAutoScheduleDrafts(status: status);
    if (response['success'] == true && response['data'] is List) {
      return (response['data'] as List)
          .whereType<Map>()
          .map(
            (d) => AutoScheduleDraftModel.fromJson(
              Map<String, dynamic>.from(d),
            ),
          )
          .toList();
    }
    throw Exception(_message(response, 'Failed to load drafts'));
  }

  Future<AutoScheduleDraftModel> getDraft(String draftId) async {
    final response = await _api.getAutoScheduleDraft(draftId);
    if (response['success'] == true && response['data'] is Map) {
      return AutoScheduleDraftModel.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    }
    throw Exception(_message(response, 'Failed to load draft'));
  }

  Future<SlotCandidatesResult> getSlotCandidates({
    required String draftId,
    required String slotId,
    int limit = 5,
  }) async {
    final response = await _api.getAutoScheduleSlotCandidates(
      draftId: draftId,
      slotId: slotId,
      limit: limit,
    );
    if (response['success'] == true && response['data'] is Map) {
      final data = Map<String, dynamic>.from(response['data'] as Map);
      final candidates = (data['candidates'] as List? ?? [])
          .whereType<Map>()
          .map(
            (c) => CandidateMatch.fromJson(Map<String, dynamic>.from(c)),
          )
          .toList();
      return SlotCandidatesResult(
        candidates: candidates,
        rejectionSummary: data['rejectionSummary']?.toString() ?? '',
      );
    }
    throw Exception(_message(response, 'Failed to load candidates'));
  }

  Future<AutoScheduleDraftModel> updateSlot({
    required String draftId,
    required String slotId,
    String? employeeEmail,
  }) async {
    final response = await _api.updateAutoScheduleSlot(
      draftId: draftId,
      slotId: slotId,
      employeeEmail: employeeEmail,
    );
    if (response['success'] == true && response['data'] is Map) {
      return AutoScheduleDraftModel.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    }
    throw Exception(_message(response, 'Failed to update slot'));
  }

  Future<ApprovalResult> approve({
    required String draftId,
    List<String>? slotIds,
  }) async {
    final response = await _api.approveAutoScheduleDraft(
      draftId: draftId,
      slotIds: slotIds,
    );
    if (response['success'] == true && response['data'] is Map) {
      final data = Map<String, dynamic>.from(response['data'] as Map);
      final approved = (data['approved'] as List? ?? []).length;
      final failures = (data['failed'] as List? ?? [])
          .whereType<Map>()
          .map(
            (f) => ApprovalFailure.fromJson(Map<String, dynamic>.from(f)),
          )
          .toList();
      final draft = data['draft'] is Map
          ? AutoScheduleDraftModel.fromJson(
              Map<String, dynamic>.from(data['draft'] as Map),
            )
          : null;
      return ApprovalResult(
        approvedCount: approved,
        failures: failures,
        draft: draft,
      );
    }
    throw Exception(_message(response, 'Failed to approve draft'));
  }

  Future<AutoScheduleDraftModel> discard(String draftId) async {
    final response = await _api.discardAutoScheduleDraft(draftId);
    if (response['success'] == true && response['data'] is Map) {
      return AutoScheduleDraftModel.fromJson(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    }
    throw Exception(_message(response, 'Failed to discard draft'));
  }

  String _isoDate(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
