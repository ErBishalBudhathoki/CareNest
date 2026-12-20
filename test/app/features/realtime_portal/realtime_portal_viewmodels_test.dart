import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/realtime_portal/viewmodels/messaging_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/realtime_tracking_viewmodel.dart';
import 'package:carenest/app/features/realtime_portal/viewmodels/service_confirmation_viewmodel.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

class _FakeApiMethod extends Mock implements ApiMethod {
  int markReadCalls = 0;
  Map<String, dynamic> liveResponse = const {'success': false};

  @override
  Future<Map<String, dynamic>> getUserConversations({
    required String userId,
  }) async => {
    'success': true,
    'data': [
      {
        '_id': 'conv-1',
        'appointmentId': 'appt-1',
        'clientId': 'client-1',
        'workerId': 'worker-1',
        'organizationId': 'org-1',
        'participants': ['worker-1', 'client-1'],
        'createdAt': '2026-12-20T00:00:00.000Z',
        'unreadCount': {'worker-1': 2, 'client-1': 5},
        'unreadForUser': 2,
      },
      {
        '_id': 'conv-2',
        'appointmentId': 'appt-2',
        'clientId': 'client-1',
        'workerId': 'worker-1',
        'organizationId': 'org-1',
        'participants': ['worker-1', 'client-1'],
        'createdAt': '2026-12-20T00:00:00.000Z',
        'unreadCount': {'worker-1': 1, 'client-1': 0},
        'unreadForUser': 1,
      },
    ],
  };

  @override
  Future<Map<String, dynamic>> markRealtimeConversationRead({
    required String conversationId,
  }) async {
    markReadCalls += 1;
    return {'success': true, 'data': {'markedRead': 2}};
  }

  @override
  Future<Map<String, dynamic>> getLiveTracking({
    required String appointmentId,
  }) async => liveResponse;

  @override
  Future<Map<String, dynamic>> getChecklistTemplate({
    required String serviceType,
  }) async => {
    'success': true,
    'data': [
      {'id': 1, 'item': 'Home safe', 'required': true},
      {'id': 2, 'item': 'Meals prepared', 'required': false},
    ],
  };

  @override
  Future<Map<String, dynamic>> getServiceConfirmation({
    required String appointmentId,
  }) async => {'success': false, 'message': 'Service confirmation not found'};
}

void main() {
  test('messaging unread counts only the caller and clears on mark-read', () async {
    final api = _FakeApiMethod();
    final container = ProviderContainer(
      overrides: [app_providers.apiMethodProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);

    await container
        .read(messagingViewModelProvider.notifier)
        .getUserConversations(userId: 'worker-1');
    expect(container.read(messagingViewModelProvider).unreadCount, 3);

    await container
        .read(messagingViewModelProvider.notifier)
        .markConversationRead(conversationId: 'conv-1');
    final state = container.read(messagingViewModelProvider);
    expect(api.markReadCalls, 1);
    expect(state.unreadCount, 1);
    expect(
      state.conversations.firstWhere((c) => c.id == 'conv-1').unreadForUser,
      0,
    );
  });

  test('tracking viewmodel records the active appointment and supports silent polling', () async {
    final api = _FakeApiMethod()
      ..liveResponse = {
        'success': true,
        'data': {
          'appointmentId': 'appt-1',
          'workerId': 'worker-1',
          'status': 'active',
          'tracking': true,
          'currentLocation': {
            'latitude': -33.86,
            'longitude': 151.2,
            'accuracy': 5,
            'timestamp': '2026-12-20T01:00:00.000Z',
          },
        },
      };
    final container = ProviderContainer(
      overrides: [app_providers.apiMethodProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(realtimeTrackingViewModelProvider.notifier);
    await notifier.getLiveTracking(appointmentId: 'appt-1');
    var state = container.read(realtimeTrackingViewModelProvider);
    expect(state.activeAppointmentId, 'appt-1');
    expect(state.isTracking, true);
    expect(state.liveLocation!.latitude, -33.86);

    await notifier.getLiveTracking(appointmentId: 'appt-1', silent: true);
    state = container.read(realtimeTrackingViewModelProvider);
    expect(state.isLoading, false);
    expect(state.liveLocation!.latitude, -33.86);
  });

  test('loading an appointment without a confirmation keeps the checklist template', () async {
    final api = _FakeApiMethod();
    final container = ProviderContainer(
      overrides: [app_providers.apiMethodProvider.overrideWithValue(api)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(serviceConfirmationViewModelProvider.notifier);
    await notifier.getChecklistTemplate(serviceType: 'home_care');
    expect(container.read(serviceConfirmationViewModelProvider).checklist.length, 2);

    await notifier.getConfirmation(appointmentId: 'appt-1');
    final state = container.read(serviceConfirmationViewModelProvider);
    expect(state.confirmation, isNull);
    expect(state.checklist.length, 2);
  });
}
