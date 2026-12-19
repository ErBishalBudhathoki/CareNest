import 'dart:convert';
import 'dart:io';

import 'package:carenest/backend/api_method.dart';
import 'package:flutter/foundation.dart';

/// Result of an invoice email send attempt.
class SendInvoiceOutcome {
  final bool success;
  final String? error;

  const SendInvoiceOutcome.success() : success = true, error = null;
  const SendInvoiceOutcome.failure(this.error) : success = false;
}

/// Sends a generated invoice PDF through the backend email endpoint, which
/// delivers via the organisation's Gmail mailbox (Email Settings).
class SendInvoiceService {
  final ApiMethod _apiMethod;

  SendInvoiceService({required ApiMethod apiMethod}) : _apiMethod = apiMethod;

  Future<SendInvoiceOutcome> sendInvoice({
    required String pdfPath,
    required String recipientEmail,
    required String userEmail,
    String invoiceNumber = '',
    String clientName = '',
    String? documentId,
  }) async {
    try {
      if (pdfPath.trim().isEmpty) {
        return const SendInvoiceOutcome.failure('Invoice PDF path is empty.');
      }
      final file = File(pdfPath);
      if (!file.existsSync()) {
        return const SendInvoiceOutcome.failure(
          'Invoice PDF file was not found. Generate the invoice again.',
        );
      }
      final to = recipientEmail.trim().isNotEmpty
          ? recipientEmail.trim()
          : userEmail.trim();
      if (to.isEmpty) {
        return const SendInvoiceOutcome.failure(
          'No recipient email address is available.',
        );
      }

      // Fail fast with a clear message when Email Settings are missing,
      // instead of letting the backend reject the send.
      final detail = await _apiMethod.getEmailDetailToSendEmail(userEmail);
      final detailError = detail['Error']?.toString();
      if (detailError != null && detailError.isNotEmpty) {
        return SendInvoiceOutcome.failure(
          detailError == 'No user found'
              ? 'Email Settings are not configured for this organisation.'
              : detailError,
        );
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        return const SendInvoiceOutcome.failure('Invoice PDF file is empty.');
      }

      final safeNumber = invoiceNumber.trim().replaceAll(
        RegExp(r'[^A-Za-z0-9_-]+'),
        '_',
      );
      final fileName = safeNumber.isEmpty
          ? 'invoice.pdf'
          : 'invoice_$safeNumber.pdf';
      final subject = invoiceNumber.trim().isNotEmpty
          ? 'Invoice: ${invoiceNumber.trim()}'
          : (clientName.trim().isNotEmpty
                ? 'Invoice for ${clientName.trim()}'
                : 'Invoice');

      final docId = (documentId ?? '').trim();
      if (docId.isNotEmpty) {
        final result = await _apiMethod.sendDocument(
          type: 'invoice',
          documentId: docId,
          recipientEmail: to,
          subject: subject,
          pdfBase64: base64Encode(bytes),
          fileName: fileName,
        );
        if (result['success'] == true) {
          return const SendInvoiceOutcome.success();
        }
        return SendInvoiceOutcome.failure(
          result['error']?.toString() ??
              result['message']?.toString() ??
              'Failed to send invoice email.',
        );
      }
      final result = await _apiMethod.sendInvoiceEmail(
        userEmail: userEmail,
        recipientEmail: to,
        subject: subject,
        pdfBase64: base64Encode(bytes),
        fileName: fileName,
        invoiceText: 'Please find the attached invoice.',
      );
      if (result['Success'] == true) {
        return const SendInvoiceOutcome.success();
      }
      return SendInvoiceOutcome.failure(
        result['Error']?.toString() ?? 'Failed to send invoice email.',
      );
    } catch (e) {
      debugPrint('SendInvoiceService error: $e');
      return SendInvoiceOutcome.failure('Failed to send invoice email: $e');
    }
  }
}
