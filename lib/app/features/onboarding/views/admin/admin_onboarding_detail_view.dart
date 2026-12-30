import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/employee_document.dart';
import '../../models/onboarding_record.dart';
import '../../providers/onboarding_providers.dart';
import '../../utils/document_types.dart';

class AdminOnboardingDetailView extends ConsumerWidget {
  const AdminOnboardingDetailView({super.key});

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(adminOnboardingViewModelProvider);
    final record = state.selectedRecord;
    final user = state.selectedUser;

    if (record == null && state.isLoading) {
      return Scaffold(
        backgroundColor: t.bg,
        appBar: const TerminalAppBar(title: 'Onboarding Review'),
        body: Center(
          child: TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: t.lime,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'LOADING DOSSIER...',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: t.text,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (record == null) {
      return Scaffold(
        backgroundColor: t.bg,
        appBar: const TerminalAppBar(title: 'Onboarding Review'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: TerminalPanel(
              color: t.panel,
              borderColor: t.line,
              stripeColor: t.orange,
              padding: const EdgeInsets.all(20),
              child: Text(
                l10n.noRecordSelected.toUpperCase(),
                textAlign: TextAlign.center,
                style: t.mono(
                  size: 12,
                  weight: FontWeight.w700,
                  color: t.text,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
        ),
      );
    }

    final rawName = '${user?['firstName'] ?? ''} ${user?['lastName'] ?? ''}'
        .trim();
    final displayName = rawName.isNotEmpty ? rawName : 'Employee';
    final statusColor = _statusColor(t, record.status);
    final canReview =
        record.status == 'submitted' || record.status == 'review_pending';
    final verifiedCount = state.selectedDocuments
        .where((doc) => doc.status.toLowerCase() == 'verified')
        .length;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Onboarding Review',
        subtitle: record.status.toUpperCase(),
      ),
      body: Column(
        children: [
          if (state.isLoading)
            LinearProgressIndicator(
              minHeight: 2,
              color: t.lime,
              backgroundColor: t.line,
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.error != null && state.error!.isNotEmpty) ...[
                    TerminalNoticeBanner(message: state.error!, isError: true),
                    const SizedBox(height: 12),
                  ],
                  TerminalContextBanner(
                    label: 'APPLICANT // ${_safeRole(user)}',
                    title: displayName,
                    subtitle: _formatBannerMeta(record),
                    accent: statusColor,
                    trailing: TerminalStatusChip(
                      label: record.status.toUpperCase(),
                      color: statusColor,
                      filled: true,
                      fontSize: 9.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildPersonalSection(t, displayName, user, record),
                  const SizedBox(height: 18),
                  _buildBankAndSuperSection(t, record),
                  const SizedBox(height: 18),
                  _buildTaxSection(t, record),
                  const SizedBox(height: 18),
                  _buildDocumentsSection(
                    context,
                    ref,
                    t,
                    l10n,
                    docs: state.selectedDocuments,
                    verifiedCount: verifiedCount,
                    isBusy: state.isLoading,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: canReview
          ? TerminalBottomActionBar(
              child: Row(
                children: [
                  Expanded(
                    child: TerminalActionButton(
                      label: 'REQUEST CHANGES',
                      outlined: true,
                      height: 48,
                      borderColor: t.error,
                      foreground: t.error,
                      onPressed: state.isLoading
                          ? null
                          : () => _showRequestChangesDialog(
                              context,
                              ref,
                              t,
                              state.selectedDocuments,
                            ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TerminalActionButton(
                      label: 'APPROVE',
                      icon: Icons.arrow_forward,
                      height: 48,
                      isLoading: state.isLoading,
                      background: t.lime,
                      foreground: terminalInkOn(t.lime),
                      onPressed: state.isLoading
                          ? null
                          : () => _finalize(context, ref, t, record.userId),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildPersonalSection(
    TerminalThemeContext t,
    String displayName,
    Map<String, dynamic>? user,
    OnboardingRecord record,
  ) {
    final phone = _safeString(user?['phone'] ?? user?['phoneNumber']);
    final address = _formatAddress(user?['address']);
    final emergency = _formatEmergencyContact(user?['emergencyContact']);
    final probationLabel = record.probation.endDate != null
        ? '${record.probation.status.toUpperCase()} • ${_formatDate(record.probation.endDate!)}'
        : record.probation.status.toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '01 // Personal Summary',
          trailing: record.steps.personalDetails.status.toUpperCase(),
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              _buildKvRow(t, 'FULL NAME', displayName, emphasize: true),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildKvRow(t, 'PHONE', phone ?? '—', tabular: true),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildKvRow(t, 'ADDRESS', address ?? '—'),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildKvRow(t, 'EMERGENCY', emergency ?? '—'),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildKvRow(t, 'PROBATION', probationLabel, tabular: true),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBankAndSuperSection(
    TerminalThemeContext t,
    OnboardingRecord record,
  ) {
    final bank = record.steps.bankDetails;
    final superStep = record.steps.superannuation;
    final bankColor = _stepStatusColor(t, bank.status);
    final superColor = _stepStatusColor(t, superStep.status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(title: '02 // Bank & Super', accent: t.lime),
        const SizedBox(height: 8),
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TerminalStatusChip(
                    label: 'BANK ${bank.status.toUpperCase()}',
                    color: bankColor,
                    fontSize: 9.5,
                  ),
                  TerminalStatusChip(
                    label: 'SUPER ${superStep.status.toUpperCase()}',
                    color: superColor,
                    fontSize: 9.5,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TerminalPanel(
                color: t.card,
                borderColor: t.line,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
                child: Column(
                  children: [
                    _buildKvRow(
                      t,
                      'BSB // ACC',
                      _formatBsbAccount(bank.bsb, bank.accountNumber),
                      tabular: true,
                    ),
                    Divider(color: t.line, height: 1, thickness: 1),
                    _buildKvRow(
                      t,
                      'ACCOUNT NAME',
                      _safeString(bank.accountName) ?? '—',
                    ),
                    Divider(color: t.line, height: 1, thickness: 1),
                    _buildKvRow(t, 'BANK', _safeString(bank.bankName) ?? '—'),
                    Divider(color: t.line, height: 1, thickness: 1),
                    _buildKvRow(
                      t,
                      'SUPER FUND',
                      _safeString(superStep.fundName) ?? '—',
                    ),
                    Divider(color: t.line, height: 1, thickness: 1),
                    _buildKvRow(
                      t,
                      'MEMBER NO',
                      _safeString(superStep.memberNumber) ?? '—',
                      tabular: true,
                    ),
                    Divider(color: t.line, height: 1, thickness: 1),
                    _buildKvRow(
                      t,
                      'USI',
                      _safeString(superStep.usi) ?? '—',
                      tabular: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTaxSection(TerminalThemeContext t, OnboardingRecord record) {
    final tax = record.steps.taxDetails;
    final taxColor = _stepStatusColor(t, tax.status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '03 // Tax Declaration',
          trailing: 'ATO-TFN',
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        TerminalPanel(
          color: t.panel,
          borderColor: t.line,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              _buildKvRow(t, 'TFN', _maskTfn(tax.tfn), tabular: true),
              Divider(color: t.line, height: 1, thickness: 1),
              _buildKvRow(t, 'TAX SCALE', _safeString(tax.taxScale) ?? '—'),
              Divider(color: t.line, height: 1, thickness: 1),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'STATUS',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.6,
                      ),
                    ),
                    TerminalStatusChip(
                      label: tax.status.toUpperCase(),
                      color: taxColor,
                      fontSize: 9.5,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentsSection(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    AppLocalizations l10n, {
    required List<EmployeeDocument> docs,
    required int verifiedCount,
    required bool isBusy,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerminalSectionBar(
          title: '04 // Uploaded Documents',
          trailing: '$verifiedCount/${docs.length} VERIFIED',
          accent: t.lime,
        ),
        const SizedBox(height: 8),
        if (docs.isEmpty)
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            padding: const EdgeInsets.all(16),
            child: Text(
              l10n.noDocumentsUploaded,
              style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
            ),
          )
        else
          for (var i = 0; i < docs.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildDocumentTile(context, ref, t, docs[i], isBusy: isBusy),
          ],
      ],
    );
  }

  Widget _buildDocumentTile(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    EmployeeDocument doc, {
    required bool isBusy,
  }) {
    final docStatus = doc.status.toLowerCase();
    final docColor = _docStatusColor(t, docStatus);
    final isFilledBadge = docStatus == 'pending' || docStatus == 'rejected';
    final hasId = doc.id != null && doc.id!.isNotEmpty;
    final metaParts = <String>[];
    if (doc.expiryDate != null) {
      metaParts.add('EXP ${_formatShortDate(doc.expiryDate!)}');
    }
    if (doc.documentNumber?.trim().isNotEmpty == true) {
      metaParts.add('NO ${doc.documentNumber!.trim()}');
    }
    final metaText = metaParts.isEmpty
        ? 'NO EXPIRY SET'
        : metaParts.join(' • ');
    final rejectionReason = doc.rejectionReason?.trim();

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: docColor,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _formatDocType(doc.type),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.display(
                        size: 14,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TerminalStatusChip(
                          label: doc.status.toUpperCase(),
                          color: docColor,
                          filled: isFilledBadge,
                          fontSize: 9.5,
                        ),
                        Text(
                          metaText,
                          style: t
                              .mono(
                                size: 10,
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
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TerminalActionButton(
                label: 'VIEW',
                outlined: true,
                expand: false,
                height: 34,
                borderColor: t.line,
                foreground: t.text,
                onPressed: () => _showDocumentPreview(context, t, doc),
              ),
            ],
          ),
          if (rejectionReason != null && rejectionReason.isNotEmpty) ...[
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
                child: TerminalActionButton(
                  label: 'REJECT DOC',
                  icon: Icons.close,
                  outlined: true,
                  height: 34,
                  borderColor: t.error.withValues(alpha: 0.8),
                  foreground: t.error,
                  onPressed: (!hasId || isBusy)
                      ? null
                      : () => _showRejectDocDialog(context, ref, t, doc),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalActionButton(
                  label: 'APPROVE DOC',
                  icon: Icons.check,
                  outlined: true,
                  height: 34,
                  borderColor: t.lime,
                  foreground: t.lime,
                  onPressed: (!hasId || isBusy)
                      ? null
                      : () => _verifyDoc(context, ref, t, doc.id!, 'verified'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKvRow(
    TerminalThemeContext t,
    String label,
    String value, {
    bool emphasize = false,
    bool tabular = false,
  }) {
    final valueStyle = tabular
        ? t
              .mono(size: 11.5, weight: FontWeight.w700, color: t.text)
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()])
        : t.display(
            size: emphasize ? 13 : 12,
            weight: emphasize ? FontWeight.w800 : FontWeight.w600,
            color: t.text,
          );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
            child: Text(value, textAlign: TextAlign.right, style: valueStyle),
          ),
        ],
      ),
    );
  }

  Future<void> _showDocumentPreview(
    BuildContext context,
    TerminalThemeContext t,
    EmployeeDocument doc,
  ) async {
    final docColor = _docStatusColor(t, doc.status.toLowerCase());
    final uri = Uri.tryParse(doc.fileUrl.trim());
    final canOpenExternal =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.primary,
        icon: Icons.description_outlined,
        title: Text(_formatDocType(doc.type).toUpperCase()),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TerminalStatusChip(
                label: doc.status.toUpperCase(),
                color: docColor,
                fontSize: 9.5,
              ),
            ),
            const SizedBox(height: 12),
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  _buildKvRow(
                    t,
                    'DOCUMENT NO',
                    _safeString(doc.documentNumber) ?? '—',
                    tabular: true,
                  ),
                  Divider(color: t.line, height: 1, thickness: 1),
                  _buildKvRow(
                    t,
                    'EXPIRY DATE',
                    doc.expiryDate != null
                        ? _formatDate(doc.expiryDate!)
                        : 'NOT SET',
                    tabular: true,
                  ),
                  Divider(color: t.line, height: 1, thickness: 1),
                  _buildKvRow(
                    t,
                    'UPLOADED',
                    doc.uploadedAt != null ? _formatDate(doc.uploadedAt!) : '—',
                    tabular: true,
                  ),
                  Divider(color: t.line, height: 1, thickness: 1),
                  _buildKvRow(
                    t,
                    'VERIFIED',
                    doc.verifiedAt != null ? _formatDate(doc.verifiedAt!) : '—',
                    tabular: true,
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
                if (!opened && context.mounted) {
                  _showSnack(
                    context,
                    t,
                    'Unable to open document file.',
                    isError: true,
                  );
                }
              },
            ),
        ],
      ),
    );
  }

  Future<void> _showRejectDocDialog(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    EmployeeDocument doc,
  ) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectDocDialog(docLabel: _formatDocType(doc.type)),
    );

    if (reason == null || !context.mounted) return;
    await _verifyDoc(
      context,
      ref,
      t,
      doc.id!,
      'rejected',
      reason: reason.isEmpty ? null : reason,
    );
  }

  Future<void> _showRequestChangesDialog(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    List<EmployeeDocument> docs,
  ) async {
    final reviewableDocs = docs
        .where((doc) => doc.id != null && doc.id!.isNotEmpty)
        .toList();

    if (reviewableDocs.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => BauhausDialog(
          tone: BauhausDialogTone.danger,
          icon: Icons.info_outline,
          title: const Text('NO DOCUMENTS TO FLAG'),
          content: Text(
            'There are no uploaded documents on this application to reject yet.',
            style: t.mono(
              size: 11.5,
              weight: FontWeight.w500,
              color: t.text,
              height: 1.45,
            ),
          ),
          actions: [
            TerminalActionButton(
              label: 'CLOSE',
              outlined: true,
              expand: false,
              height: 40,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        ),
      );
      return;
    }

    final result = await showDialog<({String docId, String reason})>(
      context: context,
      builder: (_) => _RequestChangesDialog(
        docs: reviewableDocs,
        formatDocType: _formatDocType,
      ),
    );

    if (result == null || !context.mounted) return;
    await _verifyDoc(
      context,
      ref,
      t,
      result.docId,
      'rejected',
      reason: result.reason.isEmpty ? null : result.reason,
    );
  }

  Future<void> _verifyDoc(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    String docId,
    String status, {
    String? reason,
  }) async {
    await ref
        .read(adminOnboardingViewModelProvider.notifier)
        .verifyDocument(docId, status, reason: reason);
    if (!context.mounted) return;
    final error = ref.read(adminOnboardingViewModelProvider).error;
    if (error != null && error.isNotEmpty) {
      _showSnack(context, t, error, isError: true);
    } else {
      _showSnack(
        context,
        t,
        'Document ${status.toUpperCase()}',
        isError: status == 'rejected',
      );
    }
  }

  Future<void> _finalize(
    BuildContext context,
    WidgetRef ref,
    TerminalThemeContext t,
    String userId,
  ) async {
    await ref
        .read(adminOnboardingViewModelProvider.notifier)
        .finalizeOnboarding(userId);
    if (!context.mounted) return;
    final error = ref.read(adminOnboardingViewModelProvider).error;
    if (error != null && error.isNotEmpty) {
      _showSnack(context, t, error, isError: true);
      return;
    }
    _showSnack(context, t, AppLocalizations.of(context)!.onboardingFinalized);
    Navigator.of(context).pop();
  }

  void _showSnack(
    BuildContext context,
    TerminalThemeContext t,
    String message, {
    bool isError = false,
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
      ),
    );
  }

  Color _statusColor(TerminalThemeContext t, String status) {
    final key = status.toLowerCase();
    if (key == 'completed') return t.lime;
    if (key == 'rejected') return t.error;
    if (key == 'submitted' || key == 'review_pending') return t.orange;
    return t.cobalt;
  }

  Color _stepStatusColor(TerminalThemeContext t, String status) {
    final key = status.toLowerCase();
    if (key == 'completed' || key == 'verified') return t.lime;
    if (key == 'rejected') return t.error;
    if (key == 'submitted' || key == 'review_pending' || key == 'pending') {
      return t.orange;
    }
    return t.cobalt;
  }

  Color _docStatusColor(TerminalThemeContext t, String status) {
    if (status == 'verified') return t.lime;
    if (status == 'rejected') return t.error;
    if (status == 'pending') return t.orange;
    return t.cobalt;
  }

  String _safeRole(Map<String, dynamic>? user) {
    final raw = _safeString(
      user?['jobTitle'] ?? user?['position'] ?? user?['role'],
    );
    if (raw == null || raw.contains('@')) return 'STAFF APPLICANT';
    return raw.replaceAll('_', ' ').toUpperCase();
  }

  String _formatBannerMeta(OnboardingRecord record) {
    final parts = <String>['STEP ${record.currentStep} OF 5'];
    final date = record.updatedAt ?? record.createdAt;
    if (date != null) {
      parts.add('UPDATED ${_formatDate(date)}');
    }
    return parts.join(' • ');
  }

  String _formatDocType(String code) {
    for (final entry in onboardingDocumentTypeCodes.entries) {
      if (entry.value == code) return entry.key;
    }
    return code.replaceAll('_', ' ').toUpperCase();
  }

  String _formatBsbAccount(String? bsb, String? accountNumber) {
    final cleanBsb = _safeString(bsb);
    final cleanAcc = _safeString(accountNumber);
    if (cleanBsb == null && cleanAcc == null) return '—';
    final maskedAcc = cleanAcc == null
        ? '—'
        : (cleanAcc.length > 4
              ? '•••• ${cleanAcc.substring(cleanAcc.length - 4)}'
              : cleanAcc);
    return '${cleanBsb ?? '—'} // $maskedAcc';
  }

  String _maskTfn(String? tfn) {
    final clean = _safeString(tfn)?.replaceAll(RegExp(r'\s+'), '');
    if (clean == null) return '—';
    if (clean.length <= 3) return clean;
    return '••• ••• ${clean.substring(clean.length - 3)}';
  }

  String? _formatAddress(dynamic value) {
    if (value == null) return null;
    if (value is String) return _safeString(value);
    if (value is Map) {
      final parts = [
        value['street'] ?? value['line1'] ?? value['address'],
        value['suburb'] ?? value['city'],
        value['state'],
        value['postcode'] ?? value['postalCode'],
      ].map(_safeString).whereType<String>().toList();
      if (parts.isEmpty) return null;
      return parts.join(', ');
    }
    return null;
  }

  String? _formatEmergencyContact(dynamic value) {
    if (value == null) return null;
    if (value is String) return _safeString(value);
    if (value is Map) {
      final name = _safeString(value['name']);
      final phone = _safeString(value['phone'] ?? value['phoneNumber']);
      if (name != null && phone != null) return '$name ($phone)';
      return name ?? phone;
    }
    return null;
  }

  String? _safeString(dynamic value) {
    final s = value?.toString().trim();
    if (s == null || s.isEmpty) return null;
    return s;
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _monthNames[date.month - 1];
    return '$day $month ${date.year}';
  }

  String _formatShortDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final year = (date.year % 100).toString().padLeft(2, '0');
    return '$month/$year';
  }
}

class _RejectDocDialog extends StatefulWidget {
  const _RejectDocDialog({required this.docLabel});

  final String docLabel;

  @override
  State<_RejectDocDialog> createState() => _RejectDocDialogState();
}

class _RejectDocDialogState extends State<_RejectDocDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return BauhausDialog(
      tone: BauhausDialogTone.danger,
      icon: Icons.cancel_outlined,
      title: Text('REJECT ${widget.docLabel.toUpperCase()}'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Explain what needs to be corrected before the applicant resubmits this document.',
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          BauhausTextField(
            controller: _controller,
            label: 'REJECTION REASON',
            hintText: 'e.g. Expired certificate or blurry scan',
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TerminalActionButton(
          label: 'CANCEL',
          outlined: true,
          expand: false,
          height: 40,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TerminalActionButton(
          label: 'REJECT',
          expand: false,
          height: 40,
          background: t.error,
          foreground: terminalInkOn(t.error),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
        ),
      ],
    );
  }
}

class _RequestChangesDialog extends StatefulWidget {
  const _RequestChangesDialog({
    required this.docs,
    required this.formatDocType,
  });

  final List<EmployeeDocument> docs;
  final String Function(String) formatDocType;

  @override
  State<_RequestChangesDialog> createState() => _RequestChangesDialogState();
}

class _RequestChangesDialogState extends State<_RequestChangesDialog> {
  final TextEditingController _controller = TextEditingController();
  late String _selectedDocId;

  @override
  void initState() {
    super.initState();
    _selectedDocId = widget.docs.first.id!;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _docStatusColor(TerminalThemeContext t, String status) {
    if (status == 'verified') return t.lime;
    if (status == 'rejected') return t.error;
    if (status == 'pending') return t.orange;
    return t.cobalt;
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return BauhausDialog(
      tone: BauhausDialogTone.danger,
      icon: Icons.edit_note_outlined,
      title: const Text('REQUEST CHANGES'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Select the document requiring correction and include feedback for the applicant.',
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < widget.docs.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _buildSelectableDocRow(
              t,
              doc: widget.docs[i],
              selected: widget.docs[i].id == _selectedDocId,
              onTap: () => setState(() => _selectedDocId = widget.docs[i].id!),
            ),
          ],
          const SizedBox(height: 12),
          BauhausTextField(
            controller: _controller,
            label: 'FEEDBACK REASON',
            hintText: 'Describe the required change',
            maxLines: 3,
          ),
        ],
      ),
      actions: [
        TerminalActionButton(
          label: 'CANCEL',
          outlined: true,
          expand: false,
          height: 40,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TerminalActionButton(
          label: 'FLAG DOCUMENT',
          expand: false,
          height: 40,
          background: t.error,
          foreground: terminalInkOn(t.error),
          onPressed: () => Navigator.of(
            context,
          ).pop((docId: _selectedDocId, reason: _controller.text.trim())),
        ),
      ],
    );
  }

  Widget _buildSelectableDocRow(
    TerminalThemeContext t, {
    required EmployeeDocument doc,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final accent = selected ? t.error : t.line;
    return Material(
      color: selected
          ? t.error.withValues(alpha: t.isLight ? 0.1 : 0.14)
          : t.card,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: accent, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: selected ? t.error : Colors.transparent,
                  border: Border.all(color: accent, width: 1.5),
                ),
                child: selected
                    ? Icon(Icons.check, size: 10, color: terminalInkOn(t.error))
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.formatDocType(doc.type),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: doc.status.toUpperCase(),
                color: _docStatusColor(t, doc.status.toLowerCase()),
                fontSize: 8.5,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
