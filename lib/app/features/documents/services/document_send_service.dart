import 'dart:convert';
import 'dart:typed_data';

import 'package:carenest/backend/api_method.dart';
import '../models/document_send_result.dart';

/// Builds the `POST /api/documents/send` payload for a document type and
/// converts the backend response into a [DocumentSendResult].
class DocumentSendService {
  final ApiMethod _apiMethod;

  DocumentSendService(this._apiMethod);

  static final RegExp _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static bool isValidEmail(String value) => _emailRe.hasMatch(value.trim());

  Future<DocumentSendResult> send({
    required String type,
    String? documentId,
    required String recipientEmail,
    String? recipientName,
    String? subject,
    String? message,
    String? fileName,
    Uint8List? bytes,
    String? csvContent,
    Map<String, dynamic>? meta,
    String? intro,
    List<List<String>>? rows,
  }) async {
    final email = recipientEmail.trim();
    if (!isValidEmail(email)) {
      return const DocumentSendResult(
        success: false,
        errorCode: 'INVALID_RECIPIENT',
        error: 'Enter a valid recipient email address.',
      );
    }
    final pdfBase64 = bytes != null && bytes.isNotEmpty
        ? base64Encode(bytes)
        : null;
    final response = await _apiMethod.sendDocument(
      type: type,
      documentId: documentId,
      recipientEmail: email,
      recipientName: recipientName,
      subject: subject,
      message: message?.trim().isNotEmpty == true ? message!.trim() : null,
      fileName: fileName,
      pdfBase64: pdfBase64,
      csvContent: csvContent,
      contentBase64: pdfBase64,
      meta: meta,
      intro: intro,
      rows: rows,
    );
    return DocumentSendResult.fromJson(response);
  }
}
