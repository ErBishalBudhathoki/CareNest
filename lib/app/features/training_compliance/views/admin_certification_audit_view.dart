import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/features/training_compliance/models/certification.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/features/invoice/widgets/bauhaus_date_range_picker.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class AdminCertificationAuditView extends ConsumerStatefulWidget {
  const AdminCertificationAuditView({super.key});

  @override
  ConsumerState<AdminCertificationAuditView> createState() =>
      _AdminCertificationAuditViewState();
}

class _AdminCertificationAuditViewState
    extends ConsumerState<AdminCertificationAuditView> {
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(certificationsViewModelProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          AppLocalizations.of(context)!.certificationAuditTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary, // Standardized
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: TerminalTheme.primary, // Standardized: Bauhaus primary
        foregroundColor: Theme.of(
          context,
        ).colorScheme.onPrimary, // Standardized
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
      ),
      body: state.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: TerminalTheme.primary),
            )
          : state.certifications.isEmpty
          ? Center(
              child: Text(
                AppLocalizations.of(context)!.noCertificationsFound,
                style: TerminalTheme.textTheme(context).bodyLarge,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              itemCount: state.certifications.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: BauhausDesign.space3),
              itemBuilder: (context, index) {
                final cert = state.certifications[index];
                return _buildAuditCard(context, cert);
              },
            ),
    );
  }

  Widget _buildAuditCard(BuildContext context, Certification cert) {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      decoration: BauhausDesign.cardDecorationFor(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  cert.name,
                  style: TerminalTheme.textTheme(context).headlineSmall,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BauhausDesign.space3,
                  vertical: BauhausDesign.space1,
                ),
                decoration: BoxDecoration(
                  color: TerminalTheme.warning,
                  borderRadius: BorderRadius.circular(BauhausDesign.radiusFull),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  cert.status.toUpperCase(),
                  style: TerminalTheme.textTheme(context).labelLarge
                      ?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimary,
                        fontSize: 10,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            'User ID: ${cert.userId}',
            style: TerminalTheme.textTheme(context).bodyMedium,
          ),
          Text(
            AppLocalizations.of(context)!.issuerLabel(cert.issuer),
            style: TerminalTheme.textTheme(context).bodyMedium,
          ),
          Text(
            AppLocalizations.of(
              context,
            )!.expiresLabel(DateFormat('dd/MM/yyyy').format(cert.expiryDate)),
            style: TerminalTheme.textTheme(context).bodyMedium,
          ),
          if (cert.certificationNumber != null &&
              cert.certificationNumber!.isNotEmpty)
            Text(
              'Certification No: ${cert.certificationNumber}',
              style: TerminalTheme.textTheme(context).bodyMedium,
            ),
          if (cert.notes != null)
            Text(
              AppLocalizations.of(context)!.notesDetailLabel(cert.notes!),
              style: TerminalTheme.textTheme(
                context,
              ).bodyMedium?.copyWith(fontStyle: FontStyle.italic),
            ),
          const SizedBox(height: BauhausDesign.space4),
          Row(
            children: [
              Expanded(
                child: BauhausButton(
                  text: 'View File',
                  icon: Icons.visibility,
                  backgroundColor:
                      TerminalTheme.primary, // Standardized: Bauhaus primary
                  onPressed: () async {
                    final uri = Uri.parse(cert.fileUrl);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri);
                    } else {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            AppLocalizations.of(context)!.couldNotLaunchFileUrl,
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            children: [
              Expanded(
                child: BauhausButton(
                  text: 'Reject',
                  backgroundColor: TerminalTheme.error,
                  onPressed: () => _showAuditDialog(context, cert, 'rejected'),
                ),
              ),
              const SizedBox(width: BauhausDesign.space3),
              Expanded(
                child: BauhausButton(
                  text: 'Approve',
                  backgroundColor: TerminalTheme.success,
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
    final actionLabel = status == 'active' ? 'Approve' : 'Reject';
    final notesController = TextEditingController();
    final numberController = TextEditingController(
      text: cert.certificationNumber ?? '',
    );
    DateTime? expiryDate = cert.expiryDate;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outline,
              width: 2,
            ),
          ),
          title: Text(
            '$actionLabel Certification',
            style: TerminalTheme.textTheme(context).titleLarge,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Are you sure you want to mark this as $actionLabel?',
                style: TerminalTheme.textTheme(context).bodyMedium,
              ),
              const SizedBox(height: BauhausDesign.space3),
              TextFormField(
                controller: numberController,
                decoration: BauhausDesign.inputDecoration(context, '').copyWith(
                  labelText: 'Certification / NDIS Check Number (Optional)',
                ),
              ),
              const SizedBox(height: BauhausDesign.space3),
              GestureDetector(
                onTap: () async {
                  final date = await showBauhausDatePicker(
                    context: context,
                    initialDate:
                        expiryDate ??
                        DateTime.now().add(const Duration(days: 365)),
                    firstDate: DateTime.now().subtract(
                      const Duration(days: 3650),
                    ),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (date != null) {
                    setState(() => expiryDate = date);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(BauhausDesign.space3),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.onPrimary,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 20),
                      const SizedBox(width: BauhausDesign.space2),
                      Text(
                        expiryDate == null
                            ? AppLocalizations.of(context)!.selectExpiryDate
                            : DateFormat('dd/MM/yyyy').format(expiryDate!),
                        style: TerminalTheme.textTheme(context).bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: BauhausDesign.space3),
              TextFormField(
                controller: notesController,
                decoration: BauhausDesign.inputDecoration(
                  context,
                  '',
                ).copyWith(labelText: 'Audit Notes (Optional)'),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                AppLocalizations.of(context)!.cancelButton,
                style: TerminalTheme.textTheme(context).labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            BauhausButton(
              text: 'Confirm',
              backgroundColor: status == 'active'
                  ? TerminalTheme.success
                  : TerminalTheme.error,
              onPressed: () async {
                // We need to add auditCertification to viewmodel first
                final repo = ref.read(trainingComplianceRepositoryProvider);
                try {
                  await repo.auditCertification(
                    cert.id!,
                    status,
                    notesController.text,
                    certificationNumber: numberController.text.trim().isEmpty
                        ? null
                        : numberController.text.trim(),
                    expiryDate: expiryDate,
                  );
                  if (context.mounted) {
                    Navigator.pop(context);
                    // Refresh list
                    ref
                        .read(certificationsViewModelProvider.notifier)
                        .loadCertifications(status: 'pending_approval');
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
