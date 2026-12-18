import 'package:carenest/app/features/onboarding/utils/document_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every onboarding document label maps to its canonical backend code', () {
    const expected = {
      'Passport / ID': 'passport',
      'Visa Grant (if applicable)': 'visa',
      'Police Check': 'police_check',
      'Qualifications / Certifications': 'qualifications',
      'WWCC (Working With Children Check)': 'wwcc',
      'NDIS Worker Screening': 'ndis_screening',
      'First Aid Certificate': 'first_aid',
    };
    expected.forEach((label, code) {
      expect(onboardingDocumentTypeCode(label), code, reason: label);
    });
  });

  test('unknown labels fall back to other', () {
    expect(onboardingDocumentTypeCode('Something else'), 'other');
  });

  test('the two stepper document groups are covered', () {
    for (final label in const [
      'Passport / ID',
      'Police Check',
      'Qualifications / Certifications',
      'WWCC (Working With Children Check)',
      'NDIS Worker Screening',
      'First Aid Certificate',
    ]) {
      expect(onboardingDocumentTypeCodes.containsKey(label), isTrue, reason: label);
    }
  });
}
