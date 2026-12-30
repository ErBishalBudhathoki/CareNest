import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/admin/utils/email_settings_navigation.dart';
import '../models/document_send_result.dart';
import '../services/document_send_service.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// Bottom sheet for emailing a document (invoice, payslip, CSV, timesheet…)
/// through the organisation's Gmail mailbox.
///
/// The recipient is pre-filled with the document's correct default (client,
/// plan manager, employee or admin). The sheet handles validation, busy state,
/// success/duplicate/error states, retry, and a shortcut to Email Settings when
/// the mailbox is not configured.
class SendDocumentSheet extends ConsumerStatefulWidget {
  final String documentTitle;
  final String contextSummary;
  final String attachmentName;
  final int attachmentSizeBytes;
  final String? defaultRecipient;
  final List<DocumentRecipientSuggestion> suggestions;
  final String adminEmail;
  final String? organizationName;
  final String sendLabel;
  final Future<DocumentSendResult> Function(String recipientEmail, String note)
  onSend;
  final VoidCallback? onSent;

  const SendDocumentSheet({
    super.key,
    required this.documentTitle,
    required this.contextSummary,
    required this.attachmentName,
    required this.attachmentSizeBytes,
    required this.onSend,
    required this.adminEmail,
    this.defaultRecipient,
    this.suggestions = const [],
    this.organizationName,
    this.sendLabel = 'SEND',
    this.onSent,
  });

  @override
  ConsumerState<SendDocumentSheet> createState() => _SendDocumentSheetState();
}

class _SendDocumentSheetState extends ConsumerState<SendDocumentSheet> {
  late final TextEditingController _recipientController;
  final TextEditingController _noteController = TextEditingController();
  bool _sending = false;
  String? _validationError;
  DocumentSendResult? _result;

  @override
  void initState() {
    super.initState();
    _recipientController = TextEditingController(
      text: (widget.defaultRecipient ?? '').trim(),
    );
  }

  @override
  void dispose() {
    _recipientController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _send() async {
    if (_sending) return;
    final recipient = _recipientController.text.trim();
    if (!DocumentSendService.isValidEmail(recipient)) {
      setState(() {
        _validationError = recipient.isEmpty
            ? 'Enter the recipient email address'
            : 'Enter a valid email address';
      });
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      _validationError = null;
      _sending = true;
      _result = null;
    });
    DocumentSendResult result;
    try {
      result = await widget.onSend(recipient, _noteController.text.trim());
    } catch (e) {
      result = DocumentSendResult(
        success: false,
        errorCode: 'SEND_FAILED',
        error: 'Could not send the document: $e',
      );
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _result = result;
    });
    if (result.success) {
      widget.onSent?.call();
    }
  }

  Future<void> _openEmailSettings() async {
    Navigator.of(context).pop(_result);
    await openEmailSettingsFlow(
      context,
      email: widget.adminEmail,
      organizationName: widget.organizationName,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final result = _result;
    final sizeLabel = _formatSize(widget.attachmentSizeBytes);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: BauhausDesign.space4,
          right: BauhausDesign.space4,
          top: BauhausDesign.space4,
          bottom:
              BauhausDesign.space4 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border.all(color: colorScheme.outline, width: 2),
            boxShadow: const [],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(BauhausDesign.space5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'SEND DOCUMENT',
                        style: TerminalTheme.display(
                          size: 20,
                          weight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _sending
                          ? null
                          : () => Navigator.of(context).pop(_result),
                      icon: Icon(
                        Icons.close_rounded,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BauhausDesign.space3),
                _buildDocumentCard(context, sizeLabel),
                const SizedBox(height: BauhausDesign.space4),
                if (result != null && result.success)
                  _buildSuccessState(context, result)
                else ...[
                  Text('RECIPIENT EMAIL', style: _labelStyle(colorScheme)),
                  const SizedBox(height: BauhausDesign.space2),
                  TextField(
                    key: const Key('send-document-recipient'),
                    controller: _recipientController,
                    enabled: !_sending,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (_validationError != null) {
                        setState(() => _validationError = null);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: 'name@example.com',
                      errorText: _validationError,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  if (widget.suggestions.isNotEmpty) ...[
                    const SizedBox(height: BauhausDesign.space2),
                    Wrap(
                      spacing: BauhausDesign.space2,
                      runSpacing: BauhausDesign.space2,
                      children: [
                        for (final suggestion in widget.suggestions)
                          _suggestionChip(context, suggestion),
                      ],
                    ),
                  ],
                  const SizedBox(height: BauhausDesign.space4),
                  Text('MESSAGE (OPTIONAL)', style: _labelStyle(colorScheme)),
                  const SizedBox(height: BauhausDesign.space2),
                  TextField(
                    key: const Key('send-document-note'),
                    controller: _noteController,
                    enabled: !_sending,
                    maxLines: 3,
                    maxLength: 1000,
                    decoration: const InputDecoration(
                      hintText: 'Add a short note for the recipient',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  if (result != null && !result.success) ...[
                    const SizedBox(height: BauhausDesign.space2),
                    _buildErrorState(context, result),
                    const SizedBox(height: BauhausDesign.space3),
                  ],
                  const SizedBox(height: BauhausDesign.space2),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      key: const Key('send-document-submit'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: TerminalTheme.infoFor(context),
                        foregroundColor: BauhausDesign.readableOnColor(
                          TerminalTheme.infoFor(context),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            BauhausDesign.radiusSm,
                          ),
                          side: BorderSide(
                            color: colorScheme.outline,
                            width: 2,
                          ),
                        ),
                        elevation: 0,
                      ),
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: BauhausDesign.readableOnColor(
                                  TerminalTheme.infoFor(context),
                                ),
                              ),
                            )
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(
                        _sending
                            ? 'SENDING...'
                            : (result != null && !result.success
                                  ? 'RETRY SEND'
                                  : widget.sendLabel),
                        style: TerminalTheme.display(
                          size: 16,
                          weight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  TextStyle? _labelStyle(ColorScheme colorScheme) => TerminalTheme.display(
    size: 11,
    weight: FontWeight.w800,
    letterSpacing: 0.6,
    color: colorScheme.onSurface,
  );

  Widget _buildDocumentCard(BuildContext context, String sizeLabel) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        border: Border.all(color: colorScheme.outline, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.attach_file_rounded,
            color: colorScheme.onSurface,
            size: 20,
          ),
          const SizedBox(width: BauhausDesign.space2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.documentTitle,
                  style: TerminalTheme.display(
                    size: 13,
                    weight: FontWeight.w800,
                    color: colorScheme.onSurface,
                  ),
                ),
                if (widget.contextSummary.trim().isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    widget.contextSummary,
                    style: TerminalTheme.display(
                      size: 11,
                      weight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 5),
                Text(
                  sizeLabel.isEmpty
                      ? widget.attachmentName
                      : '${widget.attachmentName} · $sizeLabel',
                  style: TerminalTheme.display(
                    size: 10,
                    weight: FontWeight.w700,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _suggestionChip(
    BuildContext context,
    DocumentRecipientSuggestion suggestion,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: _sending
          ? null
          : () => setState(() {
              _recipientController.text = suggestion.email;
              _validationError = null;
            }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          border: Border.all(color: colorScheme.outline, width: 1.5),
        ),
        child: Text(
          '${suggestion.label}: ${suggestion.email}',
          style: TerminalTheme.display(
            size: 10,
            weight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessState(BuildContext context, DocumentSendResult result) {
    final colorScheme = Theme.of(context).colorScheme;
    final duplicate = result.duplicate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(BauhausDesign.space4),
          decoration: BoxDecoration(
            color: duplicate
                ? TerminalTheme.warningFor(context).withValues(alpha: 0.15)
                : TerminalTheme.successFor(context).withValues(alpha: 0.15),
            border: Border.all(
              color: duplicate
                  ? TerminalTheme.warningFor(context)
                  : TerminalTheme.successFor(context),
              width: 1.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                duplicate
                    ? Icons.info_outline_rounded
                    : Icons.check_circle_rounded,
                color: duplicate
                    ? TerminalTheme.warningFor(context)
                    : TerminalTheme.successFor(context),
                size: 22,
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      duplicate ? 'ALREADY SENT' : 'SENT',
                      style: TerminalTheme.display(
                        size: 12,
                        weight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      duplicate
                          ? 'This exact document was already emailed to ${result.sentTo}. It was not sent again.'
                          : 'Emailed to ${result.sentTo}.',
                      style: TerminalTheme.display(
                        size: 11,
                        weight: FontWeight.w600,
                        color: colorScheme.onSurface,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: BauhausDesign.space4),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton(
            key: const Key('send-document-done'),
            style: OutlinedButton.styleFrom(
              foregroundColor: colorScheme.onSurface,
              side: BorderSide(color: colorScheme.outline, width: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
              ),
            ),
            onPressed: () => Navigator.of(context).pop(result),
            child: const Text('DONE'),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context, DocumentSendResult result) {
    final colorScheme = Theme.of(context).colorScheme;
    final message = (result.error ?? 'The document could not be sent.').trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: TerminalTheme.errorFor(context).withValues(alpha: 0.1),
        border: Border.all(color: TerminalTheme.errorFor(context), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: TerminalTheme.errorFor(context),
                size: 20,
              ),
              const SizedBox(width: BauhausDesign.space2),
              Expanded(
                child: Text(
                  message,
                  style: TerminalTheme.display(
                    size: 11,
                    weight: FontWeight.w700,
                    color: colorScheme.onSurface,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          if (result.emailSettingsMissing) ...[
            const SizedBox(height: BauhausDesign.space3),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                key: const Key('send-document-open-settings'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: TerminalTheme.primaryFor(context),
                  foregroundColor: colorScheme.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BauhausDesign.radiusSm),
                    side: BorderSide(color: colorScheme.outline, width: 2),
                  ),
                ),
                onPressed: _openEmailSettings,
                icon: const Icon(Icons.settings_outlined, size: 18),
                label: const Text(
                  'OPEN EMAIL SETTINGS',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Shows the send sheet and returns the final [DocumentSendResult] (or null
/// when dismissed without a successful send).
Future<DocumentSendResult?> showSendDocumentSheet(
  BuildContext context, {
  required String documentTitle,
  required String contextSummary,
  required String attachmentName,
  required int attachmentSizeBytes,
  required String adminEmail,
  required Future<DocumentSendResult> Function(
    String recipientEmail,
    String note,
  )
  onSend,
  String? defaultRecipient,
  List<DocumentRecipientSuggestion> suggestions = const [],
  String? organizationName,
  String sendLabel = 'SEND',
  VoidCallback? onSent,
}) {
  return showModalBottomSheet<DocumentSendResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => SendDocumentSheet(
      documentTitle: documentTitle,
      contextSummary: contextSummary,
      attachmentName: attachmentName,
      attachmentSizeBytes: attachmentSizeBytes,
      defaultRecipient: defaultRecipient,
      suggestions: suggestions,
      adminEmail: adminEmail,
      organizationName: organizationName,
      sendLabel: sendLabel,
      onSend: onSend,
      onSent: onSent,
    ),
  );
}
