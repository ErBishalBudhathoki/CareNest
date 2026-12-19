import 'package:carenest/backend/api_method.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:io';

class InvoiceEmailService {
  final ApiMethod _apiMethod;

  InvoiceEmailService({required ApiMethod apiMethod}) : _apiMethod = apiMethod;

  Future<dynamic> sendInvoiceEmail(
    String pdfPath,
    List<String> invoiceName,
    String endDate,
    String invoiceNumber,
    String email,
    String genKey,
  ) async {
    final apiMethod = _apiMethod;
    // Verify Email Settings (Gmail + app password) are configured before
    // uploading the PDF; the backend delivers through that mailbox.
    final detail = await apiMethod.getEmailDetailToSendEmail(email);
    final detailError = detail['Error']?.toString();
    if (detailError != null && detailError.isNotEmpty) {
      debugPrint('Email Settings check failed: $detailError');
      return detailError == 'No user found'
          ? 'Email Settings are not configured for this organisation.'
          : detailError;
    }

    final File pdfFile = File(pdfPath);
    if (!pdfFile.existsSync()) {
      debugPrint('Invoice PDF not found at $pdfPath');
      return 'Invoice PDF file was not found.';
    }

    final List<int> pdfBytes = await pdfFile.readAsBytes();
    final String pdfBase64 = base64Encode(pdfBytes);

    final cleanNumber = invoiceNumber.trim();
    final safeNumber = cleanNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
    final clientName = invoiceName.isNotEmpty ? invoiceName.first.trim() : '';
    final subject = cleanNumber.isNotEmpty
        ? 'Invoice: $cleanNumber'
        : (clientName.isNotEmpty ? 'Invoice for $clientName' : 'Invoice');
    final fileName = safeNumber.isEmpty
        ? 'invoice.pdf'
        : 'invoice_$safeNumber.pdf';
    final result = await apiMethod.sendInvoiceEmail(
      userEmail: email,
      recipientEmail: email,
      subject: subject,
      pdfBase64: pdfBase64,
      fileName: fileName,
      invoiceText: 'Please find the attached invoice.',
    );

    if (result['Success'] == true) {
      debugPrint('Invoice email sent via backend: ${result['messageId']}');
      return 'Success';
    }

    debugPrint('Invoice email failed: ${result['Error']}');
    return result['Error'] ?? 'Error';
  }
}
