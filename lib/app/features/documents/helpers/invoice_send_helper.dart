import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/app/core/providers/app_providers.dart'
    as app_providers;
import 'package:carenest/app/features/invoice/models/invoice_list_model.dart';
import 'package:carenest/app/features/invoice/services/invoice_share_service.dart';
import 'package:carenest/app/features/invoice/viewmodels/invoice_list_viewmodel.dart';
import 'package:carenest/app/features/documents/models/document_send_result.dart';
import 'package:carenest/app/features/documents/services/document_send_service.dart';
import 'package:carenest/app/features/documents/widgets/send_document_sheet.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Emails an invoice PDF through the organisation's Gmail mailbox using the
/// shared Send Document sheet (recipient default: plan manager → client).
Future<DocumentSendResult?> sendInvoiceDocument(
  BuildContext context,
  WidgetRef ref, {
  required InvoiceListModel invoice,
  required String organizationId,
  String? planManagerEmail,
  String? adminEmail,
  VoidCallback? onSent,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final api = ref.read(app_providers.apiMethodProvider);
  final shareService = InvoiceShareService(
    ref.read(invoiceManagementServiceProvider),
    apiMethod: api,
  );

  final pdfResult = await shareService.generatePdfForViewing(
    invoice,
    organizationId,
  );
  if (pdfResult['success'] != true || pdfResult['pdfPath'] == null) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          pdfResult['message']?.toString() ??
              'Invoice PDF is not available for this invoice.',
        ),
        backgroundColor: TerminalTheme.errorFor(context),
      ),
    );
    return null;
  }
  final file = File(pdfResult['pdfPath'].toString());
  if (!await file.exists()) {
    messenger.showSnackBar(
      SnackBar(
        content: Text('Invoice PDF file was not found on this device.'),
        backgroundColor: TerminalTheme.errorFor(context),
      ),
    );
    return null;
  }
  final bytes = await file.readAsBytes();
  if (bytes.isEmpty) {
    messenger.showSnackBar(
      SnackBar(
        content: Text('Invoice PDF file is empty.'),
        backgroundColor: TerminalTheme.errorFor(context),
      ),
    );
    return null;
  }
  if (!context.mounted) return null;

  final clientEmail = invoice.clientEmail.trim();
  final pmEmail = (planManagerEmail ?? '').trim();
  final defaultRecipient = pmEmail.isNotEmpty ? pmEmail : clientEmail;
  final suggestions = <DocumentRecipientSuggestion>[
    if (clientEmail.isNotEmpty)
      DocumentRecipientSuggestion(label: 'Client', email: clientEmail),
    if (pmEmail.isNotEmpty &&
        pmEmail.toLowerCase() != clientEmail.toLowerCase())
      DocumentRecipientSuggestion(label: 'Plan manager', email: pmEmail),
  ];

  final currency = NumberFormat.currency(locale: 'en_AU', symbol: r'$');
  final dueLabel = DateFormat('dd MMM yyyy').format(invoice.dueDate);
  final fileName = 'invoice_${invoice.invoiceNumber}.pdf';
  final resolvedAdminEmail = (adminEmail ?? '').trim().isNotEmpty
      ? adminEmail!.trim()
      : (ref.read(app_providers.userEmailProvider) ?? '');

  final result = await showSendDocumentSheet(
    context,
    documentTitle: 'Invoice ${invoice.invoiceNumber}',
    contextSummary:
        '${invoice.clientName} · ${currency.format(invoice.totalAmount)} · due $dueLabel',
    attachmentName: fileName,
    attachmentSizeBytes: bytes.length,
    defaultRecipient: defaultRecipient,
    suggestions: suggestions,
    adminEmail: resolvedAdminEmail,
    onSend: (recipient, note) => DocumentSendService(api).send(
      type: 'invoice',
      documentId: invoice.id,
      recipientEmail: recipient,
      message: note,
      bytes: bytes,
      fileName: fileName,
    ),
    onSent: onSent,
  );

  if (result != null && result.success) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.duplicate
              ? 'Already sent to ${result.sentTo}'
              : 'Invoice sent to ${result.sentTo}',
        ),
        backgroundColor: TerminalTheme.successFor(context),
      ),
    );
  }
  return result;
}
