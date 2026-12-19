import 'dart:convert';
import 'dart:typed_data';

import 'package:carenest/app/features/documents/services/document_send_service.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

class _FakeApiMethod extends Mock implements ApiMethod {
  Map<String, dynamic> response = {
    'success': true,
    'data': {
      'sentTo': 'client@example.com',
      'fileName': 'invoice_INV-1.pdf',
      'sizeBytes': 12,
      'duplicate': false,
      'messageId': '<mid@test>',
    },
    'message': 'Sent to client@example.com',
  };
  Map<String, dynamic>? lastBody;

  @override
  Future<Map<String, dynamic>> sendDocument({
    required String type,
    String? documentId,
    String? recipientEmail,
    String? recipientName,
    String? subject,
    String? message,
    String? fileName,
    String? pdfBase64,
    String? csvContent,
    String? contentBase64,
    Map<String, dynamic>? meta,
    String? intro,
    List<List<String>>? rows,
  }) async {
    lastBody = {
      'type': type,
      'documentId': documentId,
      'recipientEmail': recipientEmail,
      'subject': subject,
      'message': message,
      'fileName': fileName,
      'pdfBase64': pdfBase64,
      'csvContent': csvContent,
      'contentBase64': contentBase64,
      'meta': meta,
    };
    return response;
  }
}

void main() {
  test('rejects an invalid recipient before calling the API', () async {
    final api = _FakeApiMethod();
    final service = DocumentSendService(api);
    final result = await service.send(
      type: 'invoice',
      documentId: 'inv1',
      recipientEmail: 'not-an-email',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    expect(result.success, isFalse);
    expect(result.errorCode, 'INVALID_RECIPIENT');
    expect(api.lastBody, isNull);
  });

  test('encodes PDF bytes and forwards document context', () async {
    final api = _FakeApiMethod();
    final service = DocumentSendService(api);
    final result = await service.send(
      type: 'invoice',
      documentId: 'inv1',
      recipientEmail: ' client@example.com ',
      message: '  Please pay by Friday  ',
      bytes: Uint8List.fromList(utf8.encode('%PDF-1.4')),
      fileName: 'invoice_INV-1.pdf',
    );
    expect(result.success, isTrue);
    expect(result.sentTo, 'client@example.com');
    expect(result.duplicate, isFalse);
    expect(api.lastBody?['type'], 'invoice');
    expect(api.lastBody?['documentId'], 'inv1');
    expect(api.lastBody?['recipientEmail'], 'client@example.com');
    expect(api.lastBody?['message'], 'Please pay by Friday');
    expect(api.lastBody?['pdfBase64'], base64Encode(utf8.encode('%PDF-1.4')));
    expect(api.lastBody?['fileName'], 'invoice_INV-1.pdf');
  });

  test('forwards CSV content for claim batches and payroll exports', () async {
    final api = _FakeApiMethod();
    final service = DocumentSendService(api);
    await service.send(
      type: 'claim_batch',
      documentId: 'batch1',
      recipientEmail: 'admin@example.com',
      csvContent: 'a,b\n1,2\n',
      fileName: 'claim_batch_1.csv',
    );
    expect(api.lastBody?['csvContent'], 'a,b\n1,2\n');
    expect(api.lastBody?['fileName'], 'claim_batch_1.csv');
  });

  test('parses errors and Email Settings missing flag', () async {
    final api = _FakeApiMethod()
      ..response = {
        'success': false,
        'errorCode': 'EMAIL_SETTINGS_MISSING',
        'error': 'Email Settings are not configured',
      };
    final service = DocumentSendService(api);
    final result = await service.send(
      type: 'payslip',
      documentId: 'slip1',
      recipientEmail: 'grace@example.com',
      bytes: Uint8List.fromList([1]),
    );
    expect(result.success, isFalse);
    expect(result.emailSettingsMissing, isTrue);
    expect(result.error, 'Email Settings are not configured');
  });

  test('parses duplicate success responses', () async {
    final api = _FakeApiMethod()
      ..response = {
        'success': true,
        'data': {
          'sentTo': 'grace@example.com',
          'duplicate': true,
          'messageId': '<old@test>',
        },
      };
    final result = await DocumentSendService(api).send(
      type: 'payslip',
      documentId: 'slip1',
      recipientEmail: 'grace@example.com',
      bytes: Uint8List.fromList([1]),
    );
    expect(result.success, isTrue);
    expect(result.duplicate, isTrue);
    expect(result.messageId, '<old@test>');
  });

  test('isValidEmail helper', () {
    expect(DocumentSendService.isValidEmail('a@b.co'), isTrue);
    expect(DocumentSendService.isValidEmail('a@b'), isFalse);
    expect(DocumentSendService.isValidEmail(''), isFalse);
    expect(DocumentSendService.isValidEmail('a b@c.co'), isFalse);
  });
}
