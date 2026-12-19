/// Result of `POST /api/documents/send`.
class DocumentSendResult {
  final bool success;
  final bool duplicate;
  final String sentTo;
  final String recipientName;
  final String recipientType;
  final String subject;
  final String fileName;
  final int sizeBytes;
  final String? messageId;
  final String? errorCode;
  final String? error;
  final String? message;

  const DocumentSendResult({
    required this.success,
    this.duplicate = false,
    this.sentTo = '',
    this.recipientName = '',
    this.recipientType = '',
    this.subject = '',
    this.fileName = '',
    this.sizeBytes = 0,
    this.messageId,
    this.errorCode,
    this.error,
    this.message,
  });

  factory DocumentSendResult.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    return DocumentSendResult(
      success: json['success'] == true,
      duplicate: data['duplicate'] == true,
      sentTo: (data['sentTo'] ?? '').toString(),
      recipientName: (data['recipientName'] ?? '').toString(),
      recipientType: (data['recipientType'] ?? '').toString(),
      subject: (data['subject'] ?? '').toString(),
      fileName: (data['fileName'] ?? '').toString(),
      sizeBytes: (data['sizeBytes'] as num?)?.toInt() ?? 0,
      messageId: data['messageId']?.toString(),
      errorCode: json['errorCode']?.toString(),
      error: (json['error'] ?? json['message'])?.toString(),
      message: json['message']?.toString(),
    );
  }

  bool get emailSettingsMissing => errorCode == 'EMAIL_SETTINGS_MISSING';
}

/// A suggested recipient shown as a chip in the send sheet.
class DocumentRecipientSuggestion {
  final String label;
  final String email;

  const DocumentRecipientSuggestion({required this.label, required this.email});
}
