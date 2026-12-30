import 'dart:io';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/employee_document.dart';
import '../providers/onboarding_providers.dart';
import '../utils/document_types.dart';

class DocumentUploadView extends ConsumerStatefulWidget {
  const DocumentUploadView({
    super.key,
    required this.title,
    required this.description,
    required this.documentTypes,
    required this.onComplete,
    this.optionalDocumentTypes = const <String>{},
    this.buttonText = 'Continue',
  });

  final String title;
  final String description;
  final List<String> documentTypes;
  final Set<String> optionalDocumentTypes;
  final String buttonText;
  final VoidCallback onComplete;

  @override
  ConsumerState<DocumentUploadView> createState() => _DocumentUploadViewState();
}

class _DocumentUploadViewState extends ConsumerState<DocumentUploadView> {
  static const _monthNames = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  TerminalThemeContext get t => TerminalTheme.forContext(context);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(onboardingViewModelProvider);
    final documents = state.documents;

    final requiredDocs = widget.documentTypes
        .where((doc) => !widget.optionalDocumentTypes.contains(doc))
        .toList();
    final uploadedCodes = documents
        .where((doc) => doc.id != null && doc.id!.isNotEmpty)
        .map((doc) => doc.type)
        .toSet();
    final uploadedRequiredCount = requiredDocs
        .where((doc) => uploadedCodes.contains(onboardingDocumentTypeCode(doc)))
        .length;
    final pendingRequiredCount = requiredDocs.length - uploadedRequiredCount;
    final progress = requiredDocs.isEmpty
        ? 1.0
        : uploadedRequiredCount / requiredDocs.length;
    final percent = (progress * 100).round();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTelemetryStrip(
            requiredCount: requiredDocs.length,
            uploadedCount: uploadedRequiredCount,
            pendingCount: pendingRequiredCount,
            progress: progress,
            percent: percent,
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < widget.documentTypes.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _buildDocumentCard(
              context,
              l10n: l10n,
              docType: widget.documentTypes[i],
              uploadedDoc: _findUploadedDocument(
                documents,
                widget.documentTypes[i],
              ),
              isOptional: widget.optionalDocumentTypes.contains(
                widget.documentTypes[i],
              ),
              isBusy: state.isLoading,
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: t.line, width: 2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TerminalActionButton(
                  label: widget.buttonText,
                  icon: Icons.arrow_forward,
                  height: 48,
                  isLoading: state.isLoading,
                  background: t.lime,
                  foreground: terminalInkOn(t.lime),
                  onPressed: () =>
                      _handleContinue(l10n, documents, requiredDocs),
                ),
                const SizedBox(height: 10),
                TerminalActionButton(
                  label: l10n.skipForNow,
                  outlined: true,
                  height: 44,
                  borderColor: t.line,
                  foreground: t.muted,
                  onPressed: state.isLoading ? null : widget.onComplete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryStrip({
    required int requiredCount,
    required int uploadedCount,
    required int pendingCount,
    required double progress,
    required int percent,
  }) {
    final complete = pendingCount == 0;
    final meterColor = complete ? t.lime : t.orange;

    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title.toUpperCase(),
            style: t.display(
              size: 15,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.description,
            style: t.mono(
              size: 10.5,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'REQUIRED $requiredCount • UPLOADED $uploadedCount • PENDING $pendingCount',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t
                      .mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.text,
                        letterSpacing: 0.5,
                      )
                      .copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent%',
                style: t
                    .mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: meterColor,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (requiredCount > 0 && requiredCount <= 6)
            Row(
              children: [
                for (var i = 0; i < requiredCount; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: i < uploadedCount ? t.lime : t.card,
                        border: Border.all(
                          color: i < uploadedCount ? t.lime : t.line,
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            )
          else
            TerminalProgressBar(value: progress, color: meterColor, height: 8),
        ],
      ),
    );
  }

  Widget _buildDocumentCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required String docType,
    required EmployeeDocument? uploadedDoc,
    required bool isOptional,
    required bool isBusy,
  }) {
    final isUploaded =
        uploadedDoc != null &&
        uploadedDoc.id != null &&
        uploadedDoc.id!.isNotEmpty;
    final docStatus = uploadedDoc?.status.toLowerCase() ?? '';
    final docCode = onboardingDocumentTypeCode(docType);

    final Color stripeColor;
    final String badgeLabel;
    final Color badgeColor;

    if (isUploaded && docStatus == 'rejected') {
      stripeColor = t.error;
      badgeLabel = 'REJECTED';
      badgeColor = t.error;
    } else if (isUploaded && docStatus == 'verified') {
      stripeColor = t.lime;
      badgeLabel = 'VERIFIED';
      badgeColor = t.lime;
    } else if (isUploaded) {
      stripeColor = t.lime;
      badgeLabel = l10n.uploaded.toUpperCase();
      badgeColor = t.lime;
    } else if (isOptional) {
      stripeColor = t.cobalt;
      badgeLabel = 'OPTIONAL';
      badgeColor = t.cobalt;
    } else {
      stripeColor = t.orange;
      badgeLabel = 'REQUIRED';
      badgeColor = t.orange;
    }

    final expiryLine = isUploaded
        ? (uploadedDoc.expiryDate != null
              ? 'EXP: ${_formatDate(uploadedDoc.expiryDate!)}'
              : 'EXP: NOT SET')
        : (isOptional ? 'EXP: -- --- ----' : 'EXP: NOT UPLOADED');

    final footerMeta = isUploaded
        ? _uploadedMetaLine(uploadedDoc, docStatus)
        : _helperHintForCode(docCode, l10n);

    final rejectionReason = uploadedDoc?.rejectionReason?.trim();

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: stripeColor,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isUploaded || isBusy ? null : () => _pickAndUpload(docType),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isOptional
                                ? l10n.optionalDocumentSuffix(docType)
                                : docType,
                            style: t.display(
                              size: 14,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            expiryLine,
                            style: t
                                .mono(
                                  size: 10.5,
                                  weight: FontWeight.w600,
                                  color: t.muted,
                                  letterSpacing: 0.4,
                                )
                                .copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TerminalStatusChip(
                      label: badgeLabel,
                      color: badgeColor,
                      fontSize: 9.5,
                    ),
                  ],
                ),
                if (isUploaded &&
                    rejectionReason != null &&
                    rejectionReason.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  TerminalNoticeBanner(
                    message: rejectionReason,
                    isError: true,
                    label: 'REASON',
                  ),
                ],
                const SizedBox(height: 10),
                Divider(color: t.line, height: 1, thickness: 1),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        footerMeta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w600,
                          color: t.muted,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isUploaded) ...[
                      if (uploadedDoc.fileUrl.trim().isNotEmpty) ...[
                        _buildSquareIconAction(
                          icon: Icons.visibility_outlined,
                          tooltip: 'Preview',
                          color: t.text,
                          borderColor: t.line,
                          onTap: isBusy
                              ? null
                              : () => _showDocumentPreview(
                                  context,
                                  docType,
                                  uploadedDoc,
                                ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      _buildSquareIconAction(
                        icon: Icons.delete_outline,
                        tooltip: l10n.deleteButton,
                        color: t.error,
                        borderColor: t.error.withValues(alpha: 0.7),
                        onTap: isBusy
                            ? null
                            : () => _handleDelete(docType, uploadedDoc),
                      ),
                      const SizedBox(width: 6),
                      TerminalActionButton(
                        label: 'REPLACE',
                        expand: false,
                        outlined: true,
                        height: 32,
                        borderColor: t.line,
                        foreground: t.text,
                        onPressed: isBusy
                            ? null
                            : () => _pickAndUpload(docType),
                      ),
                    ] else
                      TerminalActionButton(
                        label: 'UPLOAD',
                        expand: false,
                        outlined: isOptional,
                        height: 32,
                        background: isOptional ? null : t.lime,
                        borderColor: isOptional ? t.line : t.lime,
                        foreground: isOptional ? t.text : terminalInkOn(t.lime),
                        onPressed: isBusy
                            ? null
                            : () => _pickAndUpload(docType),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSquareIconAction({
    required IconData icon,
    required String tooltip,
    required Color color,
    required Color borderColor,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: t.panel,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: borderColor, width: 1.5),
            ),
            child: Icon(icon, size: 16, color: onTap == null ? t.muted : color),
          ),
        ),
      ),
    );
  }

  EmployeeDocument? _findUploadedDocument(
    List<EmployeeDocument> documents,
    String docType,
  ) {
    final code = onboardingDocumentTypeCode(docType);
    for (final doc in documents) {
      if (doc.type == code && doc.id != null && doc.id!.isNotEmpty) {
        return doc;
      }
    }
    return null;
  }

  void _handleContinue(
    AppLocalizations l10n,
    List<EmployeeDocument> documents,
    List<String> requiredDocs,
  ) {
    final uploadedTypes = documents
        .where((d) => d.id != null && d.id!.isNotEmpty)
        .map((d) => d.type)
        .toSet();
    final missingDocs = requiredDocs
        .where(
          (doc) => !uploadedTypes.contains(onboardingDocumentTypeCode(doc)),
        )
        .toList();

    if (missingDocs.isNotEmpty) {
      _showSnack(
        l10n.missingRequiredDocuments(missingDocs.join('\n- ')),
        isError: true,
        duration: const Duration(seconds: 4),
      );
      return;
    }

    widget.onComplete();
  }

  Future<void> _handleDelete(
    String docType,
    EmployeeDocument uploadedDoc,
  ) async {
    if (uploadedDoc.id == null || uploadedDoc.id!.isEmpty) return;

    final confirmed = await _confirmDelete(context, docType);
    if (!confirmed || !mounted) return;

    try {
      await ref
          .read(onboardingViewModelProvider.notifier)
          .deleteDocument(uploadedDoc.id!);
    } catch (e) {
      debugPrint('DocumentUploadView: delete failed for $docType: $e');
      if (mounted) {
        _showSnack(AppLocalizations.of(context)!.deleteFailed, isError: true);
      }
    }
  }

  Future<void> _pickAndUpload(String docType) async {
    final result = await FilePicker.pickFiles();
    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);

      try {
        await ref
            .read(onboardingViewModelProvider.notifier)
            .uploadDocument(file, docType);
      } catch (e) {
        debugPrint('DocumentUploadView: upload failed for $docType: $e');
        if (mounted) {
          _showSnack(AppLocalizations.of(context)!.uploadFailed, isError: true);
        }
      }
    }
  }

  Future<bool> _confirmDelete(BuildContext context, String docType) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.danger,
        icon: Icons.delete_outline,
        title: Text(l10n.documentDeleteConfirmTitle.toUpperCase()),
        content: Text(
          l10n.documentDeleteConfirmBody(docType),
          style: t.mono(
            size: 12,
            weight: FontWeight.w500,
            color: t.text,
            height: 1.45,
          ),
        ),
        actions: [
          TerminalActionButton(
            label: l10n.cancelButton,
            outlined: true,
            expand: false,
            height: 40,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          TerminalActionButton(
            label: l10n.deleteButton,
            expand: false,
            height: 40,
            background: t.error,
            foreground: terminalInkOn(t.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _showDocumentPreview(
    BuildContext context,
    String docType,
    EmployeeDocument doc,
  ) async {
    final statusKey = doc.status.toLowerCase();
    final statusColor = statusKey == 'rejected'
        ? t.error
        : (statusKey == 'verified' ? t.lime : t.cobalt);
    final ext = _extractExtension(doc.fileUrl);
    final uri = Uri.tryParse(doc.fileUrl.trim());
    final canOpenExternal =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.description_outlined,
        title: Text(docType.toUpperCase()),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                TerminalStatusChip(
                  label: doc.status.toUpperCase(),
                  color: statusColor,
                  fontSize: 9.5,
                ),
                if (ext != null) ...[
                  const SizedBox(width: 8),
                  TerminalStatusChip(label: ext, color: t.muted, fontSize: 9.5),
                ],
              ],
            ),
            const SizedBox(height: 12),
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  _buildPreviewRow('FILE FORMAT', ext ?? 'DOCUMENT'),
                  Divider(color: t.line, height: 1, thickness: 1),
                  _buildPreviewRow(
                    'DOCUMENT NO',
                    doc.documentNumber?.trim().isNotEmpty == true
                        ? doc.documentNumber!.trim()
                        : '—',
                  ),
                  Divider(color: t.line, height: 1, thickness: 1),
                  _buildPreviewRow(
                    'EXPIRY DATE',
                    doc.expiryDate != null
                        ? _formatDate(doc.expiryDate!)
                        : 'NOT SET',
                  ),
                  Divider(color: t.line, height: 1, thickness: 1),
                  _buildPreviewRow(
                    'UPLOADED',
                    doc.uploadedAt != null ? _formatDate(doc.uploadedAt!) : '—',
                  ),
                ],
              ),
            ),
            if (doc.rejectionReason?.trim().isNotEmpty == true) ...[
              const SizedBox(height: 10),
              TerminalNoticeBanner(
                message: doc.rejectionReason!.trim(),
                isError: true,
                label: 'REASON',
              ),
            ],
          ],
        ),
        actions: [
          TerminalActionButton(
            label: 'CLOSE',
            outlined: true,
            expand: false,
            height: 40,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          if (canOpenExternal)
            TerminalActionButton(
              label: 'OPEN FILE',
              icon: Icons.open_in_new,
              expand: false,
              height: 40,
              background: t.lime,
              foreground: terminalInkOn(t.lime),
              onPressed: () async {
                final opened = await launchUrl(
                  uri,
                  mode: LaunchMode.externalApplication,
                );
                if (!opened && mounted) {
                  _showSnack('Unable to open document preview.', isError: true);
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _buildPreviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(
            label,
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: t
                  .mono(size: 11, weight: FontWeight.w700, color: t.text)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnack(
    String message, {
    bool isError = false,
    Duration duration = const Duration(seconds: 3),
  }) {
    final bg = isError ? t.error : t.lime;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: t.mono(
            size: 11.5,
            weight: FontWeight.w700,
            color: terminalInkOn(bg),
          ),
        ),
        backgroundColor: bg,
        duration: duration,
      ),
    );
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthNames[date.month - 1];
    return '$day $month ${date.year}';
  }

  String? _extractExtension(String url) {
    final parsed = Uri.tryParse(url.trim());
    final path = parsed?.path ?? url.trim();
    final dot = path.lastIndexOf('.');
    if (dot == -1 || dot == path.length - 1) return null;
    final ext = path.substring(dot + 1).toUpperCase();
    if (ext.length > 5) return null;
    return ext;
  }

  String _uploadedMetaLine(EmployeeDocument doc, String status) {
    final parts = <String>[];
    if (status.isNotEmpty) {
      parts.add(status.toUpperCase());
    } else {
      parts.add('UPLOADED');
    }
    final ext = _extractExtension(doc.fileUrl);
    if (ext != null) parts.add(ext);
    if (doc.documentNumber?.trim().isNotEmpty == true) {
      parts.add(doc.documentNumber!.trim().toUpperCase());
    }
    return parts.join(' • ');
  }

  String _helperHintForCode(String code, AppLocalizations l10n) {
    switch (code) {
      case 'passport':
        return 'PROOF OF IDENTITY';
      case 'visa':
        return 'IF APPLICABLE';
      case 'police_check':
        return 'NATIONAL CRIME CHECK';
      case 'qualifications':
        return 'CERTIFICATE / TRANSCRIPT';
      case 'wwcc':
        return 'CHILD SAFETY CLEARANCE';
      case 'ndis_screening':
        return 'NDIS WORKER CHECK';
      case 'first_aid':
        return 'HLTAID011 / CPR';
      default:
        return l10n.tapToUpload.toUpperCase();
    }
  }
}
