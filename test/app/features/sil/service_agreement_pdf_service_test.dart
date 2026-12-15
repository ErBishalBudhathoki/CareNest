import 'dart:io';

import 'package:carenest/app/features/sil/models/sil_models.dart';
import 'package:carenest/app/features/sil/services/service_agreement_pdf_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _TempPathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _TempPathProvider(this.dir);
  final Directory dir;

  @override
  Future<String?> getApplicationDocumentsPath() async => dir.path;
}

SILServiceAgreement agreement() => SILServiceAgreement.fromJson({
  '_id': 'sa1',
  'organizationId': 'org1',
  'clientId': 'client1',
  'agreementNumber': 'SA/2026 001',
  'status': 'pending_signature',
  'effectiveFrom': '2026-01-05T00:00:00.000Z',
  'effectiveTo': '2026-12-31T00:00:00.000Z',
  'custom': {
    'source': 'built',
    'sections': [
      {
        'key': 'public_holidays',
        'title': 'Public holidays',
        'body':
            'A service scheduled on a public holiday is not cancelled, removed or replaced.',
      },
    ],
    'history': [
      {
        'at': '2026-01-01T00:00:00.000Z',
        'by': 'admin@org.com',
        'action': 'created',
        'note': 'Created.',
      },
    ],
    'calculation': {
      'state': 'NSW',
      'period': {'from': '2026-01-05', 'to': '2026-01-11'},
      'holidays': ['2026-01-07'],
      'lines': [
        {
          'supportNumber': '01_801_0138_1_1',
          'shiftType': 'day',
          'days': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
          'hoursPerWeek': 10,
          'unitPrice': 73.58,
          'phSupportNumber': '01_806_0138_1_1',
          'phUnitPrice': 163.46,
          'phOccurrences': 1,
          'periodAmount': 915.56,
        },
      ],
      'phOccurrences': [
        {
          'date': '2026-01-07',
          'supportNumber': '01_801_0138_1_1',
          'phSupportNumber': '01_806_0138_1_1',
          'phUnitPrice': 163.46,
          'hours': 2,
        },
      ],
      'totals': {
        'weeklyHours': 10,
        'weeklyAmount': 735.8,
        'periodDays': 7,
        'periodWeeks': 1,
        'periodWeeksExact': 1,
        'years': 0.0192,
        'periodAmount': 915.56,
        'annualisedAmount': 47609.12,
        'baselineAnnualisedAmount': 38261.6,
        'gstAmount': 0,
        'gstFree': true,
        'phOccurrences': 1,
        'boardAndLodgingWeekly': 200,
        'boardAndLodgingPeriod': 200,
      },
    },
  },
});

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('agreement_pdf_test');
    PathProviderPlatform.instance = _TempPathProvider(tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('generates a non-empty PDF artefact for a custom agreement', () async {
    final file = await ServiceAgreementPdfService().generateAgreementPdf(
      agreement: agreement(),
      clientName: 'Nadia Nguyen',
      providerName: 'CareNest SIL',
    );

    expect(await file.exists(), isTrue);
    expect(file.path.endsWith('ServiceAgreement_SA_2026_001.pdf'), isTrue);
    final bytes = await file.readAsBytes();
    expect(bytes.length, greaterThan(1000));
    // PDF magic header.
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
  });

  test(
    'generates a PDF for an agreement with no calculation snapshot',
    () async {
      final bare = SILServiceAgreement.fromJson({
        '_id': 'sa2',
        'organizationId': 'org1',
        'clientId': 'client1',
        'agreementNumber': 'SA-BARE',
        'status': 'draft',
        'effectiveFrom': '2026-01-05T00:00:00.000Z',
      });
      final file = await ServiceAgreementPdfService().generateAgreementPdf(
        agreement: bare,
        clientName: 'Nadia Nguyen',
      );
      expect(await file.exists(), isTrue);
      expect(await file.length(), greaterThan(500));
    },
  );
}
