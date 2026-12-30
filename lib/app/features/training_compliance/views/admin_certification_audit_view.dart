import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/training_compliance/models/certification.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminCertificationAuditView extends ConsumerStatefulWidget {
  const AdminCertificationAuditView({super.key});

  @override
  ConsumerState<AdminCertificationAuditView> createState() =>
      _AdminCertificationAuditViewState();
}

class _AdminCertificationAuditViewState
    extends ConsumerState<AdminCertificationAuditView> {
  int _filterIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Load all pending certifications
      ref
          .read(certificationsViewModelProvider.notifier)
          .loadCertifications(status: 'pending_approval');
    });
  }

  int _daysUntilExpiry(DateTime expiryDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry = DateTime(expiryDate.year, expiryDate.month, expiryDate.day);
    return expiry.difference(today).inDays;
  }

  bool _isExpired(Certification cert) {
    return cert.status.toLowerCase() == 'expired' ||
        cert.status.toLowerCase() == 'rejected' ||
        _daysUntilExpiry(cert.expiryDate) < 0;
  }

  bool _isExpiring(Certification cert) {
    if (_isExpired(cert)) return false;
    final days = _daysUntilExpiry(cert.expiryDate);
    return days >= 0 && days <= 30;
  }

  bool _isPending(Certification cert) {
    final s = cert.status.toLowerCase();
    return s == 'pending' || s == 'pending_approval';
  }

  List<Certification> _filteredCertifications(List<Certification> certs) {
    return switch (_filterIndex) {
      1 => certs.where(_isPending).toList(),
      2 => certs.where(_isExpiring).toList(),
      3 => certs.where(_isExpired).toList(),
      _ => certs,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: Builder(
        builder: (context) {
          final t = TerminalTheme.forContext(context);
          final l10n = AppLocalizations.of(context)!;
          final state = ref.watch(certificationsViewModelProvider);
          final certs = state.certifications;
          final pendingCount = certs.where(_isPending).length;
          final expiringCount = certs.where(_isExpiring).length;
          final expiredCount = certs.where(_isExpired).length;
          final filtered = _filteredCertifications(certs);

          return Scaffold(
            backgroundColor: t.bg,
            appBar: TerminalAppBar(
              title: l10n.certificationAuditTitle,
              subtitle: 'NDIS // AUDIT',
            ),
            body: state.isLoading
                ? Center(child: CircularProgressIndicator(color: t.lime))
                : ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'PENDING',
                              value: '$pendingCount',
                              accent: t.lime,
                              valueColor: t.lime,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'EXPIRING',
                              value: '$expiringCount',
                              accent: t.orange,
                              valueColor: expiringCount > 0 ? t.orange : t.text,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TerminalKpiTile(
                              label: 'EXPIRED',
                              value: '$expiredCount',
                              accent: t.error,
                              valueColor: expiredCount > 0 ? t.error : t.text,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TerminalFilterBar(
                        labels: const ['ALL', 'PENDING', 'EXPIRING', 'EXPIRED'],
                        selectedIndex: _filterIndex,
                        onSelected: (index) =>
                            setState(() => _filterIndex = index),
                      ),
                      const SizedBox(height: 14),
                      if (filtered.isEmpty)
                        TerminalPanel(
                          borderWidth: 1.5,
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                size: 32,
                                color: t.muted,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                l10n.noCertificationsFound,
                                textAlign: TextAlign.center,
                                style: t.mono(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: t.muted,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        for (var i = 0; i < filtered.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _buildAuditCard(context, t, l10n, filtered[i]),
                        ],
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _buildAuditCard(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    Certification cert,
  ) {
    final days = _daysUntilExpiry(cert.expiryDate);
    final expired = _isExpired(cert);
    final expiring = _isExpiring(cert);
    final stripeColor = expired ? t.error : (expiring ? t.orange : t.lime);
    final expiryText = days < 0
        ? 'EXPIRED $days DAYS'
        : (days == 0 ? 'EXPIRES TODAY' : 'EXPIRES IN $days DAYS');
    final formattedDate = DateFormat('dd/MM/yyyy').format(cert.expiryDate);
    final statusLabel = cert.status.replaceAll('_', ' ').toUpperCase();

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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Employee',
                      style: t.display(
                        size: 15,
                        weight: FontWeight.w800,
                        color: t.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      cert.name,
                      style: t.mono(
                        size: 11.5,
                        weight: FontWeight.w600,
                        color: t.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TerminalStatusChip(label: statusLabel, color: stripeColor),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.issuerLabel(cert.issuer),
            style: t.mono(size: 11, weight: FontWeight.w500, color: t.text),
          ),
          const SizedBox(height: 3),
          Text(
            l10n.expiresLabel(formattedDate),
            style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
          ),
          if (cert.certificationNumber != null &&
              cert.certificationNumber!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              'Certification No: ${cert.certificationNumber}',
              style: t.mono(size: 11, weight: FontWeight.w500, color: t.muted),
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
                    size: 11,
                    weight: FontWeight.w800,
                    color: stripeColor,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TerminalActionButton(
                label: 'View File',
                icon: Icons.visibility_outlined,
                outlined: true,
                expand: false,
                height: 36,
                uppercase: false,
                onPressed: () async {
                  final uri = Uri.parse(cert.fileUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri);
                  } else {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.couldNotLaunchFileUrl)),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TerminalActionButton(
                  label: 'Reject',
                  background: t.error,
                  height: 40,
                  uppercase: false,
                  onPressed: () => _showAuditDialog(context, cert, 'rejected'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TerminalActionButton(
                  label: 'Approve',
                  background: t.lime,
                  height: 40,
                  uppercase: false,
                  onPressed: () => _showAuditDialog(context, cert, 'active'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showAuditDialog(
    BuildContext context,
    Certification cert,
    String status,
  ) {
    showDialog(
      context: context,
      builder: (_) => _AuditCertificationDialog(cert: cert, status: status),
    );
  }
}

class _AuditCertificationDialog extends ConsumerStatefulWidget {
  final Certification cert;
  final String status;

  const _AuditCertificationDialog({required this.cert, required this.status});

  @override
  ConsumerState<_AuditCertificationDialog> createState() =>
      _AuditCertificationDialogState();
}

class _AuditCertificationDialogState
    extends ConsumerState<_AuditCertificationDialog> {
  late final TextEditingController _notesController;
  late final TextEditingController _numberController;
  DateTime? _expiryDate;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController();
    _numberController = TextEditingController(
      text: widget.cert.certificationNumber ?? '',
    );
    _expiryDate = widget.cert.expiryDate;
  }

  @override
  void dispose() {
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
          final isApprove = widget.status == 'active';
          final actionLabel = isApprove ? 'Approve' : 'Reject';
          final accent = isApprove ? t.lime : t.error;

          return Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(16),
            child: TerminalPanel(
              color: t.panel,
              borderColor: accent,
              borderWidth: 2,
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 4, height: 20, color: accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$actionLabel Certification',
                            style: t.display(
                              size: 18,
                              weight: FontWeight.w800,
                              color: t.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Are you sure you want to mark this as $actionLabel?',
                      style: t.mono(
                        size: 11.5,
                        weight: FontWeight.w500,
                        color: t.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _numberController,
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w600,
                        color: t.text,
                      ),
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
                        if (date != null) {
                          setState(() => _expiryDate = date);
                        }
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
                            Icon(Icons.calendar_today, size: 18, color: t.lime),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _expiryDate == null
                                    ? l10n.selectExpiryDate
                                    : DateFormat(
                                        'dd/MM/yyyy',
                                      ).format(_expiryDate!),
                                style: t.mono(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: t.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesController,
                      style: t.mono(
                        size: 12,
                        weight: FontWeight.w600,
                        color: t.text,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Audit Notes (Optional)',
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
                            uppercase: false,
                            height: 42,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TerminalActionButton(
                            label: 'Confirm',
                            background: accent,
                            uppercase: false,
                            height: 42,
                            onPressed: () async {
                              final repo = ref.read(
                                trainingComplianceRepositoryProvider,
                              );
                              try {
                                await repo.auditCertification(
                                  widget.cert.id!,
                                  widget.status,
                                  _notesController.text,
                                  certificationNumber:
                                      _numberController.text.trim().isEmpty
                                      ? null
                                      : _numberController.text.trim(),
                                  expiryDate: _expiryDate,
                                );
                                if (context.mounted) {
                                  Navigator.pop(context);
                                  ref
                                      .read(
                                        certificationsViewModelProvider
                                            .notifier,
                                      )
                                      .loadCertifications(
                                        status: 'pending_approval',
                                      );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(e.toString())),
                                  );
                                }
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
          );
        },
      ),
    );
  }
}
