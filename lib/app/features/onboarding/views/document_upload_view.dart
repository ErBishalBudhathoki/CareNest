import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/constants/bauhaus_design.dart';
import '../../../shared/widgets/button_widget.dart';
import '../models/employee_document.dart';
import '../utils/document_types.dart';
import '../providers/onboarding_providers.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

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
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(onboardingViewModelProvider);
    final documents = state.documents;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: TerminalTheme.textTheme(context).headlineSmall?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            widget.description,
            style: TerminalTheme.textTheme(context).bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.documentTypes.length,
            separatorBuilder: (ctx, i) => Divider(color: colorScheme.outline),
            itemBuilder: (ctx, index) {
              final docType = widget.documentTypes[index];
              final uploadedDoc = documents.firstWhere(
                (d) => d.type == onboardingDocumentTypeCode(docType),
                orElse: () => EmployeeDocument(
                  id: '',
                  userId: '',
                  organizationId: '',
                  type: '',
                  fileUrl: '',
                  status: 'pending',
                  uploadedAt: DateTime.now(),
                ),
              );

              final isUploaded =
                  uploadedDoc.id != null && uploadedDoc.id!.isNotEmpty;
              final isOptional = widget.optionalDocumentTypes.contains(docType);

              return ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  isOptional ? l10n.optionalDocumentSuffix(docType) : docType,
                  style: TerminalTheme.textTheme(context).bodyLarge
                      ?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                subtitle: Text(
                  isUploaded ? l10n.uploaded : l10n.tapToUpload,
                  style: TextStyle(
                    color: isUploaded
                        ? colorScheme.secondary
                        : colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                trailing: isUploaded
                    ? IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: TerminalTheme.error,
                        ),
                        onPressed: () async {
                          if (uploadedDoc.id == null ||
                              uploadedDoc.id!.isEmpty) {
                            return;
                          }

                          final confirmed = await _confirmDelete(
                            context,
                            docType,
                          );
                          if (!confirmed) return;

                          try {
                            await ref
                                .read(onboardingViewModelProvider.notifier)
                                .deleteDocument(uploadedDoc.id!);
                          } catch (e) {
                            debugPrint(
                              'DocumentUploadView: delete failed for $docType: $e',
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    AppLocalizations.of(context)!.deleteFailed,
                                  ),
                                  backgroundColor: TerminalTheme.error,
                                ),
                              );
                            }
                          }
                        },
                      )
                    : Icon(Icons.upload_file, color: colorScheme.onSurface),
                onTap: isUploaded ? null : () => _pickAndUpload(docType),
              );
            },
          ),
          const SizedBox(height: 16),
          if (state.isLoading)
            const Center(child: CircularProgressIndicator())
          else
            ButtonWidget(
              buttonText: widget.buttonText,
              onPressed: () {
                final requiredDocs = widget.documentTypes
                    .where((doc) => !widget.optionalDocumentTypes.contains(doc))
                    .toList();
                final uploadedTypes = documents.map((d) => d.type).toSet();
                final missingDocs = requiredDocs
                    .where(
                      (doc) =>
                          !uploadedTypes.contains(onboardingDocumentTypeCode(doc)),
                    )
                    .toList();

                if (missingDocs.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n.missingRequiredDocuments(missingDocs.join('\n- ')),
                      ),
                      backgroundColor: TerminalTheme.error,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                  return;
                }

                widget.onComplete();
              },
            ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: widget.onComplete,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border.all(
                  color: colorScheme.outline.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: Text(
                l10n.skipForNow,
                style: TerminalTheme.neoMonoStyle(
                  context,
                  color: colorScheme.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.uploadFailed),
              backgroundColor: TerminalTheme.error,
            ),
          );
        }
      }
    }
  }

  Future<bool> _confirmDelete(BuildContext context, String docType) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.documentDeleteConfirmTitle),
        content: Text(l10n.documentDeleteConfirmBody(docType)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancelButton),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: TerminalTheme.error),
            child: Text(l10n.deleteButton),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }
}
