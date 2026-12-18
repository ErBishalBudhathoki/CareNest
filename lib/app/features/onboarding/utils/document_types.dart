/// Maps the onboarding document labels shown in the UI to the canonical codes
/// the backend stores and validates (`EmployeeDocument.type`).
const Map<String, String> onboardingDocumentTypeCodes = {
  'Passport / ID': 'passport',
  'Visa Grant (if applicable)': 'visa',
  'Police Check': 'police_check',
  'Qualifications / Certifications': 'qualifications',
  'WWCC (Working With Children Check)': 'wwcc',
  'NDIS Worker Screening': 'ndis_screening',
  'First Aid Certificate': 'first_aid',
};

String onboardingDocumentTypeCode(String label) =>
    onboardingDocumentTypeCodes[label] ?? 'other';
