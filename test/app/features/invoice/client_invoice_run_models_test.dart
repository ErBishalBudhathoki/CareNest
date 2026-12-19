import 'package:carenest/app/features/invoice/models/client_invoice_run_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClientInvoiceRunResult.fromJson', () {
    test('parses summary, invoices, line items and warnings', () {
      final result = ClientInvoiceRunResult.fromJson({
        'success': true,
        'preview': true,
        'period': {'from': '2026-12-14', 'to': '2026-12-20'},
        'registration': {'status': 'unregistered', 'isRegistered': false},
        'summary': {
          'clientsConsidered': 2,
          'clientsWithInvoices': 1,
          'invoicesGenerated': 0,
          'invoicesExisting': 0,
          'invoicesFailed': 0,
          'invoicesPreview': 1,
          'silInvoices': 0,
          'lineItems': 2,
          'subtotal': 660,
          'totalAmount': 660,
          'warnings': 1,
        },
        'invoices': [
          {
            'kind': 'ndis',
            'status': 'preview',
            'clientId': 'c1',
            'clientEmail': 'ada@example.com',
            'clientName': 'Ada Nguyen',
            'subtotal': 660,
            'totalAmount': 660,
            'lineItems': [
              {
                'supportItemNumber': '04_015_0107_1_1',
                'supportItemName': 'Evening',
                'quantity': 2,
                'unitPrice': 90,
                'totalPrice': 180,
                'date': '2026-12-15T11:00:00.000Z',
                'pricingMetadata': {'timeBand': 'Weekday Evening'},
              },
              {
                'supportItemNumber': '04_002_0107_1_1',
                'supportItemName': 'Night',
                'quantity': 6,
                'unitPrice': 80,
                'totalPrice': 480,
                'date': '2026-12-15T13:00:00.000Z',
                'pricingMetadata': {'timeBand': 'Weekday Night'},
              },
            ],
          },
        ],
        'warnings': [
          {
            'code': 'price_capped',
            'message': 'Clamped to cap',
            'clientEmail': 'ada@example.com',
            'supportItemNumber': '04_015_0107_1_1',
            'serviceDate': '2026-12-15',
          },
        ],
      });

      expect(result.success, isTrue);
      expect(result.preview, isTrue);
      expect(result.from, '2026-12-14');
      expect(result.to, '2026-12-20');
      expect(result.isRegistered, isFalse);
      expect(result.registrationStatus, 'unregistered');
      expect(result.summary.invoicesPreview, 1);
      expect(result.summary.totalAmount, 660);
      expect(result.invoices, hasLength(1));
      final invoice = result.invoices.first;
      expect(invoice.displayName, 'Ada Nguyen');
      expect(invoice.kind, 'ndis');
      expect(invoice.lineItems, hasLength(2));
      expect(invoice.lineItems.first.timeBand, 'Weekday Evening');
      expect(invoice.lineItems.first.unitPrice, 90);
      expect(result.warnings, hasLength(1));
      expect(result.warnings.first.code, 'price_capped');
      expect(result.warnings.first.isBlocking, isFalse);
    });

    test('marks blocking warnings and error responses', () {
      final blocked = ClientInvoiceRunWarning.fromJson({
        'code': 'blocked_category',
        'message': 'Blocked',
      });
      expect(blocked.isBlocking, isTrue);

      final failed = ClientInvoiceRunResult.fromJson({
        'success': false,
        'errorCode': 'INVALID_PERIOD',
        'error': 'Invalid period',
      });
      expect(failed.success, isFalse);
      expect(failed.errorCode, 'INVALID_PERIOD');
      expect(failed.error, 'Invalid period');
      expect(failed.invoices, isEmpty);
      expect(failed.isRegistered, isTrue);
    });
  });
}
