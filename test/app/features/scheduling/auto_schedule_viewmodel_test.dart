import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/scheduling/models/auto_schedule_models.dart';
import 'package:carenest/app/features/scheduling/viewmodels/auto_schedule_viewmodel.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

Map<String, dynamic> _draftJson({String status = 'draft'}) => {
  'id': 'draft-1',
  'periodStart': '2026-12-21T00:00:00.000Z',
  'periodEnd': '2027-01-03T00:00:00.000Z',
  'status': status,
  'summary': {
    'totalSlots': 2,
    'filledSlots': 1,
    'unfilledSlots': 1,
    'approvedSlots': status == 'approved' ? 1 : 0,
  },
  'slots': [
    {
      'slotId': 'slot-1',
      'kind': 'assignment',
      'clientId': 'c1',
      'clientEmail': 'client@x.com',
      'clientName': 'Nia Ndia',
      'date': '2026-12-28',
      'startTime': '09:00',
      'endTime': '12:00',
      'ndisItem': {'itemNumber': '0101', 'itemName': 'Self care'},
      'employeeEmail': 'alice@x.com',
      'employeeName': 'Alice A',
      'score': 87.5,
      'factors': [
        {'name': 'Preferred worker', 'score': 100, 'weight': 30, 'detail': 'Requested'},
      ],
      'status': 'proposed',
    },
    {
      'slotId': 'slot-2',
      'kind': 'sil_shift',
      'clientId': 'c2',
      'clientEmail': 'sil@x.com',
      'clientName': 'Sam Sil',
      'date': '2026-12-28',
      'startTime': '16:00',
      'endTime': '20:00',
      'shiftType': 'evening',
      'status': 'unfilled',
      'skipReason': 'No eligible employee (2 × On approved leave)',
    },
  ],
};

class _FakeApiMethod extends Mock implements ApiMethod {
  String draftStatus = 'draft';
  List<String>? approvedSlotIds;

  @override
  Future<Map<String, dynamic>> getAutoScheduleDemand({
    required String from,
    required String to,
    bool includeSil = true,
    bool includeNonSil = true,
  }) async => {
    'success': true,
    'data': {
      'from': from,
      'to': to,
      'summary': {'total': 5, 'gaps': 3, 'covered': 2},
      'slots': [],
    },
  };

  @override
  Future<Map<String, dynamic>> createAutoScheduleDraft({
    required String from,
    required String to,
    Map<String, dynamic>? options,
  }) async => {'success': true, 'data': _draftJson()};

  @override
  Future<Map<String, dynamic>> listAutoScheduleDrafts({String? status}) async => {
    'success': true,
    'data': [_draftJson()],
  };

  @override
  Future<Map<String, dynamic>> updateAutoScheduleSlot({
    required String draftId,
    required String slotId,
    String? employeeEmail,
  }) async => {'success': true, 'data': _draftJson()};

  @override
  Future<Map<String, dynamic>> getAutoScheduleSlotCandidates({
    required String draftId,
    required String slotId,
    int limit = 5,
  }) async => {
    'success': true,
    'data': {
      'candidates': [
        {
          'employeeId': 'e1',
          'employeeEmail': 'alice@x.com',
          'employeeName': 'Alice A',
          'score': 90,
          'factors': [
            {'name': 'Weekly load balance', 'score': 80, 'weight': 25, 'detail': '10h of 38h'},
          ],
        },
      ],
      'rejectionSummary': '',
    },
  };

  @override
  Future<Map<String, dynamic>> approveAutoScheduleDraft({
    required String draftId,
    List<String>? slotIds,
  }) async {
    approvedSlotIds = slotIds;
    return {
      'success': true,
      'data': {
        'approved': [
          {'slotId': 'slot-1', 'employeeEmail': 'alice@x.com'},
        ],
        'failed': [],
        'draft': _draftJson(status: 'approved'),
      },
    };
  }

  @override
  Future<Map<String, dynamic>> discardAutoScheduleDraft(String draftId) async => {
    'success': true,
    'data': _draftJson(status: 'discarded'),
  };
}

void main() {
  test('parses draft/slot models', () {
    final draft = AutoScheduleDraftModel.fromJson(_draftJson());
    expect(draft.id, 'draft-1');
    expect(draft.slots, hasLength(2));
    expect(draft.slots[0].isProposed, isTrue);
    expect(draft.slots[0].supportLabel, 'Self care (0101)');
    expect(draft.slots[0].score, 87.5);
    expect(draft.slots[1].isSil, isTrue);
    expect(draft.slots[1].isUnfilled, isTrue);
    expect(draft.slots[1].skipReason, contains('On approved leave'));
    expect(draft.isEditable, isTrue);
  });

  test('viewmodel previews demand, generates a draft and approves it', () async {
    final api = _FakeApiMethod();
    final container = ProviderContainer(
      overrides: [app_providers.apiMethodProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);
    final notifier = container.read(autoScheduleViewModelProvider.notifier);
    final from = DateTime(2026, 12, 21);
    final to = DateTime(2027, 1, 3);

    await notifier.previewDemand(from: from, to: to);
    var state = container.read(autoScheduleViewModelProvider);
    expect(state.demand!.gaps, 3);
    expect(state.demand!.covered, 2);

    final draft = await notifier.generateDraft(from: from, to: to);
    state = container.read(autoScheduleViewModelProvider);
    expect(draft, isNotNull);
    expect(state.draft!.slots, hasLength(2));
    expect(state.recentDrafts, hasLength(1));

    final candidates = await notifier.loadCandidates('slot-2');
    expect(candidates.candidates.first.employeeEmail, 'alice@x.com');

    final result = await notifier.approve(slotIds: ['slot-1']);
    state = container.read(autoScheduleViewModelProvider);
    expect(api.approvedSlotIds, ['slot-1']);
    expect(result!.approvedCount, 1);
    expect(state.approvalResult, isNotNull);
    expect(state.draft!.status, 'approved');
  });

  test('viewmodel discards the draft', () async {
    final api = _FakeApiMethod();
    final container = ProviderContainer(
      overrides: [app_providers.apiMethodProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);
    final notifier = container.read(autoScheduleViewModelProvider.notifier);
    await notifier.generateDraft(from: DateTime(2026, 12, 21), to: DateTime(2027, 1, 3));
    expect(container.read(autoScheduleViewModelProvider).draft, isNotNull);

    final error = await notifier.discard();
    expect(error, isNull);
    expect(container.read(autoScheduleViewModelProvider).draft, isNull);
  });
}
