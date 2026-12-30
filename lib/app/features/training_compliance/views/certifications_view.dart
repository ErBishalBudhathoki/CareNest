import 'dart:io';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/training_compliance/models/certification.dart';
import 'package:carenest/app/features/training_compliance/models/certification_requirement.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class _CertificationsViewBody extends ConsumerStatefulWidget {
  const _CertificationsViewBody();

  @override
  ConsumerState<_CertificationsViewBody> createState() =>
      _CertificationsViewState();
}

class _CertificationsViewState extends ConsumerState<_CertificationsViewBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(certificationsViewModelProvider.notifier).loadCertifications();
      ref
          .read(certificationRequirementsViewModelProvider.notifier)
          .loadRequirements();
    });
  }

  int _daysUntilExpiry(DateTime expiryDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expiry.difference(today).inDays;
  }

  bool _isExpired(Certification cert) {
    final s = cert.status.toLowerCase();
    return s == 'expired' ||
        s == 'rejected' ||
        _daysUntilExpiry(cert.expiryDate) < 0;
  }

  bool _isExpiring(Certification cert) {
    if (_isExpired(cert)) return false;
    final days = _daysUntilExpiry(cert.expiryDate);
    return days >= 0 && days <= 30;
  }

  Color _statusAccent(TerminalThemeContext t, String status) {
    return switch (status.toLowerCase()) {
      'missing' => t.error,
      'approved' || 'active' => t.lime,
      'rejected' || 'expired' => t.error,
      _ => t.orange,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(certificationsViewModelProvider);
    final requirementsState = ref.watch(
      certificationRequirementsViewModelProvider,
    );
    final requirements = requirementsState.requirements
        .where((req) => req.isActive)
        .toList();
    final certs = state.certifications;
    final expiredCount = certs.where(_isExpired).length;
    final expiringCount = certs.where(_isExpiring).length;
    final validCount = certs.length - expiredCount - expiringCount;
    final scorePct = requirements.isNotEmpty
        ? ((requirements
                          .where(
                            (req) =>
                                _findMatchingCertification(req, certs) !=
                                    null &&
                                !_isExpired(
                                  _findMatchingCertification(req, certs)!,
                                ),
                          )
                          .length /
                      requirements.length) *
                  100)
              .round()
        : (certs.isNotEmpty
              ? (((certs.length - expiredCount) / certs.length) * 100).round()
              : 0);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.certificationsTitle,
        subtitle: 'CREDENTIAL REGISTRY',
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Center(
              child: TerminalActionButton(
                label: 'UPLOAD',
                icon: Icons.add,
                background: t.bg,
                foreground: t.lime,
                borderColor: t.line,
                expand: false,
                height: 34,
                onPressed: () => _showUploadDialog(context),
              ),
            ),
          ),
        ],
      ),
      body: state.isLoading
          ? Center(child: CircularProgressIndicator(color: t.lime))
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                _buildTelemetryBanner(
                  context,
                  t,
                  scorePct: scorePct,
                  validCount: validCount,
                  expiringCount: expiringCount,
                  expiredCount: expiredCount,
                  activeCount: validCount + expiringCount,
                  totalCount: certs.length,
                ),
                const SizedBox(height: 16),
                if (requirements.isNotEmpty) ...[
                  _buildRequirementsSection(context, t, requirements, certs),
                  const SizedBox(height: 16),
                ],
                TerminalSectionBar(
                  title: 'CREDENTIAL REGISTRY',
                  trailing: '${certs.length} ON FILE',
                ),
                const SizedBox(height: 12),
                if (certs.isEmpty)
                  TerminalPanel(
                    borderWidth: 1.5,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.badge_outlined, size: 32, color: t.muted),
                        const SizedBox(height: 10),
                        Text(
                          l10n.noCertificationsMessage,
                          textAlign: TextAlign.center,
                          style: t.mono(
                            size: 12,
                            weight: FontWeight.w600,
                            color: t.muted,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TerminalActionButton(
                          label: l10n.uploadButtonAction,
                          icon: Icons.upload_file,
                          uppercase: false,
                          onPressed: () => _showUploadDialog(context),
                        ),
                      ],
                    ),
                  )
                else
                  for (var i = 0; i < certs.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _buildCertificationCard(context, t, l10n, certs[i]),
                  ],
              ],
            ),
      bottomNavigationBar: certs.isEmpty
          ? null
          : TerminalBottomActionBar(
              child: TerminalActionButton(
                label: l10n.uploadButtonAction,
                icon: Icons.upload_file,
                uppercase: false,
                onPressed: () => _showUploadDialog(context),
              ),
            ),
    );
  }

  Widget _buildTelemetryBanner(
    BuildContext context,
    TerminalThemeContext t, {
    required int scorePct,
    required int validCount,
    required int expiringCount,
    required int expiredCount,
    required int activeCount,
    required int totalCount,
  }) {
    final total = totalCount > 0 ? totalCount : 1;
    final barSegments = totalCount > 0
        ? [
            for (var i = 0; i < validCount; i++) t.lime,
            for (var i = 0; i < expiringCount; i++) t.orange,
            for (var i = 0; i < expiredCount; i++) t.error,
          ]
        : <Color>[];

    return TerminalContextBanner(
      label: 'WORKER COMPLIANCE TELEMETRY',
      title: 'COMPLIANCE SCORE: $scorePct%',
      accent: expiredCount > 0
          ? t.error
          : (expiringCount > 0 ? t.orange : t.lime),
      trailing: TerminalStatusChip(
        label: '$activeCount OF $totalCount ACTIVE',
        color: t.lime,
      ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (barSegments.isNotEmpty && barSegments.length <= 12)
            Row(
              children: [
                for (var i = 0; i < barSegments.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(child: Container(height: 7, color: barSegments[i])),
                ],
              ],
            )
          else
            TerminalProgressBar(
              value: totalCount > 0 ? activeCount / total : 0,
              color: expiredCount > 0
                  ? t.error
                  : (expiringCount > 0 ? t.orange : t.lime),
              height: 7,
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$validCount VALID',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.lime,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '$expiringCount EXPIRING',
                  textAlign: TextAlign.center,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.orange,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '$expiredCount EXPIRED',
                  textAlign: TextAlign.right,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.error,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCertificationCard(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    Certification cert,
  ) {
    final days = _daysUntilExpiry(cert.expiryDate);
    final expired = _isExpired(cert);
    final expiring = _isExpiring(cert);
    final stripeColor = expired
        ? t.error
        : (expiring ? t.orange : _statusAccent(t, cert.status));
    final expiryText = days < 0
        ? 'EXPIRED $days DAYS'
        : (days == 0 ? 'EXPIRES TODAY' : 'VALID • $days DAYS');
    final expiryColor = expired ? t.error : (expiring ? t.orange : t.lime);

    return TerminalPanel(
      borderWidth: 1.5,
      stripeColor: stripeColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  cert.name.toUpperCase(),
                  style: t.display(
                    size: 14.5,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(
                label: cert.status.replaceAll('_', ' '),
                color: stripeColor,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.issuerLabel(cert.issuer),
            style: t.mono(size: 11, weight: FontWeight.w600, color: t.muted),
          ),
          const SizedBox(height: 3),
          Text(
            l10n.expiresLabel(
              DateFormat('dd MMM yyyy').format(cert.expiryDate),
            ),
            style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
          ),
          if (cert.certificationNumber != null &&
              cert.certificationNumber!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Certification No: ${cert.certificationNumber}',
              style: t.mono(size: 10.5, weight: FontWeight.w600, color: t.text),
            ),
          ],
          if (cert.notes != null && cert.notes!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              l10n.notesDetailLabel(cert.notes!),
              style: t.mono(
                size: 10.5,
                weight: FontWeight.w500,
                color: t.muted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Divider(color: t.line, height: 1, thickness: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  expiryText,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w800,
                    color: expiryColor,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              if (cert.fileUrl.isNotEmpty) ...[
                const SizedBox(width: 8),
                TerminalActionButton(
                  label: l10n.viewFile,
                  icon: Icons.visibility_outlined,
                  outlined: true,
                  expand: false,
                  height: 34,
                  uppercase: false,
                  onPressed: () => _openCertificationFile(cert.fileUrl),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: l10n.edit,
                  icon: Icons.edit_outlined,
                  outlined: true,
                  height: 36,
                  uppercase: false,
                  onPressed: () => _showEditDialog(context, cert),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalActionButton(
                  label: l10n.delete,
                  icon: Icons.delete_outline,
                  background: t.error,
                  height: 36,
                  uppercase: false,
                  onPressed: () => _confirmDelete(context, cert),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Certification? _findMatchingCertification(
    CertificationRequirement requirement,
    List<Certification> certifications,
  ) {
    for (final cert in certifications) {
      if (cert.requirementId != null && cert.requirementId == requirement.id) {
        return cert;
      }
      if (cert.name.toLowerCase() == requirement.name.toLowerCase()) {
        return cert;
      }
    }
    return null;
  }

  Widget _buildRequirementsSection(
    BuildContext context,
    TerminalThemeContext t,
    List<CertificationRequirement> requirements,
    List<Certification> certifications,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TerminalSectionBar(
          title: 'Required Certifications',
          trailing: '${requirements.length} RULES',
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < requirements.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final requirement = requirements[i];
              final cert = _findMatchingCertification(
                requirement,
                certifications,
              );
              final statusKey = cert == null ? 'missing' : cert.status;
              final accent = _statusAccent(t, statusKey);
              final statusLabel = cert == null
                  ? 'Missing'
                  : cert.status.toUpperCase();

              return TerminalPanel(
                borderWidth: 1.5,
                stripeColor: accent,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            requirement.name,
                            style: t.display(
                              size: 14.5,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TerminalStatusChip(label: statusKey, color: accent),
                      ],
                    ),
                    if (requirement.description.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        requirement.description,
                        style: t.mono(
                          size: 11,
                          weight: FontWeight.w500,
                          color: t.muted,
                          height: 1.35,
                        ),
                      ),
                    ],
                    if (cert != null &&
                        cert.certificationNumber != null &&
                        cert.certificationNumber!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Certification No: ${cert.certificationNumber}',
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w600,
                          color: t.text,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (cert == null)
                          Expanded(
                            child: TerminalActionButton(
                              label: 'Upload',
                              icon: Icons.upload_file,
                              background: t.lime,
                              height: 38,
                              uppercase: false,
                              onPressed: () => _showUploadDialog(
                                context,
                                requirement: requirement,
                              ),
                            ),
                          )
                        else
                          Text(
                            statusLabel,
                            style: t.mono(
                              size: 10.5,
                              weight: FontWeight.w700,
                              color: accent,
                              letterSpacing: 0.7,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  void _showUploadDialog(
    BuildContext context, {
    CertificationRequirement? requirement,
  }) {
    showDialog(
      context: context,
      builder: (_) => UploadCertificationDialog(requirement: requirement),
    );
  }

  Future<void> _openCertificationFile(String fileUrl) async {
    final uri = Uri.tryParse(fileUrl);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _showEditDialog(BuildContext context, Certification cert) {
    showDialog(
      context: context,
      builder: (_) => EditCertificationDialog(certification: cert),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Certification cert) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Theme(
        data: TerminalTheme.ambient(dialogContext),
        child: Builder(
          builder: (ctx) {
            final t = TerminalTheme.forContext(ctx);
            final l10n = AppLocalizations.of(ctx)!;
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(16),
              child: TerminalPanel(
                color: t.panel,
                borderColor: t.error,
                borderWidth: 2,
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 4, height: 18, color: t.error),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.deleteCertification,
                            style: t.display(
                              size: 18,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Are you sure you want to delete this certification?',
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w500,
                        color: t.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TerminalActionButton(
                            label: l10n.cancel,
                            outlined: true,
                            height: 40,
                            uppercase: false,
                            onPressed: () => Navigator.pop(ctx, false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TerminalActionButton(
                            label: l10n.delete,
                            background: t.error,
                            height: 40,
                            uppercase: false,
                            onPressed: () => Navigator.pop(ctx, true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );

    if (shouldDelete == true && cert.id != null) {
      await ref
          .read(certificationsViewModelProvider.notifier)
          .deleteCertification(cert.id!);
    }
  }
}

class EditCertificationDialog extends ConsumerStatefulWidget {
  final Certification certification;

  const EditCertificationDialog({super.key, required this.certification});

  @override
  ConsumerState<EditCertificationDialog> createState() =>
      _EditCertificationDialogState();
}

class _EditCertificationDialogState
    extends ConsumerState<EditCertificationDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _issuerController;
  late final TextEditingController _notesController;
  late final TextEditingController _numberController;
  DateTime? _expiryDate;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.certification.name);
    _issuerController = TextEditingController(
      text: widget.certification.issuer,
    );
    _notesController = TextEditingController(
      text: widget.certification.notes ?? '',
    );
    _numberController = TextEditingController(
      text: widget.certification.certificationNumber ?? '',
    );
    _expiryDate = widget.certification.expiryDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _issuerController.dispose();
    _notesController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;
          final fieldStyle = t.mono(
            size: 12,
            weight: FontWeight.w600,
            color: t.text,
          );

          return Dialog(
            insetPadding: const EdgeInsets.all(16),
            backgroundColor: Colors.transparent,
            child: TerminalPanel(
              color: t.panel,
              borderColor: t.lime,
              borderWidth: 2,
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 4, height: 20, color: t.lime),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Update Certification',
                              style: t.display(
                                size: 18,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _nameController,
                        style: fieldStyle,
                        decoration: InputDecoration(
                          labelText: l10n.certificationNameLabel,
                        ),
                        validator: (v) =>
                            v?.isEmpty == true ? l10n.requiredValidation : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _issuerController,
                        style: fieldStyle,
                        decoration: InputDecoration(
                          labelText: l10n.issuerFieldLabel,
                        ),
                        validator: (v) =>
                            v?.isEmpty == true ? l10n.requiredValidation : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _numberController,
                        style: fieldStyle,
                        decoration: const InputDecoration(
                          labelText:
                              'Certification / NDIS Check Number (Optional)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final date = await showBauhausDatePicker(
                            context: context,
                            initialDate:
                                _expiryDate ??
                                DateTime.now().add(const Duration(days: 365)),
                            firstDate: DateTime.now().subtract(
                              const Duration(days: 3650),
                            ),
                            lastDate: DateTime.now().add(
                              const Duration(days: 3650),
                            ),
                          );
                          if (date != null) setState(() => _expiryDate = date);
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: t.card,
                            border: Border.all(color: t.line, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                size: 18,
                                color: t.lime,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _expiryDate == null
                                      ? l10n.selectExpiryDate
                                      : DateFormat(
                                          'dd/MM/yyyy',
                                        ).format(_expiryDate!),
                                  style: fieldStyle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesController,
                        style: fieldStyle,
                        decoration: InputDecoration(
                          labelText: l10n.notesOptionalLabel,
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TerminalActionButton(
                              label: l10n.cancelButton,
                              outlined: true,
                              height: 42,
                              uppercase: false,
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TerminalActionButton(
                              label: 'Save',
                              background: t.lime,
                              height: 42,
                              uppercase: false,
                              onPressed: () async {
                                if (!_formKey.currentState!.validate()) return;
                                if (widget.certification.id == null) return;
                                await ref
                                    .read(
                                      certificationsViewModelProvider.notifier,
                                    )
                                    .updateCertification(
                                      id: widget.certification.id!,
                                      name: _nameController.text,
                                      issuer: _issuerController.text,
                                      expiryDate: _expiryDate,
                                      notes: _notesController.text,
                                      certificationNumber:
                                          _numberController.text.trim().isEmpty
                                          ? null
                                          : _numberController.text.trim(),
                                    );
                                if (!context.mounted) return;
                                Navigator.pop(context);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class UploadCertificationDialog extends ConsumerStatefulWidget {
  final CertificationRequirement? requirement;

  const UploadCertificationDialog({super.key, this.requirement});

  @override
  ConsumerState<UploadCertificationDialog> createState() =>
      _UploadCertificationDialogState();
}

class _UploadCertificationDialogState
    extends ConsumerState<UploadCertificationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _issuerController = TextEditingController();
  final _notesController = TextEditingController();
  final _numberController = TextEditingController();
  DateTime? _expiryDate;
  File? _selectedFile;
  String? _selectedRequirementId;

  @override
  void initState() {
    super.initState();
    if (widget.requirement != null) {
      _selectedRequirementId = widget.requirement!.id;
      _nameController.text = widget.requirement!.name;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _issuerController.dispose();
    _notesController.dispose();
    _numberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final requirementsState = ref.watch(
      certificationRequirementsViewModelProvider,
    );
    final requirements = requirementsState.requirements
        .where((req) => req.isActive)
        .toList();

    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;
          final fieldStyle = t.mono(
            size: 12,
            weight: FontWeight.w600,
            color: t.text,
          );

          return Dialog(
            insetPadding: const EdgeInsets.all(16),
            backgroundColor: Colors.transparent,
            child: TerminalPanel(
              color: t.panel,
              borderColor: t.lime,
              borderWidth: 2,
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 4, height: 20, color: t.lime),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.uploadCertificationTitle,
                              style: t.display(
                                size: 18,
                                weight: FontWeight.w800,
                                color: t.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (requirements.isNotEmpty) ...[
                        DropdownButtonFormField<String>(
                          initialValue: _selectedRequirementId,
                          dropdownColor: t.panel,
                          iconEnabledColor: t.text,
                          style: fieldStyle,
                          decoration: const InputDecoration(
                            labelText: 'Certification Requirement (Optional)',
                          ),
                          items: requirements
                              .map(
                                (req) => DropdownMenuItem(
                                  value: req.id,
                                  child: Text(req.name, style: fieldStyle),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            final selected = requirements.firstWhere(
                              (req) => req.id == value,
                              orElse: () => requirements.first,
                            );
                            setState(() {
                              _selectedRequirementId = value;
                              _nameController.text = selected.name;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextFormField(
                        controller: _nameController,
                        style: fieldStyle,
                        decoration: InputDecoration(
                          labelText: l10n.certificationNameLabel,
                        ),
                        validator: (v) =>
                            v?.isEmpty == true ? l10n.requiredValidation : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _issuerController,
                        style: fieldStyle,
                        decoration: InputDecoration(
                          labelText: l10n.issuerFieldLabel,
                        ),
                        validator: (v) =>
                            v?.isEmpty == true ? l10n.requiredValidation : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _numberController,
                        style: fieldStyle,
                        decoration: const InputDecoration(
                          labelText:
                              'Certification / NDIS Check Number (Optional)',
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final date = await showBauhausDatePicker(
                            context: context,
                            initialDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 3650),
                            ),
                          );
                          if (date != null) setState(() => _expiryDate = date);
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: t.card,
                            border: Border.all(color: t.line, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.calendar_today,
                                size: 18,
                                color: t.lime,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _expiryDate == null
                                      ? l10n.selectExpiryDate
                                      : DateFormat(
                                          'dd/MM/yyyy',
                                        ).format(_expiryDate!),
                                  style: fieldStyle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final result = await FilePicker.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['pdf', 'jpg', 'png'],
                          );
                          if (result != null) {
                            setState(
                              () => _selectedFile = File(
                                result.files.single.path!,
                              ),
                            );
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: _selectedFile != null
                                ? t.lime.withValues(alpha: 0.12)
                                : t.card,
                            border: Border.all(
                              color: _selectedFile != null ? t.lime : t.line,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.attach_file,
                                size: 18,
                                color: _selectedFile != null ? t.lime : t.muted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _selectedFile == null
                                      ? l10n.selectFile
                                      : _selectedFile!.path.split('/').last,
                                  style: fieldStyle,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesController,
                        style: fieldStyle,
                        decoration: InputDecoration(
                          labelText: l10n.notesOptionalLabel,
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TerminalActionButton(
                              label: l10n.cancelButton,
                              outlined: true,
                              height: 42,
                              uppercase: false,
                              onPressed: () => Navigator.pop(context),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TerminalActionButton(
                              label: l10n.uploadButtonAction,
                              background: t.lime,
                              height: 42,
                              uppercase: false,
                              onPressed: () {
                                if (_formKey.currentState!.validate() &&
                                    _expiryDate != null &&
                                    _selectedFile != null) {
                                  ref
                                      .read(
                                        certificationsViewModelProvider
                                            .notifier,
                                      )
                                      .uploadCertification(
                                        _selectedFile!,
                                        _nameController.text,
                                        _issuerController.text,
                                        _expiryDate!,
                                        _notesController.text,
                                        certificationNumber:
                                            _numberController.text
                                                .trim()
                                                .isEmpty
                                            ? null
                                            : _numberController.text.trim(),
                                        requirementId: _selectedRequirementId,
                                      );
                                  Navigator.pop(context);
                                } else if (_expiryDate == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.selectExpiryDateError),
                                    ),
                                  );
                                } else if (_selectedFile == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(l10n.selectFileError),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [CertificationsView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class CertificationsView extends StatelessWidget {
  const CertificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _CertificationsViewBody(),
    );
  }
}
