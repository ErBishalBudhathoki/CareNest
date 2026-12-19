import 'dart:convert';
import 'dart:io';

import 'package:carenest/app/features/invoice/services/invoice_email_service.dart';
import 'package:carenest/app/features/invoice/services/send_invoice_service.dart';
import 'package:carenest/backend/api_method.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';

class _FakeApiMethod extends Mock implements ApiMethod {
  Map<String, dynamic> detailResponse = {
    'emailAddress': 'org.mailbox@gmail.com',
    'recipientEmail': 'admin@example.com',
  };
  Map<String, dynamic> sendResponse = {'Success': true, 'messageId': ''};
  Map<String, dynamic>? lastSendArgs;
  Map<String, dynamic>? lastDocumentArgs;
  int detailCalls = 0;
  int sendCalls = 0;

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
    sendCalls++;
    lastDocumentArgs = {
      'type': type,
      'documentId': documentId,
      'recipientEmail': recipientEmail,
      'subject': subject,
      'fileName': fileName,
      'pdfBase64': pdfBase64,
    };
    return {
      'success': true,
      'data': {
        'sentTo': recipientEmail,
        'fileName': fileName,
        'duplicate': false,
      },
    };
  }

  @override
  Future<Map<String, dynamic>> getEmailDetailToSendEmail(
    String userEmail,
  ) async {
    detailCalls++;
    return detailResponse;
  }

  @override
  Future<Map<String, dynamic>> sendInvoiceEmail({
    required String userEmail,
    required String recipientEmail,
    required String subject,
    required String pdfBase64,
    String fileName = 'invoice.pdf',
    String invoiceText = '',
  }) async {
    sendCalls++;
    lastSendArgs = {
      'userEmail': userEmail,
      'recipientEmail': recipientEmail,
      'subject': subject,
      'pdfBase64': pdfBase64,
      'fileName': fileName,
      'invoiceText': invoiceText,
    };
    return sendResponse;
  }
}

void main() {
  late Directory tempDir;
  late File pdfFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('carenest_invoice_test_');
    pdfFile = File('${tempDir.path}/invoice.pdf');
    await pdfFile.writeAsBytes(utf8.encode('%PDF-1.4 fake invoice'));
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('SendInvoiceService', () {
    test('sends the PDF through the backend with the invoice metadata', () async {
      final api = _FakeApiMethod();
      final service = SendInvoiceService(apiMethod: api);
      final outcome = await service.sendInvoice(
        pdfPath: pdfFile.path,
        recipientEmail: 'admin@example.com',
        userEmail: 'admin@example.com',
        invoiceNumber: 'INV-1001',
        clientName: 'Ada Nguyen',
      );
      expect(outcome.success, isTrue);
      expect(api.detailCalls, 1);
      expect(api.sendCalls, 1);
      expect(api.lastSendArgs, {
        'userEmail': 'admin@example.com',
        'recipientEmail': 'admin@example.com',
        'subject': 'Invoice: INV-1001',
        'pdfBase64': base64Encode(utf8.encode('%PDF-1.4 fake invoice')),
        'fileName': 'invoice_INV-1001.pdf',
        'invoiceText': 'Please find the attached invoice.',
      });
    });

    test('uses the unified document endpoint when the invoice id is known', () async {
      final api = _FakeApiMethod();
      final service = SendInvoiceService(apiMethod: api);
      final outcome = await service.sendInvoice(
        pdfPath: pdfFile.path,
        recipientEmail: 'client@example.com',
        userEmail: 'admin@example.com',
        invoiceNumber: 'INV-1001',
        documentId: 'inv-123',
      );
      expect(outcome.success, isTrue);
      expect(api.lastDocumentArgs?['type'], 'invoice');
      expect(api.lastDocumentArgs?['documentId'], 'inv-123');
      expect(api.lastDocumentArgs?['recipientEmail'], 'client@example.com');
      expect(api.lastDocumentArgs?['fileName'], 'invoice_INV-1001.pdf');
    });

    test('fails fast when Email Settings are not configured', () async {
      final api = _FakeApiMethod()..detailResponse = {'Error': 'No user found'};
      final service = SendInvoiceService(apiMethod: api);
      final outcome = await service.sendInvoice(
        pdfPath: pdfFile.path,
        recipientEmail: 'admin@example.com',
        userEmail: 'admin@example.com',
        invoiceNumber: 'INV-1001',
      );
      expect(outcome.success, isFalse);
      expect(outcome.error, contains('Email Settings'));
      expect(api.sendCalls, 0);
    });

    test('fails clearly when the PDF file is missing or empty', () async {
      final api = _FakeApiMethod();
      final service = SendInvoiceService(apiMethod: api);
      final missing = await service.sendInvoice(
        pdfPath: '${tempDir.path}/nope.pdf',
        recipientEmail: 'admin@example.com',
        userEmail: 'admin@example.com',
      );
      expect(missing.success, isFalse);
      expect(missing.error, contains('not found'));

      final emptyFile = File('${tempDir.path}/empty.pdf');
      await emptyFile.writeAsBytes(const []);
      final empty = await service.sendInvoice(
        pdfPath: emptyFile.path,
        recipientEmail: 'admin@example.com',
        userEmail: 'admin@example.com',
      );
      expect(empty.success, isFalse);
      expect(empty.error, contains('empty'));
      expect(api.sendCalls, 0);
    });

    test('propagates backend send errors', () async {
      final api = _FakeApiMethod()
        ..sendResponse = {'Error': 'Email delivery is unavailable'};
      final service = SendInvoiceService(apiMethod: api);
      final outcome = await service.sendInvoice(
        pdfPath: pdfFile.path,
        recipientEmail: 'admin@example.com',
        userEmail: 'admin@example.com',
      );
      expect(outcome.success, isFalse);
      expect(outcome.error, 'Email delivery is unavailable');
    });
  });

  group('InvoiceEmailService', () {
    test('returns an error message when Email Settings are missing', () async {
      final api = _FakeApiMethod()..detailResponse = {'Error': 'No user found'};
      final service = InvoiceEmailService(apiMethod: api);
      final result = await service.sendInvoiceEmail(
        pdfFile.path,
        ['Ada Nguyen'],
        '2026-12-27',
        'INV-2001',
        'admin@example.com',
        'found',
      );
      expect(result, contains('Email Settings'));
      expect(api.sendCalls, 0);
    });

    test('returns Success on a successful backend send', () async {
      final api = _FakeApiMethod();
      final service = InvoiceEmailService(apiMethod: api);
      final result = await service.sendInvoiceEmail(
        pdfFile.path,
        ['Ada Nguyen'],
        '2026-12-27',
        'INV-2001',
        'admin@example.com',
        'found',
      );
      expect(result, 'Success');
      expect(api.lastSendArgs?['subject'], 'Invoice: INV-2001');
      expect(api.lastSendArgs?['fileName'], 'invoice_INV-2001.pdf');
    });
  });
}
