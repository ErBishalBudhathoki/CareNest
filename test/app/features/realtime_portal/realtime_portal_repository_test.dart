import 'package:carenest/app/features/realtime_portal/repositories/realtime_portal_repository.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

class _FakeApiMethod extends Mock implements ApiMethod {
  Map<String, dynamic> liveResponse = const {'success': false};
  Map<String, dynamic> signatureResponse = const {'success': false};
  Map<String, dynamic> confirmationResponse = const {'success': false};
  String? markedConversationId;
  bool markReadSuccess = true;

  @override
  Future<Map<String, dynamic>> getLiveTracking({
    required String appointmentId,
  }) async => liveResponse;

  @override
  Future<Map<String, dynamic>> saveDigitalSignature({
    required String appointmentId,
    required String clientId,
    required String signatureData,
  }) async => signatureResponse;

  @override
  Future<Map<String, dynamic>> submitServiceConfirmation({
    required String appointmentId,
    required String clientId,
    required String workerId,
    required String signatureId,
    int? rating,
    String? feedback,
    List<Map<String, dynamic>>? checklist,
    List<String>? photos,
    List<Map<String, dynamic>>? incidents,
  }) async => confirmationResponse;

  @override
  Future<Map<String, dynamic>> getServiceConfirmation({
    required String appointmentId,
  }) async => confirmationResponse;

  @override
  Future<Map<String, dynamic>> markRealtimeConversationRead({
    required String conversationId,
  }) async {
    markedConversationId = conversationId;
    return markReadSuccess
        ? {'success': true, 'data': {'markedRead': 2}}
        : {'success': false, 'message': 'Forbidden'};
  }
}

void main() {
  late _FakeApiMethod api;
  late RealtimePortalRepository repository;

  setUp(() {
    api = _FakeApiMethod();
    repository = RealtimePortalRepository(api);
  });

  group('getLiveTracking', () {
    test('parses the nested backend payload into LiveLocation', () async {
      api.liveResponse = {
        'success': true,
        'data': {
          'appointmentId': 'appt-1',
          'workerId': 'worker-1',
          'status': 'active',
          'tracking': true,
          'currentLocation': {
            'latitude': -33.861,
            'longitude': 151.21,
            'accuracy': 8,
            'timestamp': '2026-12-20T01:00:00.000Z',
          },
          'distance': 450,
          'eta': 3,
        },
      };

      final location = await repository.getLiveTracking(appointmentId: 'appt-1');
      expect(location, isNotNull);
      expect(location!.appointmentId, 'appt-1');
      expect(location.workerId, 'worker-1');
      expect(location.latitude, -33.861);
      expect(location.longitude, 151.21);
      expect(location.accuracy, 8);
      expect(location.distance, 450);
      expect(location.eta, 3);
      expect(location.status, 'active');
    });

    test('parses a flat payload too', () async {
      api.liveResponse = {
        'success': true,
        'data': {
          'appointmentId': 'appt-2',
          'workerId': 'worker-2',
          'latitude': -33.9,
          'longitude': 151.1,
          'accuracy': 12,
          'timestamp': '2026-12-20T01:00:00.000Z',
        },
      };
      final location = await repository.getLiveTracking(appointmentId: 'appt-2');
      expect(location!.latitude, -33.9);
    });

    test('returns null when tracking has no GPS point yet or session is missing', () async {
      api.liveResponse = {
        'success': true,
        'data': {'appointmentId': 'appt-1', 'status': 'active', 'tracking': false},
      };
      expect(await repository.getLiveTracking(appointmentId: 'appt-1'), isNull);

      api.liveResponse = {'success': false, 'message': 'No active tracking session found'};
      expect(await repository.getLiveTracking(appointmentId: 'appt-1'), isNull);
    });
  });

  group('signature and confirmation id normalisation', () {
    test('saveSignature maps _id to id', () async {
      api.signatureResponse = {
        'success': true,
        'data': {
          '_id': '64b000000000000000000001',
          'appointmentId': 'appt-1',
          'clientId': 'client-1',
          'signatureData': 'abc',
          'timestamp': '2026-12-20T01:00:00.000Z',
          'hash': 'h',
          'verified': true,
        },
      };
      final sig = await repository.saveSignature(
        appointmentId: 'appt-1',
        clientId: 'client-1',
        signatureData: 'abc',
      );
      expect(sig.id, '64b000000000000000000001');
    });

    test('submitServiceConfirmation and getServiceConfirmation map _id to id', () async {
      api.confirmationResponse = {
        'success': true,
        'data': {
          '_id': '64b000000000000000000002',
          'appointmentId': 'appt-1',
          'clientId': 'client-1',
          'workerId': 'worker-1',
          'signatureId': '64b000000000000000000001',
          'rating': 5,
          'timestamp': '2026-12-20T02:00:00.000Z',
          'status': 'confirmed',
        },
      };
      final submitted = await repository.submitServiceConfirmation(
        appointmentId: 'appt-1',
        clientId: 'client-1',
        workerId: 'worker-1',
        signatureId: '64b000000000000000000001',
      );
      expect(submitted.id, '64b000000000000000000002');
      expect(submitted.status, 'confirmed');

      final fetched = await repository.getServiceConfirmation(
        appointmentId: 'appt-1',
      );
      expect(fetched!.id, '64b000000000000000000002');
    });
  });

  group('markConversationRead', () {
    test('calls the endpoint and surfaces failures', () async {
      await repository.markConversationRead(conversationId: 'conv-1');
      expect(api.markedConversationId, 'conv-1');

      api.markReadSuccess = false;
      expect(
        () => repository.markConversationRead(conversationId: 'conv-1'),
        throwsA(isA<Exception>()),
      );
    });
  });
}
